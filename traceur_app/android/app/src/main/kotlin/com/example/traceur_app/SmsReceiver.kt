package com.example.traceur_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.telephony.SmsMessage
import io.flutter.plugin.common.EventChannel
import org.json.JSONObject

object SmsSecours {
    const val PREFS = "sms_recus"
    const val DERNIER_SMS = "dernier_sms"

    @Volatile
    var eventSink: EventChannel.EventSink? = null

    fun lire(context: Context): Map<String, Any?>? {
        val brut = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(DERNIER_SMS, null) ?: return null
        return try {
            val json = JSONObject(brut)
            mapOf(
                "sender" to json.optString("sender"),
                "message" to json.optString("message"),
                "timestamp" to json.optLong("timestamp"),
            )
        } catch (_: Exception) {
            null
        }
    }

    fun enregistrer(context: Context, sms: Map<String, Any?>) {
        val json = JSONObject()
            .put("sender", sms["sender"])
            .put("message", sms["message"])
            .put("timestamp", sms["timestamp"])
            .toString()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(DERNIER_SMS, json)
            .apply()
        eventSink?.success(sms)
    }
}

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val extras = intent.extras ?: return
        val pdus = extras.get("pdus") as? Array<*> ?: return
        val format = intent.getStringExtra("format")
        val messages = pdus.mapNotNull { pdu ->
            try {
                val bytes = pdu as? ByteArray ?: return@mapNotNull null
                SmsMessage.createFromPdu(bytes, format)
            } catch (_: Exception) {
                null
            }
        }
        if (messages.isEmpty()) return

        val sender = messages.firstOrNull()?.originatingAddress ?: ""
        val message = messages.joinToString(separator = "") { it.messageBody ?: "" }
        val timestamp =
            messages.firstOrNull()?.timestampMillis ?: System.currentTimeMillis()
        SmsSecours.enregistrer(
            context.applicationContext,
            mapOf(
                "sender" to sender,
                "message" to message,
                "timestamp" to timestamp,
            ),
        )
    }
}
