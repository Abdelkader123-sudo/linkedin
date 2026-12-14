package com.example.traceur_app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

class PresenceEmployeService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()
    private val preferences by lazy {
        getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
    }
    private val locationManager by lazy {
        getSystemService(Context.LOCATION_SERVICE) as LocationManager
    }
    private var locationListener: LocationListener? = null
    private var journeeId: String? = null
    private var urlPresence: String? = null
    private var dernierePositionEnvoyee = 0L

    override fun onCreate() {
        super.onCreate()
        creerCanal()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val journee = intent?.getStringExtra(EXTRA_JOURNEE_ID)
            ?: preferences.getString(EXTRA_JOURNEE_ID, null)
        val endpoint = intent?.getStringExtra(EXTRA_URL_PRESENCE)
            ?: preferences.getString(EXTRA_URL_PRESENCE, null)
        val session = try {
            WidgetAlertesAuth.lire(applicationContext)
        } catch (erreur: Exception) {
            Log.e(TAG, "Impossible de lire la session sécurisée.", erreur)
            null
        }
        if (journee.isNullOrBlank() ||
            endpoint.isNullOrBlank() ||
            !urlValide(endpoint) ||
            session == null
        ) {
            stopSelf(startId)
            return START_NOT_STICKY
        }

        journeeId = journee
        urlPresence = endpoint
        preferences.edit()
            .putString(EXTRA_JOURNEE_ID, journee)
            .putString(EXTRA_URL_PRESENCE, endpoint)
            .apply()
        running = true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                ID_NOTIFICATION,
                construireNotification(getString(R.string.work_presence_active)),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
            )
        } else {
            startForeground(
                ID_NOTIFICATION,
                construireNotification(getString(R.string.work_presence_active)),
            )
        }
        demarrerMisesAJour()
        return START_STICKY
    }

    private fun demarrerMisesAJour() {
        locationListener?.let { locationManager.removeUpdates(it) }
        if (!autorisationLocalisationAccordee()) {
            actualiserNotification(getString(R.string.work_presence_retry))
            stopSelf()
            return
        }

        val fournisseurs = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        ).filter { fournisseur ->
            try {
                locationManager.isProviderEnabled(fournisseur)
            } catch (_: IllegalArgumentException) {
                false
            }
        }
        if (fournisseurs.isEmpty()) {
            actualiserNotification(getString(R.string.work_presence_retry))
            handler.postDelayed(::demarrerMisesAJour, NOUVEL_ESSAI_FOURNISSEUR_MS)
            return
        }

        val ecouteur = object : LocationListener {
            override fun onLocationChanged(position: Location) {
                val maintenant = System.currentTimeMillis()
                val age = maintenant - position.time
                if (position.isFromMockProvider ||
                    age !in 0..MAX_LOCATION_AGE_MS ||
                    position.accuracy > MAX_ACCURACY_METERS ||
                    !position.latitude.isFinite() ||
                    !position.longitude.isFinite() ||
                    (position.latitude == 0.0 && position.longitude == 0.0)
                ) {
                    actualiserNotification(getString(R.string.work_presence_retry))
                    return
                }
                if (maintenant - dernierePositionEnvoyee < INTERVALLE_PRESENCE_MS) {
                    return
                }
                dernierePositionEnvoyee = maintenant
                envoyerPosition(position)
            }

            override fun onProviderEnabled(provider: String) = Unit

            override fun onProviderDisabled(provider: String) {
                actualiserNotification(getString(R.string.work_presence_retry))
            }
        }
        locationListener = ecouteur
        var fournisseursActifs = 0
        for (fournisseur in fournisseurs) {
            try {
                locationManager.requestLocationUpdates(
                    fournisseur,
                    INTERVALLE_PRESENCE_MS,
                    0f,
                    ecouteur,
                    Looper.getMainLooper(),
                )
                fournisseursActifs++
            } catch (erreur: SecurityException) {
                Log.e(TAG, "L’autorisation de localisation a été retirée.", erreur)
                actualiserNotification(getString(R.string.work_presence_retry))
                stopSelf()
                return
            } catch (erreur: IllegalArgumentException) {
                Log.w(TAG, "Fournisseur de localisation indisponible : $fournisseur", erreur)
            }
        }
        if (fournisseursActifs == 0) {
            locationListener = null
            actualiserNotification(getString(R.string.work_presence_retry))
            handler.postDelayed(::demarrerMisesAJour, NOUVEL_ESSAI_FOURNISSEUR_MS)
        }
    }

    private fun autorisationLocalisationAccordee(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        return fine
    }

    private fun envoyerPosition(position: Location) {
        val idJournee = journeeId ?: return
        val endpoint = urlPresence ?: return
        executor.execute {
            try {
                val session = WidgetAlertesAuth.lire(applicationContext)
                    ?: throw IllegalStateException("Session de travail indisponible.")
                var reponse = posterPosition(
                    endpoint,
                    session.jeton,
                    idJournee,
                    position,
                )
                var sessionActive = session
                if (reponse.first == HttpURLConnection.HTTP_UNAUTHORIZED) {
                    sessionActive = renouvelerSession(session)
                    reponse = posterPosition(
                        endpoint,
                        sessionActive.jeton,
                        idJournee,
                        position,
                    )
                }
                if (reponse.first !in 200..299) {
                    throw IllegalStateException(
                        "Le serveur a refusé la présence (HTTP ${reponse.first}).",
                    )
                }
                val donnees = JSONObject(reponse.second)
                val message = when {
                    donnees.optBoolean("dans_ferme", false) ->
                        getString(R.string.work_presence_inside)
                    donnees.has("dans_ferme") && !donnees.isNull("dans_ferme") ->
                        getString(R.string.work_presence_outside)
                    else -> getString(R.string.work_presence_uncertain)
                }
                handler.post { actualiserNotification(message) }
            } catch (erreur: Exception) {
                Log.e(TAG, "Échec de l’envoi de la présence.", erreur)
                handler.post {
                    actualiserNotification(getString(R.string.work_presence_retry))
                }
            }
        }
    }

    private fun posterPosition(
        endpoint: String,
        token: String,
        idJournee: String,
        position: Location,
    ): Pair<Int, String> {
        val connexion = URL(endpoint).openConnection() as HttpURLConnection
        try {
            connexion.requestMethod = "POST"
            connexion.connectTimeout = DELAI_RESEAU_MS
            connexion.readTimeout = DELAI_RESEAU_MS
            connexion.doOutput = true
            connexion.setRequestProperty("Authorization", "Bearer $token")
            connexion.setRequestProperty("Content-Type", "application/json")
            connexion.setRequestProperty("Accept", "application/json")
            val corps = JSONObject()
                .put("journee_id", idJournee)
                .put("latitude", position.latitude)
                .put("longitude", position.longitude)
                .put("precision_m", position.accuracy.toDouble())
                .put("est_simulee", position.isFromMockProvider)
            connexion.outputStream.bufferedWriter().use { writer ->
                writer.write(corps.toString())
            }
            val code = connexion.responseCode
            val flux = if (code in 200..299) connexion.inputStream else connexion.errorStream
            val texte = flux?.bufferedReader()?.use { it.readText() }.orEmpty()
            return code to texte
        } finally {
            connexion.disconnect()
        }
    }

    private fun renouvelerSession(
        session: WidgetAlertesAuth.Session,
    ): WidgetAlertesAuth.Session {
        val connexion = URL(session.urlRenouvellement).openConnection() as HttpURLConnection
        try {
            connexion.requestMethod = "POST"
            connexion.connectTimeout = DELAI_RESEAU_MS
            connexion.readTimeout = DELAI_RESEAU_MS
            connexion.doOutput = true
            connexion.setRequestProperty("Content-Type", "application/json")
            connexion.setRequestProperty("Accept", "application/json")
            connexion.outputStream.bufferedWriter().use { writer ->
                writer.write(
                    JSONObject()
                        .put("refresh_token", session.jetonRenouvellement)
                        .toString(),
                )
            }
            val code = connexion.responseCode
            if (code !in 200..299) {
                throw IllegalStateException("Le renouvellement a échoué (HTTP $code).")
            }
            val donnees = JSONObject(
                connexion.inputStream.bufferedReader().use { it.readText() },
            )
            val actualisee = session.copy(
                jeton = donnees.optString("token"),
                jetonRenouvellement = donnees.optString("refresh_token"),
            )
            if (actualisee.jeton.isBlank() || actualisee.jetonRenouvellement.isBlank()) {
                throw IllegalStateException("La session renouvelée est invalide.")
            }
            WidgetAlertesAuth.enregistrer(applicationContext, actualisee)
            return actualisee
        } finally {
            connexion.disconnect()
        }
    }

    private fun urlValide(url: String): Boolean {
        val uri = Uri.parse(url)
        return uri.host?.isNotBlank() == true && uri.scheme == "https"
    }

    private fun creerCanal() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(
                    NotificationChannel(
                        CANAL_ID,
                        getString(R.string.work_presence_channel),
                        NotificationManager.IMPORTANCE_LOW,
                    ),
                )
        }
    }

    private fun construireNotification(texte: String): Notification {
        val ouverture = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            ID_NOTIFICATION,
            ouverture,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CANAL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentTitle(getString(R.string.work_presence_title))
            .setContentText(texte)
            .setStyle(Notification.BigTextStyle().bigText(texte))
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun actualiserNotification(texte: String) {
        getSystemService(NotificationManager::class.java)
            .notify(ID_NOTIFICATION, construireNotification(texte))
    }

    override fun onDestroy() {
        locationListener?.let {
            try {
                locationManager.removeUpdates(it)
            } catch (erreur: SecurityException) {
                Log.w(TAG, "Impossible d’arrêter le fournisseur GPS.", erreur)
            }
        }
        handler.removeCallbacksAndMessages(null)
        executor.shutdownNow()
        running = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val EXTRA_JOURNEE_ID = "journeeId"
        const val EXTRA_URL_PRESENCE = "urlPresence"
        @Volatile
        var running = false
            private set

        private const val TAG = "PresenceEmploye"
        private const val PREFERENCES = "traceur_presence_travail"
        private const val CANAL_ID = "traceur_presence_travail"
        private const val ID_NOTIFICATION = 1002
        private const val MAX_ACCURACY_METERS = 30f
        private const val MAX_LOCATION_AGE_MS = 60_000L
        private const val INTERVALLE_PRESENCE_MS = 10 * 60 * 1000L
        private const val NOUVEL_ESSAI_FOURNISSEUR_MS = 60 * 1000L
        private const val DELAI_RESEAU_MS = 15_000

        fun arreter(context: Context) {
            context.stopService(Intent(context, PresenceEmployeService::class.java))
            val saved = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .clear()
                .commit()
            check(saved) { "Impossible d’effacer l’état du suivi de présence." }
        }
    }
}
