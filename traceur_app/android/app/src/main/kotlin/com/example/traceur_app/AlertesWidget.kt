package com.example.traceur_app

import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.Log
import androidx.glance.GlanceId
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.GlanceModifier
import androidx.glance.LocalSize
import androidx.glance.action.ActionParameters
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.state.updateAppWidgetState
import androidx.glance.appwidget.updateAll
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.nio.charset.StandardCharsets
import java.security.GeneralSecurityException
import java.security.KeyStore
import java.util.Date
import java.util.Locale
import java.util.concurrent.TimeUnit
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import org.json.JSONException
import org.json.JSONObject
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters

private const val TAG = "AlertesWidget"
private const val NOM_TRAVAIL_PERIODIQUE = "traceur_alertes_widget_periodique"
private const val NOM_TRAVAIL_MANUEL = "traceur_alertes_widget_manuel"
private const val FICHIER_AUTH_WIDGET = "traceur_alertes_widget_auth"
private const val CLE_AUTH_WIDGET = "traceur_alertes_widget_auth_v1"
private const val CLE_PREFS_AUTH_WIDGET = "session_chiffree"
private const val TAILLE_IV_GCM = 12

object WidgetAlertesApp {
    @Volatile
    var auPremierPlan = false
}

object WidgetAlertesKeys {
    val NOMBRE = intPreferencesKey("nombre_alertes")
    val MIS_A_JOUR = longPreferencesKey("mis_a_jour")
}

object WidgetAlertesAuth {
    data class Session(
        val urlAlertes: String,
        val urlRenouvellement: String,
        val jeton: String,
        val jetonRenouvellement: String,
    )

    private fun preferences(context: Context) =
        context.getSharedPreferences(FICHIER_AUTH_WIDGET, Context.MODE_PRIVATE)

    fun enregistrer(context: Context, session: Session) {
        val contenu = JSONObject()
            .put("url_alertes", session.urlAlertes)
            .put("url_renouvellement", session.urlRenouvellement)
            .put("jeton", session.jeton)
            .put("jeton_renouvellement", session.jetonRenouvellement)
            .toString()
        val chiffre = chiffrer(contenu.toByteArray(StandardCharsets.UTF_8))
        val saved = preferences(context).edit()
            .putString(CLE_PREFS_AUTH_WIDGET, chiffre)
            .commit()
        if (!saved) {
            throw WidgetApiException("Impossible d’enregistrer la session chiffrée du widget.")
        }
    }

    fun lire(context: Context): Session? {
        val chiffre = preferences(context).getString(CLE_PREFS_AUTH_WIDGET, null)
            ?: return null
        val session = JSONObject(String(dechiffrer(chiffre), StandardCharsets.UTF_8))
        val urlAlertes = session.optString("url_alertes")
        val urlRenouvellement = session.optString("url_renouvellement")
        val jeton = session.optString("jeton")
        val jetonRenouvellement = session.optString("jeton_renouvellement")
        if (urlAlertes.isNullOrBlank() || urlRenouvellement.isNullOrBlank() ||
            jeton.isNullOrBlank() || jetonRenouvellement.isNullOrBlank()
        ) {
            return null
        }
        return Session(urlAlertes, urlRenouvellement, jeton, jetonRenouvellement)
    }

    fun effacer(context: Context) {
        WorkManager.getInstance(context).cancelUniqueWork(NOM_TRAVAIL_PERIODIQUE)
        WorkManager.getInstance(context).cancelUniqueWork(NOM_TRAVAIL_MANUEL)
        val cleared = preferences(context).edit().clear().commit()
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (keyStore.containsAlias(CLE_AUTH_WIDGET)) keyStore.deleteEntry(CLE_AUTH_WIDGET)
        check(cleared) { "Impossible d’effacer la session chiffrée du widget." }
    }

    @Synchronized
    @Throws(GeneralSecurityException::class)
    private fun cleChiffrement(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existante = keyStore.getKey(CLE_AUTH_WIDGET, null)
        if (existante is SecretKey) return existante
        val generateur = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore",
        )
        generateur.init(
            KeyGenParameterSpec.Builder(
                CLE_AUTH_WIDGET,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build(),
        )
        return generateur.generateKey()
    }

    @Throws(GeneralSecurityException::class)
    private fun chiffrer(texte: ByteArray): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, cleChiffrement())
        val iv = cipher.iv
        val donnees = cipher.doFinal(texte)
        val sortie = ByteArray(iv.size + donnees.size)
        System.arraycopy(iv, 0, sortie, 0, iv.size)
        System.arraycopy(donnees, 0, sortie, iv.size, donnees.size)
        return Base64.encodeToString(sortie, Base64.NO_WRAP)
    }

    @Throws(GeneralSecurityException::class)
    private fun dechiffrer(texte: String): ByteArray {
        val entrees = Base64.decode(texte, Base64.NO_WRAP)
        if (entrees.size <= TAILLE_IV_GCM) {
            throw GeneralSecurityException("Données chiffrées du widget invalides.")
        }
        val iv = entrees.copyOfRange(0, TAILLE_IV_GCM)
        val donnees = entrees.copyOfRange(TAILLE_IV_GCM, entrees.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, cleChiffrement(), GCMParameterSpec(128, iv))
        return cipher.doFinal(donnees)
    }
}

object WidgetAlertesMaj {
    suspend fun enregistrer(context: Context, nombre: Int, heure: Long = System.currentTimeMillis()) {
        val ids = GlanceAppWidgetManager(context).getGlanceIds(AlertesWidget::class.java)
        ids.forEach { id ->
            updateAppWidgetState(context, id) { prefs ->
                prefs[WidgetAlertesKeys.NOMBRE] = nombre.coerceAtLeast(0)
                prefs[WidgetAlertesKeys.MIS_A_JOUR] = heure
            }
        }
        AlertesWidget().updateAll(context)
    }

    suspend fun effacer(context: Context) {
        val ids = GlanceAppWidgetManager(context).getGlanceIds(AlertesWidget::class.java)
        ids.forEach { id ->
            updateAppWidgetState(context, id) { prefs ->
                prefs.remove(WidgetAlertesKeys.NOMBRE)
                prefs.remove(WidgetAlertesKeys.MIS_A_JOUR)
            }
        }
        AlertesWidget().updateAll(context)
    }
}

class AlertesWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val alerteLabel = context.getString(R.string.alertes_widget_attention)
        val stableLabel = context.getString(R.string.alertes_widget_stable)
        val attenteLabel = context.getString(R.string.alertes_widget_pending)
        val horsLigneLabel = context.getString(R.string.alertes_widget_offline)
        val uniteSinguliere = context.getString(R.string.alertes_widget_singular)
        val unitePlurielle = context.getString(R.string.alertes_widget_plural)
        val sousTitre = context.getString(R.string.alertes_widget_subtitle)
        val derniereMiseAJour = context.getString(R.string.alertes_widget_last_update)
        val jamaisMisAJour = context.getString(R.string.alertes_widget_never_updated)
        val actualiser = context.getString(R.string.alertes_widget_refresh)
        val voirAlertes = context.getString(R.string.alertes_widget_view)
        val voirAlertesCourt = context.getString(R.string.alertes_widget_view_short)
        val estEnLigne = context.estConnecteAInternet()
        provideContent {
            val prefs = currentState<Preferences>()
            val nombre = prefs[WidgetAlertesKeys.NOMBRE]
            val heure = prefs[WidgetAlertesKeys.MIS_A_JOUR]
            val alerte = nombre != null && nombre > 0
            val statut = when {
                !estEnLigne -> horsLigneLabel
                nombre == null -> attenteLabel
                alerte -> alerteLabel
                else -> stableLabel
            }
            val couleurStatut = when {
                !estEnLigne -> ORANGE
                nombre == null -> CYAN_LUMINEUX
                alerte -> ROUGE_ALERTE
                else -> CYAN_PRINCIPAL
            }
            val iconeAnneau = when {
                nombre == null -> R.drawable.ic_widget_ring_sync
                alerte -> R.drawable.ic_widget_ring_alert
                else -> R.drawable.ic_widget_ring_check
            }
            val taille = LocalSize.current
            val compact = taille.width < 180.dp || taille.height < 110.dp
            val margeHorizontale = if (compact) 8.dp else 14.dp
            val margeVerticale = if (compact) 2.dp else 8.dp

            Column(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .background(FOND_NAVY)
                    .cornerRadius(24.dp)
                    .padding(
                        horizontal = margeHorizontale,
                        vertical = margeVerticale,
                    ),
            ) {
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Image(
                        provider = ImageProvider(R.mipmap.ic_launcher),
                        contentDescription = "Ferme TN",
                        modifier = GlanceModifier
                            .size(if (compact) 19.dp else 28.dp)
                            .background(SURFACE_NAVY)
                            .cornerRadius(50.dp)
                            .padding(if (compact) 3.dp else 5.dp),
                    )
                    Spacer(GlanceModifier.width(if (compact) 5.dp else 8.dp))
                    Column(modifier = GlanceModifier.defaultWeight()) {
                        Text(
                            "Ferme TN",
                            maxLines = 1,
                            style = TextStyle(
                                color = BLANC,
                                fontSize = if (compact) 10.sp else 14.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                        Text(
                            sousTitre,
                            maxLines = 1,
                            style = TextStyle(
                                color = TEXTE_SECONDAIRE,
                                fontSize = if (compact) 7.sp else 9.sp,
                            ),
                        )
                    }
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = GlanceModifier
                            .background(SURFACE_NAVY_SECONDARY)
                            .cornerRadius(50.dp)
                            .padding(
                                horizontal = if (compact) 6.dp else 9.dp,
                                vertical = if (compact) 3.dp else 5.dp,
                            ),
                    ) {
                        Text(
                            "●",
                            style = TextStyle(
                                color = couleurStatut,
                                fontSize = if (compact) 7.sp else 8.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                        Spacer(GlanceModifier.width(4.dp))
                        Text(
                            statut.uppercase(Locale.getDefault()),
                            maxLines = 1,
                            style = TextStyle(
                                color = BLANC,
                                fontSize = if (compact) 7.sp else 9.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                    }
                }

                if (compact) {
                    Spacer(GlanceModifier.height(1.dp))
                } else {
                    Spacer(GlanceModifier.defaultWeight())
                }

                Row(
                    modifier = GlanceModifier
                        .fillMaxWidth()
                        .background(SURFACE_NAVY)
                        .cornerRadius(18.dp)
                        .padding(
                            horizontal = if (compact) 7.dp else 13.dp,
                            vertical = if (compact) 2.dp else 7.dp,
                        )
                        .clickable(actionRunCallback<OuvrirAlertesWidgetAction>()),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(modifier = GlanceModifier.defaultWeight()) {
                        Text(
                            nombre?.toString() ?: "—",
                            maxLines = 1,
                            style = TextStyle(
                                color = BLANC,
                                fontSize = if (compact) 32.sp else 48.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Image(
                                provider = ImageProvider(R.drawable.ic_widget_notification),
                                contentDescription = null,
                                modifier = GlanceModifier
                                    .size(if (compact) 17.dp else 21.dp)
                                    .background(ROUGE_FOND)
                                    .cornerRadius(6.dp)
                                    .padding(if (compact) 3.dp else 4.dp),
                            )
                            Spacer(GlanceModifier.width(if (compact) 4.dp else 6.dp))
                            Text(
                                (if (nombre == 1) uniteSinguliere else unitePlurielle)
                                    .uppercase(Locale.getDefault()),
                                maxLines = 1,
                                style = TextStyle(
                                    color = TEXTE_SECONDAIRE,
                                    fontSize = if (compact) 8.sp else 10.sp,
                                    fontWeight = FontWeight.Bold,
                                ),
                            )
                        }
                    }
                    if (!compact) {
                        Spacer(
                            GlanceModifier
                                .width(1.dp)
                                .height(46.dp)
                                .background(SEPARATEUR_NAVY),
                        )
                        Spacer(GlanceModifier.width(12.dp))
                    } else {
                        Spacer(GlanceModifier.width(5.dp))
                    }
                    Image(
                        provider = ImageProvider(iconeAnneau),
                        contentDescription = statut,
                        modifier = GlanceModifier.size(if (compact) 38.dp else 60.dp),
                    )
                }

                if (compact) {
                    Spacer(GlanceModifier.height(2.dp))
                } else {
                    Spacer(GlanceModifier.defaultWeight())
                }

                Spacer(
                    GlanceModifier
                        .fillMaxWidth()
                        .height(1.dp)
                        .background(SEPARATEUR_NAVY),
                )
                Spacer(GlanceModifier.height(if (compact) 2.dp else 5.dp))

                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Image(
                        provider = ImageProvider(R.drawable.ic_widget_sync),
                        contentDescription = null,
                        modifier = GlanceModifier.size(if (compact) 13.dp else 16.dp),
                    )
                    Spacer(GlanceModifier.width(if (compact) 4.dp else 6.dp))
                    Column(modifier = GlanceModifier.defaultWeight()) {
                        Text(
                            derniereMiseAJour,
                            maxLines = 1,
                            style = TextStyle(
                                color = TEXTE_SECONDAIRE,
                                fontSize = if (compact) 7.sp else 9.sp,
                            ),
                        )
                        Text(
                            heure?.let(::formatHeure) ?: jamaisMisAJour,
                            maxLines = 1,
                            style = TextStyle(
                                color = BLANC,
                                fontSize = if (compact) 8.sp else 10.sp,
                                fontWeight = FontWeight.Medium,
                            ),
                        )
                    }
                    Spacer(GlanceModifier.width(if (compact) 4.dp else 8.dp))
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = GlanceModifier
                            .clickable(actionRunCallback<OuvrirAlertesWidgetAction>()),
                    ) {
                        Text(
                            if (compact) voirAlertesCourt else voirAlertes,
                            maxLines = 1,
                            style = TextStyle(
                                color = CYAN_LUMINEUX,
                                fontSize = if (compact) 8.sp else 10.sp,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                        Spacer(GlanceModifier.width(2.dp))
                        Image(
                            provider = ImageProvider(R.drawable.ic_widget_arrow),
                            contentDescription = null,
                            modifier = GlanceModifier.size(if (compact) 10.dp else 13.dp),
                        )
                    }
                    Spacer(GlanceModifier.width(if (compact) 4.dp else 7.dp))
                    Image(
                        provider = ImageProvider(R.drawable.ic_widget_refresh),
                        contentDescription = actualiser,
                        modifier = GlanceModifier
                            .size(48.dp)
                            .clickable(actionRunCallback<ActualiserAlertesWidgetAction>())
                            .background(SURFACE_NAVY_SECONDARY)
                            .cornerRadius(50.dp)
                            .padding(if (compact) 13.dp else 9.dp),
                    )
                }
            }
        }
    }
}

private val FOND_NAVY = ColorProvider(day = Color(0xFF101D35), night = Color(0xFF101D35))
private val SURFACE_NAVY = ColorProvider(day = Color(0xFF192B49), night = Color(0xFF192B49))
private val SURFACE_NAVY_SECONDARY =
    ColorProvider(day = Color(0xFF203653), night = Color(0xFF203653))
private val SEPARATEUR_NAVY = ColorProvider(day = Color(0xFF284665), night = Color(0xFF284665))
private val ROUGE_FOND = ColorProvider(day = Color(0xFF432C3D), night = Color(0xFF432C3D))
private val CYAN_PRINCIPAL = ColorProvider(day = Color(0xFF20C9D8), night = Color(0xFF20C9D8))
private val CYAN_LUMINEUX = ColorProvider(day = Color(0xFF46E4EF), night = Color(0xFF46E4EF))
private val ROUGE_ALERTE = ColorProvider(day = Color(0xFFF16B68), night = Color(0xFFF16B68))
private val ORANGE = ColorProvider(day = Color(0xFFF1A84A), night = Color(0xFFF1A84A))
private val BLANC = ColorProvider(day = Color(0xFFFFFFFF), night = Color(0xFFFFFFFF))
private val TEXTE_SECONDAIRE = ColorProvider(day = Color(0xFFA9B8CC), night = Color(0xFFA9B8CC))

private fun Context.estConnecteAInternet(): Boolean {
    val connectivite = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        ?: return false
    val reseau = connectivite.activeNetwork ?: return false
    val capacites = connectivite.getNetworkCapabilities(reseau) ?: return false
    return capacites.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
}

private fun formatHeure(ms: Long): String =
    java.text.SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(ms))

class AlertesWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AlertesWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        AlertesWidgetWork.planifier(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        try {
            WidgetAlertesAuth.effacer(context)
        } catch (erreur: Exception) {
            Log.e(TAG, "Impossible d’effacer les données du widget supprimé.", erreur)
        }
    }
}

class OuvrirAlertesWidgetAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters,
    ) {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("notification_type", "widget_alertes")
        }
        context.startActivity(intent)
    }
}

class ActualiserAlertesWidgetAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters,
    ) {
        AlertesWidgetWork.actualiser(context)
        AlertesWidget().updateAll(context)
    }
}

object AlertesWidgetWork {
    private val contraintes = Constraints.Builder()
        .setRequiredNetworkType(NetworkType.CONNECTED)
        .build()

    fun planifier(context: Context) {
        val requete = PeriodicWorkRequestBuilder<AlertesWidgetWorker>(
            15,
            TimeUnit.MINUTES,
        )
            .setConstraints(contraintes)
            .build()
        WorkManager.getInstance(context).enqueueUniquePeriodicWork(
            NOM_TRAVAIL_PERIODIQUE,
            ExistingPeriodicWorkPolicy.KEEP,
            requete,
        )
    }

    fun actualiser(context: Context) {
        val requete = OneTimeWorkRequestBuilder<AlertesWidgetWorker>()
            .setConstraints(contraintes)
            .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(
            NOM_TRAVAIL_MANUEL,
            ExistingWorkPolicy.REPLACE,
            requete,
        )
    }
}

class AlertesWidgetWorker(
    context: Context,
    parameters: WorkerParameters,
) : CoroutineWorker(context, parameters) {
    override suspend fun doWork(): Result {
        return try {
            val session = WidgetAlertesAuth.lire(applicationContext)
            if (session == null) {
                Log.w(TAG, "Actualisation ignorée : ouvrez l’application pour connecter le widget.")
                return Result.retry()
            }
            val nombre = lireNombreAlertes(session)
            WidgetAlertesMaj.enregistrer(applicationContext, nombre)
            Result.success()
        } catch (erreur: IOException) {
            Log.e(TAG, "Échec réseau pendant l’actualisation du widget.", erreur)
            AlertesWidget().updateAll(applicationContext)
            Result.retry()
        } catch (erreur: WidgetApiException) {
            Log.e(TAG, "Le serveur n’a pas pu actualiser le widget.", erreur)
            Result.retry()
        } catch (erreur: JSONException) {
            Log.e(TAG, "Réponse JSON invalide pendant l’actualisation du widget.", erreur)
            Result.failure()
        } catch (erreur: SecurityException) {
            Log.e(TAG, "Accès refusé aux données sécurisées du widget.", erreur)
            Result.failure()
        } catch (erreur: GeneralSecurityException) {
            Log.e(TAG, "Impossible de déchiffrer la session du widget.", erreur)
            Result.failure()
        } catch (erreur: IllegalArgumentException) {
            Log.e(TAG, "Données chiffrées du widget invalides.", erreur)
            Result.failure()
        }
    }

    @Throws(IOException::class, WidgetApiException::class, JSONException::class)
    private fun lireNombreAlertes(sessionInitiale: WidgetAlertesAuth.Session): Int {
        var session = sessionInitiale
        var connexion = ouvrirConnexion(session.urlAlertes, session.jeton)
        try {
            var code = connexion.responseCode
            if (code == HttpURLConnection.HTTP_UNAUTHORIZED) {
                connexion.disconnect()
                if (WidgetAlertesApp.auPremierPlan) {
                    throw WidgetApiException(
                        "Renouvellement différé pendant l’utilisation de l’application.",
                    )
                }
                session = renouvelerSession(session)
                WidgetAlertesAuth.enregistrer(applicationContext, session)
                connexion = ouvrirConnexion(session.urlAlertes, session.jeton)
                code = connexion.responseCode
            }
            if (code !in 200..299) {
                throw WidgetApiException("Réponse HTTP $code pour les alertes.")
            }
            val corps = connexion.inputStream.bufferedReader().use { it.readText() }
            val tableau = org.json.JSONArray(corps)
            val animauxAvecAlertes = mutableSetOf<String>()
            for (index in 0 until tableau.length()) {
                val alerte = tableau.optJSONObject(index) ?: continue
                if (!alerte.optBoolean("resolue", false)) {
                    animauxAvecAlertes.add(alerte.optString("animal_id", ""))
                }
            }
            return animauxAvecAlertes.size
        } finally {
            connexion.disconnect()
        }
    }

    @Throws(IOException::class, WidgetApiException::class, JSONException::class)
    private fun renouvelerSession(
        session: WidgetAlertesAuth.Session,
    ): WidgetAlertesAuth.Session {
        val connexion = URL(session.urlRenouvellement).openConnection() as HttpURLConnection
        try {
            connexion.requestMethod = "POST"
            connexion.connectTimeout = 15_000
            connexion.readTimeout = 15_000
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
                throw WidgetApiException("Renouvellement de session refusé (HTTP $code).")
            }
            val reponse = JSONObject(
                connexion.inputStream.bufferedReader().use { it.readText() },
            )
            val jeton = reponse.optString("token").takeIf { it.isNotBlank() }
                ?: throw WidgetApiException("Jeton absent dans la réponse de renouvellement.")
            val jetonRenouvellement =
                reponse.optString("refresh_token").takeIf { it.isNotBlank() }
                    ?: throw WidgetApiException(
                        "Jeton de renouvellement absent de la réponse.",
                    )
            return session.copy(
                jeton = jeton,
                jetonRenouvellement = jetonRenouvellement,
            )
        } finally {
            connexion.disconnect()
        }
    }

    private fun ouvrirConnexion(url: String, jeton: String): HttpURLConnection {
        val connexion = URL(url).openConnection() as HttpURLConnection
        connexion.requestMethod = "GET"
        connexion.connectTimeout = 15_000
        connexion.readTimeout = 15_000
        connexion.setRequestProperty("Authorization", "Bearer $jeton")
        connexion.setRequestProperty("Accept", "application/json")
        return connexion
    }
}

private class WidgetApiException(message: String) : Exception(message)
