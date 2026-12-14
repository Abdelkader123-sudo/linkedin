package com.example.traceur_app

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.print.PrintAttributes
import android.print.PrintManager
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.Dispatchers

class MainActivity : FlutterFragmentActivity() {
    private var permissionResult: MethodChannel.Result? = null
    private var smsPermissionResult: MethodChannel.Result? = null
    private val widgetScope = MainScope()
    private val offlinePersistence by lazy { OfflinePersistence(applicationContext) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        creerCanauxNotification()
    }

    override fun onResume() {
        super.onResume()
        WidgetAlertesApp.auPremierPlan = true
    }

    override fun onPause() {
        WidgetAlertesApp.auPremierPlan = false
        super.onPause()
    }

    private fun creerCanauxNotification() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(
                NotificationChannel(
                    CANAL_MESSAGES_ID,
                    getString(R.string.message_notification_channel),
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
            manager.createNotificationChannel(
                NotificationChannel(
                    CANAL_ALERTES_ID,
                    "Alertes animaux",
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/notifications",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestNotificationPermission" -> demanderPermission(result)
                "getFcmRegistrationToken" -> obtenirJetonFcm(result)
                "startAlertMonitoring" -> demarrerSurveillance(call.arguments, result)
                "stopAlertMonitoring" -> {
                    stopService(Intent(this, AlertMonitoringService::class.java))
                    result.success(null)
                }
                "isAlertMonitoringActive" -> result.success(AlertMonitoringService.running)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sms/recus",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> demanderPermissionSms(result)
                "getLastSms" -> result.success(SmsSecours.lire(applicationContext))
                "hasPermission" -> result.success(permissionSmsAccordee())
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sms/recus/events",
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                SmsSecours.eventSink = events
                events?.let { sink ->
                    SmsSecours.lire(applicationContext)?.let(sink::success)
                }
            }

            override fun onCancel(arguments: Any?) {
                SmsSecours.eventSink = null
            }
        })

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/work_presence",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> demarrerSuiviPresence(call.arguments, result)
                "stop" -> {
                    try {
                        PresenceEmployeService.arreter(applicationContext)
                        result.success(null)
                    } catch (erreur: Exception) {
                        Log.e(TAG_PRESENCE, "Impossible d’arrêter le suivi GPS.", erreur)
                        result.error(
                            "work_presence_stop_failed",
                            "Impossible d’arrêter le suivi GPS.",
                            null,
                        )
                    }
                }
                "isRunning" -> result.success(PresenceEmployeService.running)
                "currentLocation" -> lirePositionActuelle(result)
                "openLocationSettings" -> ouvrirReglagesLocalisation(result)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/widget",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveAuth" -> enregistrerAuthWidget(call.arguments, result)
                "readAuth" -> lireAuthWidget(result)
                "updateAlertCount" -> actualiserWidgetAlertes(call.arguments, result)
                "clearAuth" -> effacerAuthWidget(result)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/offline_storage",
        ).setMethodCallHandler { call, result ->
            val arguments = call.arguments as? Map<*, *>
            widgetScope.launch {
                try {
                    val value = withContext(Dispatchers.IO) {
                        when (call.method) {
                            "read" -> offlinePersistence.read(
                                arguments.requiredString("scope"),
                                arguments.requiredString("key"),
                            )
                            "write" -> {
                                offlinePersistence.write(
                                    arguments.requiredString("scope"),
                                    arguments.requiredString("key"),
                                    arguments.requiredValue("value"),
                                )
                                null
                            }
                            "delete" -> {
                                offlinePersistence.delete(
                                    arguments.requiredString("scope"),
                                    arguments.requiredString("key"),
                                )
                                null
                            }
                            "readAll" -> offlinePersistence.readAll(
                                arguments.requiredString("scope"),
                                arguments.requiredString("prefix"),
                            )
                            "importLegacy" -> {
                                offlinePersistence.importLegacy(
                                    arguments.requiredString("scope"),
                                    arguments.requiredStringMap("values"),
                                )
                                null
                            }
                            "readPreferenceString" ->
                                offlinePersistence.readPreferenceString(
                                    arguments.requiredString("key"),
                                )
                            "writePreferenceString" -> {
                                offlinePersistence.writePreferenceString(
                                    arguments.requiredString("key"),
                                    arguments.requiredString("value"),
                                )
                                null
                            }
                            "readPreferenceBoolean" ->
                                offlinePersistence.readPreferenceBoolean(
                                    arguments.requiredString("key"),
                                )
                            "writePreferenceBoolean" -> {
                                offlinePersistence.writePreferenceBoolean(
                                    arguments.requiredString("key"),
                                    arguments.requiredBoolean("value"),
                                )
                                null
                            }
                            "readPreferenceDouble" ->
                                offlinePersistence.readPreferenceDouble(
                                    arguments.requiredString("key"),
                                )
                            "writePreferenceDouble" -> {
                                offlinePersistence.writePreferenceDouble(
                                    arguments.requiredString("key"),
                                    arguments.requiredDouble("value"),
                                )
                                null
                            }
                            "readPhoto" -> offlinePersistence.readPhoto(
                                arguments.requiredString("scope"),
                                arguments.requiredString("animalId"),
                            )
                            "writePhoto" -> {
                                offlinePersistence.writePhoto(
                                    arguments.requiredString("scope"),
                                    arguments.requiredString("animalId"),
                                    arguments.requiredBytes("bytes"),
                                )
                                null
                            }
                            "deletePhoto" -> {
                                offlinePersistence.deletePhoto(
                                    arguments.requiredString("scope"),
                                    arguments.requiredString("animalId"),
                                )
                                null
                            }
                            "loadMapTile" ->
                                offlinePersistence.loadMapTile(
                                    arguments.requiredString("url"),
                                )
                            else -> throw NoSuchMethodException(
                                "Méthode hors ligne inconnue : ${call.method}",
                            )
                        }
                    }
                    result.success(value)
                } catch (error: Exception) {
                    Log.e(TAG_OFFLINE, "Échec de l’opération de stockage hors ligne.", error)
                    result.error(
                        "offline_storage_failed",
                        error.localizedMessage ?: "Échec du stockage hors ligne.",
                        null,
                    )
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/sales_contract",
        ).setMethodCallHandler { call, result ->
            if (call.method != "printSaleContract") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val arguments = call.arguments as? Map<*, *>
                val document = DonneesContratVente(
                    title = arguments.requiredString("title"),
                    subtitle = arguments.requiredString("subtitle"),
                    sellerHeading = arguments.requiredString("sellerHeading"),
                    sellerLabel = arguments.requiredString("sellerLabel"),
                    seller = arguments.requiredString("seller"),
                    buyerHeading = arguments.requiredString("buyerHeading"),
                    buyerLabel = arguments.requiredString("buyerLabel"),
                    buyer = arguments.requiredString("buyer"),
                    animalsHeading = arguments.requiredString("animalsHeading"),
                    animals = arguments.requiredStringList("animals"),
                    saleDetailsHeading = arguments.requiredString("saleDetailsHeading"),
                    priceLabel = arguments.requiredString("priceLabel"),
                    price = arguments.requiredString("price"),
                    dateLabel = arguments.requiredString("dateLabel"),
                    date = arguments.requiredString("date"),
                    timeLabel = arguments.requiredString("timeLabel"),
                    time = arguments.requiredString("time"),
                    placeLabel = arguments.requiredString("placeLabel"),
                    place = arguments.requiredString("place"),
                    statement = arguments.requiredString("statement"),
                    sellerSignature = arguments.requiredString("sellerSignature"),
                    buyerSignature = arguments.requiredString("buyerSignature"),
                    rightToLeft = arguments.requiredBoolean("rightToLeft"),
                )
                val printManager = getSystemService(Context.PRINT_SERVICE) as? PrintManager
                    ?: throw IllegalStateException("Le service d’impression est indisponible.")
                val attributes = PrintAttributes.Builder()
                    .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                    .setResolution(
                        PrintAttributes.Resolution("traceur_pdf", "PDF", 300, 300),
                    )
                    .setMinMargins(PrintAttributes.Margins.NO_MARGINS)
                    .build()
                printManager.print(
                    document.title,
                    ContratVentePrintAdapter(document),
                    attributes,
                )
                result.success(null)
            } catch (error: Exception) {
                Log.e(TAG_CONTRAT, "Impossible d’ouvrir l’export PDF du contrat.", error)
                result.error(
                    "contract_pdf_failed",
                    error.localizedMessage ?: "Impossible d’ouvrir l’export PDF.",
                    null,
                )
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "traceur_app/notifications/open_events",
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                notificationEventSink = events
                pendingNotification?.let {
                    events?.success(it)
                    pendingNotification = null
                }
            }

            override fun onCancel(arguments: Any?) {
                notificationEventSink = null
            }
        })
        publierNotificationIntent(intent)
    }

    private fun demarrerSuiviPresence(
        arguments: Any?,
        result: MethodChannel.Result,
    ) {
        val donnees = arguments as? Map<*, *>
        val journeeId = donnees?.get("journeeId") as? String
        val urlPresence = donnees?.get("urlPresence") as? String
        val uri = urlPresence?.let(Uri::parse)
        if (journeeId.isNullOrBlank() ||
            uri?.host.isNullOrBlank() ||
            uri?.scheme != "https"
        ) {
            result.error(
                "invalid_work_presence_arguments",
                "Les paramètres de suivi de présence sont invalides.",
                null,
            )
            return
        }
        val session = try {
            WidgetAlertesAuth.lire(applicationContext)
        } catch (erreur: Exception) {
            Log.e(TAG_PRESENCE, "Impossible de lire la session sécurisée.", erreur)
            result.error(
                "work_presence_session_unavailable",
                "La session sécurisée est indisponible.",
                null,
            )
            return
        }
        val origineSession = session?.urlAlertes?.let(Uri::parse)
        if (session == null ||
            origineSession?.authority != uri.authority
        ) {
            result.error(
                "work_presence_session_unavailable",
                "L’URL de présence ne correspond pas à la session sécurisée.",
                null,
            )
            return
        }
        val localisationPreciseAccordee =
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED
        val localisationApproximativeAccordee =
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED
        val localisationArrierePlanAccordee =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
                ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.ACCESS_BACKGROUND_LOCATION,
                ) == PackageManager.PERMISSION_GRANTED
        if (!localisationPreciseAccordee && !localisationApproximativeAccordee) {
            result.error(
                "work_presence_location_permission_required",
                "Autorisez l’accès à la localisation.",
                null,
            )
            return
        }
        if (!localisationPreciseAccordee) {
            result.error(
                "work_presence_precise_location_required",
                "La localisation précise est nécessaire au suivi de présence.",
                null,
            )
            return
        }
        if (!localisationArrierePlanAccordee) {
            result.error(
                "work_presence_location_permission_required",
                "L’autorisation de localisation en arrière-plan est nécessaire.",
                null,
            )
            return
        }
        try {
            val intent = Intent(this, PresenceEmployeService::class.java).apply {
                putExtra(PresenceEmployeService.EXTRA_JOURNEE_ID, journeeId)
                putExtra(PresenceEmployeService.EXTRA_URL_PRESENCE, urlPresence)
            }
            ContextCompat.startForegroundService(this, intent)
            result.success(null)
        } catch (erreur: Exception) {
            Log.e(TAG_PRESENCE, "Impossible de démarrer le suivi GPS.", erreur)
            result.error(
                "work_presence_start_failed",
                "Impossible de démarrer le suivi GPS.",
                null,
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun lirePositionActuelle(result: MethodChannel.Result) {
        val permissionAccordee =
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ) == PackageManager.PERMISSION_GRANTED
        if (!permissionAccordee) {
            result.error(
                "work_presence_location_permission_required",
                "Autorisez l’accès à la localisation pour définir la zone.",
                null,
            )
            return
        }
        val localisationPreciseAccordee =
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED
        if (!localisationPreciseAccordee) {
            result.error(
                "work_presence_precise_location_required",
                "Activez la localisation précise puis réessayez.",
                null,
            )
            return
        }

        val gestionnaire = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val fournisseurs = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        ).filter { nom ->
            try {
                gestionnaire.isProviderEnabled(nom)
            } catch (_: IllegalArgumentException) {
                false
            }
        }
        if (fournisseurs.isEmpty()) {
            result.error(
                "work_presence_location_disabled",
                "Activez la localisation de l’appareil puis réessayez.",
                null,
            )
            return
        }
        val gestionnairePrincipal = Handler(Looper.getMainLooper())
        var terminee = false
        var meilleurePosition: Location? = null
        val ecouteurs = mutableListOf<LocationListener>()
        var expiration: Runnable = Runnable {}

        fun terminer(position: Location?) {
            if (!terminee) {
                terminee = true
                gestionnairePrincipal.removeCallbacks(expiration)
                for (ecouteur in ecouteurs) {
                    try {
                        gestionnaire.removeUpdates(ecouteur)
                    } catch (_: SecurityException) {
                        // L’autorisation peut avoir été retirée pendant la lecture.
                    }
                }
                if (position == null) {
                    result.error(
                        "work_presence_location_timeout",
                        "La position actuelle n’a pas été obtenue à temps.",
                        null,
                    )
                } else if (position.accuracy > MAX_ACCURACY_METERS) {
                    result.error(
                        "work_presence_location_imprecise",
                        "La précision GPS est insuffisante.",
                        null,
                    )
                } else {
                    result.success(
                        mapOf(
                            "latitude" to position.latitude,
                            "longitude" to position.longitude,
                            "precisionMetres" to position.accuracy.toDouble(),
                            "simulee" to position.isFromMockProvider,
                        ),
                    )
                }
            }
        }
        expiration = Runnable { terminer(meilleurePosition) }

        val maintenant = System.currentTimeMillis()
        for (fournisseur in fournisseurs) {
            try {
                val recente = gestionnaire.getLastKnownLocation(fournisseur)
                    ?.takeIf {
                        !it.isFromMockProvider &&
                            maintenant - it.time in 0..MAX_LOCATION_AGE_MS &&
                            it.accuracy <= 100f &&
                            it.latitude.isFinite() &&
                            it.longitude.isFinite() &&
                            !(it.latitude == 0.0 && it.longitude == 0.0)
                    }
                if (recente != null &&
                    (meilleurePosition == null ||
                        recente.accuracy < meilleurePosition!!.accuracy)
                ) {
                    meilleurePosition = recente
                }
            } catch (_: SecurityException) {
                // La localisation live sera tentée séparément.
            }
        }
        if (meilleurePosition?.accuracy?.let { it <= MAX_ACCURACY_METERS } == true) {
            val candidate = meilleurePosition!!
            gestionnairePrincipal.postDelayed(
                Runnable { terminer(candidate) },
                250,
            )
            return
        }

        var fournisseurDemarre = false
        var erreurAutorisation = false
        for (fournisseur in fournisseurs) {
            val ecouteur = object : LocationListener {
                override fun onLocationChanged(position: Location) {
                    if (terminee) return
                    val age = System.currentTimeMillis() - position.time
                    if (position.isFromMockProvider ||
                        age !in 0..MAX_LOCATION_AGE_MS ||
                        position.accuracy > 100f ||
                        !position.latitude.isFinite() ||
                        !position.longitude.isFinite() ||
                        (position.latitude == 0.0 && position.longitude == 0.0)
                    ) {
                        return
                    }
                    if (position.accuracy <
                        (meilleurePosition?.accuracy ?: Float.POSITIVE_INFINITY)
                    ) {
                        meilleurePosition = position
                    }
                    if (position.accuracy <= MAX_ACCURACY_METERS) {
                        terminer(meilleurePosition)
                    }
                }

                override fun onProviderEnabled(provider: String) = Unit

                override fun onProviderDisabled(provider: String) = Unit
            }

            try {
                gestionnaire.requestLocationUpdates(
                    fournisseur,
                    1_000L,
                    0f,
                    ecouteur,
                    Looper.getMainLooper(),
                )
                ecouteurs.add(ecouteur)
                fournisseurDemarre = true
            } catch (erreur: SecurityException) {
                erreurAutorisation = true
            } catch (_: IllegalArgumentException) {
                // L’autre fournisseur peut tout de même fournir une position.
            }
        }
        if (!fournisseurDemarre) {
            if (erreurAutorisation) {
                result.error(
                    "work_presence_location_permission_required",
                    "Autorisez l’accès à la localisation pour définir la zone.",
                    null,
                )
            } else {
                result.error(
                    "work_presence_location_unavailable",
                    "Le fournisseur GPS est indisponible.",
                    null,
                )
            }
            return
        }
        gestionnairePrincipal.postDelayed(expiration, 45_000)
    }

    private fun ouvrirReglagesLocalisation(result: MethodChannel.Result) {
        try {
            startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
            result.success(null)
        } catch (erreur: Exception) {
            Log.e(TAG_PRESENCE, "Impossible d’ouvrir les réglages de localisation.", erreur)
            result.error(
                "work_presence_settings_unavailable",
                "Impossible d’ouvrir les réglages de localisation.",
                null,
            )
        }
    }

    private fun enregistrerAuthWidget(arguments: Any?, result: MethodChannel.Result) {
        val donnees = arguments as? Map<*, *>
        val session = lireSessionWidget(donnees)
        if (session == null) {
            result.error(
                "invalid_widget_auth",
                "Les paramètres d’authentification du widget sont invalides.",
                null,
            )
            return
        }
        try {
            WidgetAlertesAuth.enregistrer(applicationContext, session)
            AlertesWidgetWork.planifier(applicationContext)
            result.success(null)
        } catch (erreur: Exception) {
            Log.e(TAG_WIDGET, "Impossible de protéger la session du widget.", erreur)
            result.error(
                "widget_auth_storage_failed",
                "Impossible de protéger la session du widget.",
                null,
            )
        }
    }

    private fun lireAuthWidget(result: MethodChannel.Result) {
        try {
            val session = WidgetAlertesAuth.lire(applicationContext)
            result.success(
                session?.let {
                    mapOf(
                        "urlAlertes" to it.urlAlertes,
                        "urlRenouvellement" to it.urlRenouvellement,
                        "jeton" to it.jeton,
                        "jetonRenouvellement" to it.jetonRenouvellement,
                    )
                },
            )
        } catch (erreur: Exception) {
            Log.e(TAG_WIDGET, "Impossible de lire la session du widget.", erreur)
            result.error(
                "widget_auth_read_failed",
                "Impossible de lire la session du widget.",
                null,
            )
        }
    }

    private fun actualiserWidgetAlertes(arguments: Any?, result: MethodChannel.Result) {
        val donnees = arguments as? Map<*, *>
        val session = lireSessionWidget(donnees)
        val nombre = donnees?.get("nombreAlertes") as? Int
        if (session == null || nombre == null || nombre < 0) {
            result.error(
                "invalid_widget_update",
                "Les données d’actualisation du widget sont invalides.",
                null,
            )
            return
        }
        widgetScope.launch {
            try {
                WidgetAlertesAuth.enregistrer(applicationContext, session)
                WidgetAlertesMaj.enregistrer(applicationContext, nombre)
                result.success(
                    androidx.glance.appwidget.GlanceAppWidgetManager(applicationContext)
                        .getGlanceIds(AlertesWidget::class.java).size,
                )
            } catch (erreur: Exception) {
                Log.e(TAG_WIDGET, "Impossible d’actualiser le widget des alertes.", erreur)
                result.error(
                    "widget_update_failed",
                    "Impossible d’actualiser le widget des alertes.",
                    null,
                )
            }
        }
    }

    private fun effacerAuthWidget(result: MethodChannel.Result) {
        widgetScope.launch {
            try {
                WidgetAlertesAuth.effacer(applicationContext)
                WidgetAlertesMaj.effacer(applicationContext)
                result.success(null)
            } catch (erreur: Exception) {
                Log.e(TAG_WIDGET, "Impossible d’effacer les données du widget.", erreur)
                result.error(
                    "widget_clear_failed",
                    "Impossible d’effacer les données du widget.",
                    null,
                )
            }
        }
    }

    private fun lireSessionWidget(donnees: Map<*, *>?): WidgetAlertesAuth.Session? {
        val urlAlertes = donnees?.get("urlAlertes") as? String
        val urlRenouvellement = donnees?.get("urlRenouvellement") as? String
        val jeton = donnees?.get("jeton") as? String
        val jetonRenouvellement = donnees?.get("jetonRenouvellement") as? String
        if (urlAlertes.isNullOrBlank() || urlRenouvellement.isNullOrBlank() ||
            jeton.isNullOrBlank() || jetonRenouvellement.isNullOrBlank()
        ) {
            return null
        }
        val uriAlertes = Uri.parse(urlAlertes)
        val uriRenouvellement = Uri.parse(urlRenouvellement)
        if (uriAlertes.host.isNullOrBlank() ||
            uriAlertes.scheme !in listOf("https", "http") ||
            uriRenouvellement.host.isNullOrBlank() ||
            uriRenouvellement.scheme !in listOf("https", "http")
        ) {
            return null
        }
        return WidgetAlertesAuth.Session(
            urlAlertes,
            urlRenouvellement,
            jeton,
            jetonRenouvellement,
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        publierNotificationIntent(intent)
    }

    private fun publierNotificationIntent(intent: Intent?) {
        val type = intent?.getStringExtra("notification_type")
            ?: intent?.getStringExtra("type")
            ?: return
        val donnees = mutableMapOf<String, String>("notification_type" to type)
        intent?.getStringExtra("conversation_id")?.let {
            donnees["conversation_id"] = it
        }
        (
            intent?.getStringExtra("demande_id")
                ?: intent?.getStringExtra("request_id")
            )?.let {
            donnees["demande_id"] = it
        }
        publierOuGarderNotification(donnees)
    }

    private fun notificationsAutorisees(): Boolean {
        val gestionnaire = getSystemService(android.app.NotificationManager::class.java)
        return gestionnaire.areNotificationsEnabled() &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) == PackageManager.PERMISSION_GRANTED)
    }

    private fun demanderPermission(result: MethodChannel.Result) {
        if (notificationsAutorisees()) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(false)
            return
        }
        if (permissionResult != null) {
            result.error("permission_in_progress", "Une demande est déjà en cours.", null)
            return
        }
        permissionResult = result
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_NOTIFICATIONS,
        )
    }

    private fun permissionSmsAccordee(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.RECEIVE_SMS,
            ) == PackageManager.PERMISSION_GRANTED

    private fun demanderPermissionSms(result: MethodChannel.Result) {
        if (permissionSmsAccordee()) {
            result.success(true)
            return
        }
        if (smsPermissionResult != null) {
            result.error(
                "sms_permission_in_progress",
                "Une demande d’autorisation SMS est déjà en cours.",
                null,
            )
            return
        }
        smsPermissionResult = result
        requestPermissions(
            arrayOf(Manifest.permission.RECEIVE_SMS),
            REQUEST_SMS,
        )
    }

    private fun obtenirJetonFcm(result: MethodChannel.Result) {
        try {
            FirebaseMessaging.getInstance().token
                .addOnSuccessListener { jeton ->
                    if (jeton.isNullOrBlank()) {
                        result.error(
                            "empty_fcm_token",
                            "Firebase n’a pas fourni de jeton FCM.",
                            null,
                        )
                    } else {
                        result.success(jeton)
                    }
                }
                .addOnFailureListener { erreur ->
                    result.error(
                        "fcm_token_unavailable",
                        erreur.localizedMessage ?: "Jeton FCM indisponible.",
                        null,
                    )
                }
        } catch (erreur: IllegalStateException) {
            result.error(
                "firebase_not_configured",
                "Firebase n’est pas configuré pour cette application.",
                null,
            )
        }
    }

    private fun demarrerSurveillance(arguments: Any?, result: MethodChannel.Result) {
        val donnees = arguments as? Map<*, *>
        val url = donnees?.get("url") as? String
        val jeton = donnees?.get("token") as? String
        val urlRenouvellement = donnees?.get("refreshUrl") as? String
        val jetonRenouvellement = donnees?.get("refreshToken") as? String
        val duree = donnees?.get("durationSeconds") as? Int
        if (url.isNullOrBlank() || jeton.isNullOrBlank() ||
            urlRenouvellement.isNullOrBlank() || jetonRenouvellement.isNullOrBlank() ||
            duree == null || duree <= 0
        ) {
            result.error("invalid_arguments", "Paramètres de surveillance invalides.", null)
            return
        }
        val dureeLimitee = duree.coerceAtMost(6 * 60 * 60)
        val intent = Intent(this, AlertMonitoringService::class.java).apply {
            putExtra(AlertMonitoringService.EXTRA_URL, url)
            putExtra(AlertMonitoringService.EXTRA_TOKEN, jeton)
            putExtra(AlertMonitoringService.EXTRA_REFRESH_URL, urlRenouvellement)
            putExtra(AlertMonitoringService.EXTRA_REFRESH_TOKEN, jetonRenouvellement)
            putExtra(AlertMonitoringService.EXTRA_DURATION, dureeLimitee)
            putExtra(
                AlertMonitoringService.EXTRA_DEADLINE,
                android.os.SystemClock.elapsedRealtime() + dureeLimitee * 1000L,
            )
            putExtra(
                AlertMonitoringService.EXTRA_TITLE,
                donnees["notificationTitle"] as? String,
            )
            putExtra(
                AlertMonitoringService.EXTRA_TEXT,
                donnees["notificationText"] as? String,
            )
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
            result.success(null)
        } catch (erreur: Exception) {
            result.error(
                "monitoring_start_failed",
                erreur.localizedMessage ?: "Impossible de démarrer la surveillance.",
                null,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATIONS) {
            permissionResult?.success(
                grantResults.isNotEmpty() &&
                        grantResults[0] == PackageManager.PERMISSION_GRANTED,
            )
            permissionResult = null
        }
        if (requestCode == REQUEST_SMS) {
            smsPermissionResult?.success(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED,
            )
            smsPermissionResult = null
        }
    }

    override fun onDestroy() {
        widgetScope.cancel()
        super.onDestroy()
    }

    private fun Map<*, *>?.requiredString(key: String): String =
        this?.get(key) as? String
            ?: throw IllegalArgumentException("Argument texte invalide : $key.")

    private fun Map<*, *>?.requiredValue(key: String): Any? {
        val values = this ?: throw IllegalArgumentException("Argument manquant : $key.")
        require(values.containsKey(key)) { "Argument manquant : $key." }
        return values[key]
    }

    private fun Map<*, *>?.requiredBoolean(key: String): Boolean =
        this?.get(key) as? Boolean
            ?: throw IllegalArgumentException("Argument booléen invalide : $key.")

    private fun Map<*, *>?.requiredDouble(key: String): Double =
        when (val value = this?.get(key)) {
            is Double -> value
            is Int -> value.toDouble()
            is Float -> value.toDouble()
            is Long -> value.toDouble()
            else -> throw IllegalArgumentException("Argument numérique invalide : $key.")
        }

    private fun Map<*, *>?.requiredBytes(key: String): ByteArray =
        this?.get(key) as? ByteArray
            ?: throw IllegalArgumentException("Argument binaire invalide : $key.")

    private fun Map<*, *>?.requiredStringMap(key: String): Map<String, String> {
        val values = this?.get(key) as? Map<*, *>
            ?: throw IllegalArgumentException("Argument de données invalide : $key.")
        return values.entries.associate { (mapKey, value) ->
            val name = mapKey as? String
                ?: throw IllegalArgumentException("Clé de donnée invalide.")
            val content = value as? String
                ?: throw IllegalArgumentException("Valeur de donnée invalide.")
            name to content
        }
    }

    private fun Map<*, *>?.requiredStringList(key: String): List<String> {
        val values = this?.get(key) as? List<*>
            ?: throw IllegalArgumentException("Liste de données invalide : $key.")
        return values.map { value ->
            value as? String
                ?: throw IllegalArgumentException("Valeur de liste invalide : $key.")
        }
    }

    companion object {
        private const val TAG_PRESENCE = "TraceurPresence"
        private const val TAG_WIDGET = "TraceurWidget"
        private const val TAG_OFFLINE = "TraceurOffline"
        private const val TAG_CONTRAT = "TraceurContrat"
        private const val REQUEST_NOTIFICATIONS = 7412
        private const val REQUEST_SMS = 7413
        private const val CANAL_MESSAGES_ID = "traceur_messages"
        private const val CANAL_ALERTES_ID = "traceur_alertes_animaux"
        private const val MAX_ACCURACY_METERS = 30f
        private const val MAX_LOCATION_AGE_MS = 60_000L
        @Volatile
        private var notificationEventSink: EventChannel.EventSink? = null
        @Volatile
        private var pendingNotification: Map<String, String>? = null

        private fun publierOuGarderNotification(donnees: Map<String, String>) {
            val sink = notificationEventSink
            if (sink == null) {
                pendingNotification = donnees
            } else {
                sink.success(donnees)
            }
        }
    }
}