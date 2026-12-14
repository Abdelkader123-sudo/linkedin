# traceur_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Photos hors connexion

Les photos animales téléchargées sont mises en cache dans le stockage privé de
l’application, séparément par ferme et utilisateur. Une photo choisie hors connexion
est conservée comme fichier local et ajoutée à la file de synchronisation ; elle
reste visible sur l’appareil et est envoyée au backend au retour du réseau. Les
fichiers en attente sont supprimés de la file uniquement après confirmation du
serveur. Les images importées et téléchargées sont limitées à 4 Mo.

## Données conservées hors connexion

Sur Android, les préférences et paramètres sont enregistrés avec Preferences
DataStore, les caches et files de synchronisation avec Room (SQLite), et les
photos et tuiles de carte dans les fichiers privés de l’application. Flutter
transmet les données au stockage Kotlin via un canal natif ; aucun cache hors
ligne de l’application n’est écrit par Dart. Cette persistance hors ligne est
disponible sur Android uniquement. Les jetons d’authentification restent dans
le stockage chiffré.

Les fiches animales, les positions récentes, le troupeau et la zone de pâturage
sont conservés dans le stockage privé de l’application, séparément par ferme et
utilisateur. La carte et les pages correspondantes peuvent ainsi réafficher les
dernières données chargées quand le réseau est indisponible. Les fiches et les
photos locales en attente sont synchronisées au retour de la connexion.
Un état initial WebSocket sans zone ne remplace pas la dernière zone enregistrée ;
sa suppression n’est appliquée qu’à la réception de l’événement explicite de suppression.
Les alertes actives, les contacts, les conversations et les messages consultés
ainsi que la liste des utilisateurs sont également gardés en cache. Ces listes
sont rechargées depuis le serveur au rétablissement du WebSocket.
Les statistiques de temps de travail sont conservées par période et rechargées
automatiquement à la reconnexion.
Les tuiles de carte déjà consultées sont également conservées (cache limité à
250 Mo) ; une zone jamais chargée nécessite une connexion pour afficher son fond.

## Messagerie

La page Messages utilise le même backend et le même jeton JWT que la connexion.
Les conversations et les messages sont enregistrés dans MongoDB par le backend
FastAPI. L’application conserve aussi la liste des conversations et jusqu’aux
200 derniers messages chargés pour chaque conversation dans le stockage privé du
téléphone ; ils restent consultables hors connexion. L’envoi de nouveaux messages
nécessite toujours une connexion. Les endpoints protégés sont :

- `GET /messagerie/utilisateurs` : interlocuteurs disponibles ;
- `GET /messagerie/conversations` : conversations de l’utilisateur connecté ;
- `POST /messagerie/conversations/direct` : ouvrir ou retrouver une discussion privée ;
- `POST /messagerie/conversations/groupe` : créer un groupe ;
- `GET /messagerie/conversations/{id}/messages` et `POST` sur cette route :
  lire et envoyer les messages ;
- `POST /messagerie/conversations/{id}/membres` : ajouter des participants à un groupe.

Les nouveaux échanges apparaissent dans le chat grâce à une actualisation périodique.
Déployer le backend avant de publier une version de l’application qui utilise ces routes.
Le serveur doit exclure le compte connecté de `/messagerie/utilisateurs` et refuser
`POST /messagerie/conversations/direct` lorsque le destinataire est l’expéditeur.

Le choix d’apparence de l’image de fond est mémorisé sur l’appareil et restauré au
prochain lancement.

## Assistant IA conversationnel

L’assistant utilise la route authentifiée `POST /assistant/chat` du backend.
Il répond à partir des nombres d’utilisateurs et des statistiques d’animaux
calculés pour l’espace client connecté. Seuls les comptes propriétaires voient
la page par défaut ; le propriétaire peut accorder la permission « Assistant IA »
à un employé depuis la gestion des utilisateurs.

Configurez `GEMINI_API_KEY` dans les variables d’environnement du backend
(par exemple dans Render) et, si nécessaire, `GEMINI_MODEL` ; le modèle gratuit
par défaut est `gemini-3.5-flash-lite`. Créez la clé dans
[Google AI Studio](https://aistudio.google.com/api-keys) et ne la placez jamais
dans l’application Flutter. Le backend envoie à Google Gemini les derniers
messages et des statistiques agrégées, sans noms, identifiants, téléphones ni
fiches individuelles. Avec l’offre gratuite, Google peut utiliser les contenus
pour améliorer ses services et des examinateurs peuvent les consulter :
n’envoyez aucune donnée personnelle, sensible ou confidentielle. La conversation
n’est pas enregistrée par l’application.

## Annuaire téléphonique et contrat de vente

L’annuaire ne montre que les utilisateurs du même espace client qui ont explicitement
activé le partage de leur numéro. Le partage est désactivé par défaut ; le numéro
doit être enregistré sur le profil et l’utilisateur peut retirer son consentement.

Route authentifiée attendue pour l’annuaire :

- `GET /messagerie/annuaire` renvoie
  `{"telephone_partage":false,"contacts":[{"id":"…","nom":"…","prenom":"…","telephone":"…"}]}`.
  `contacts` ne contient que les autres membres du même espace client ayant consenti
  au partage ; ne jamais renvoyer le numéro du compte courant lorsqu’il ne partage
  pas son numéro.
- `PATCH /messagerie/annuaire/telephone` accepte
  `{"telephone_partage":true}` et renvoie la valeur effectivement enregistrée.
L’écran « Contrat de vente » ne charge aucune fiche ni donnée de compte depuis le
serveur. Le contrat est entièrement saisi sur l’appareil : vendeur, acheteur, un
ou plusieurs identifiants d’animaux, date, heure et lieu. Le vendeur n’est pas
prérempli avec le profil connecté. Le PDF est mis en page localement avec les
signatures vierges ; Android ouvre la boîte d’impression, où l’utilisateur peut
choisir « Enregistrer au format PDF ». L’exportation ne crée aucun enregistrement
côté serveur et fonctionne sans connexion.

Le backend utilisé par cette application n’est pas présent dans ce dépôt. Ces routes
doivent donc être implémentées et déployées côté serveur pour que l’annuaire puisse
fonctionner de bout en bout. Les éventuelles routes de fiches de vente côté backend
ne sont pas utilisées par l’écran mobile du contrat.

## Temps de travail déclaré

L’utilisateur peut démarrer et terminer une journée, puis suivre des tâches
successives pendant cette journée. Une seule journée et une seule tâche peuvent
être actives à la fois. Une tâche ne peut pas commencer sans journée active.
Les événements sont enregistrés dans Room, séparément par espace utilisateur,
et envoyés automatiquement dès que la connexion revient. Le serveur doit traiter
`evenement_id` comme une clé d’idempotence afin qu’une nouvelle tentative ne
crée pas de doublon.

Le backend doit exposer les routes authentifiées suivantes :

- `GET /temps-travail/etat` renvoie `journee_active` et `tache_active` (objet ou
  `null`), plus `journees_du_jour` et `taches_du_jour`. Une journée active
  contient `journee_id`, `debut_utc`, `date_locale` (`YYYY-MM-DD`) et
  `decalage_minutes`. Une tâche active contient `tache_id`, `journee_id`,
  `nom` et `debut_utc`. Les entrées terminées ajoutent `fin_utc` et
  `duree_secondes`.
- `POST /temps-travail/evenements` accepte un événement avec
  `evenement_id`, `type` (`journee_debut`, `journee_fin`, `tache_debut` ou
  `tache_fin`), `journee_id`, `tache_id`, `nom_tache`, `horodatage_utc`,
  `date_locale` et `decalage_minutes`. Les champs non applicables peuvent être
  `null`. Après enregistrement, la réponse doit contenir le même
  `evenement_id`. Les événements rejoués après une coupure doivent être
  idempotents. Le serveur valide les transitions et refuse les durées négatives.
- `GET /admin/temps-travail?debut=YYYY-MM-DD&fin=YYYY-MM-DD` est réservé au
  propriétaire de l’espace client. Il renvoie
  `{"utilisateurs":[{"utilisateur_id":"…","nom":"…","journees":[…]}]}`.
  Chaque journée contient `date_locale`, `duree_secondes` et `taches`
  (`nom`, `debut_utc`, `fin_utc`, `duree_secondes`). Le rapport doit inclure
  chaque date de la période, même sans activité, et ne jamais exposer les
  données d’un autre espace client.

La date locale de début et son décalage sont conservés avec chaque journée ;
les durées totales sont calculées côté serveur à partir des événements UTC.
Déployer le backend avec ces routes avant d’activer cette fonction en production.

### Présence GPS des utilisateurs (Android)

Le suivi de présence concerne les utilisateurs, pas les positions des animaux.
Pendant une journée de travail active, le service Android visible transmet une
position toutes les 10 minutes. Il s’arrête à la fin de la journée ou à la
déconnexion. Le démarrage demande l’autorisation de localisation en arrière-plan.
Si le GPS, l’autorisation ou le réseau manque, la supervision affiche une présence
non vérifiée ; une ancienne position ne reste jamais présentée comme actuelle
au-delà de 20 minutes. Android peut arrêter le service après un arrêt forcé de
l’application ou selon les restrictions d’économie d’énergie ; l’état redevient
alors « présence non vérifiée ».

Le propriétaire définit un centre et un rayon de travail (30 à 5 000 m) depuis
un téléphone situé sur place. Cette zone est indépendante de la zone de pâturage.
Le backend conserve le centre du site et le dernier rapport GPS de chaque
employé, sans historique de déplacements. Seul le propriétaire peut consulter
la position récente des utilisateurs de son espace. Le dernier rapport est
effacé à la fin de la journée ou automatiquement après 24 heures sans nouveau
rapport.

Routes supplémentaires à déployer avec le backend :

- `GET /temps-travail/presence/configuration` (utilisateur connecté) indique si
  le périmètre est défini et l’intervalle de suivi.
- `PUT /admin/temps-travail/presence/zone` (propriétaire uniquement) accepte
  `latitude`, `longitude` et `rayon_m`.
- `POST /temps-travail/presence` (utilisateur connecté) accepte
  `journee_id`, `latitude`, `longitude`, `precision_m` et `est_simulee`. Le
  serveur refuse un rapport sans journée active correspondante ou sans zone.
- `GET /admin/temps-travail/presence` (propriétaire uniquement) retourne l’état
  de chaque utilisateur du même client, sa tâche déclarée et l’heure du dernier
  relevé. Les coordonnées ne sont retournées que pour un rapport récent associé
  à une journée active.

Le GPS vérifie la position du téléphone, pas l’exécution réelle du travail ni
l’identité physique de la personne qui le porte. Les tâches restent déclaratives
et une position GPS peut être imprécise ou falsifiée ; ce mécanisme ne constitue
donc pas une preuve absolue de travail.

## Notifications Android

Les contrôles de notifications se trouvent dans **Réglages**. La surveillance
des alertes démarre à la demande de l’utilisateur, vérifie
`GET /alertes?actives=true&limite=100` toutes les 30 secondes et s’arrête après
la durée sélectionnée (30 minutes à 6 heures) ou à la demande. Elle utilise un
foreground service Android et nécessite une connexion Internet ainsi que
l’autorisation de notifications. Le service peut continuer lorsque l’application
quitte l’écran et renouvelle sa session si le jeton d’accès expire. Android peut
toutefois interrompre un service après un arrêt forcé de l’application, un
redémarrage du téléphone ou certaines restrictions d’économie d’énergie.

La connexion temps réel (WebSocket) est, elle, suspendue lorsque l’application
passe en arrière-plan puis rétablie à son retour. Un état « déconnecté » temporaire
dans l’application ne signifie donc pas que la session utilisateur a été effacée.

Les appels natifs passent par `lib/native/canaux.dart` :

- `traceur_app/notifications` : permission, jeton d’enregistrement FCM,
  démarrage/arrêt et état de la surveillance ;
- `traceur_app/notifications/open_events` : ouverture de l’onglet Alertes ou
  Messages après un appui sur une notification.

Les notifications de messages sont envoyées par Firebase Cloud Messaging. Le
backend garde les jetons d’enregistrement FCM dans le champ historique
`utilisateurs.fcm_installation_ids` via les endpoints authentifiés `POST` et
`DELETE /messagerie/installation-fcm`. Le texte du message n’est jamais inclus
dans la notification. Les envois contiennent un bloc `notification` qu’Android
affiche en arrière-plan ou lorsque l’application n’est plus ouverte, ainsi que
des données pour ouvrir la conversation après un appui. En premier plan,
l’application affiche la notification via son service Android.
L’application resynchronise le jeton FCM avec le backend au retour au premier
plan. Si le backend signale qu’un jeton est « non enregistré », vérifiez aussi
que le `project_id` du compte de service Firebase du backend correspond au
projet indiqué dans `android/app/google-services.json`.
Déployez aussi le backend modifié : le jeton FCM doit y être envoyé comme
jeton (`token`), et non comme identifiant d’installation (`fid`).

Pour activer les notifications réelles :

1. Créez un projet Firebase et ajoutez-y une application Android dont le
   package est `com.example.traceur_app`.
2. Téléchargez `google-services.json` dans `android/app/` (ce fichier est
   ignoré par Git) et activez Firebase Cloud Messaging dans le projet.
3. Dans les variables d’environnement Render du backend, ajoutez
   `FIREBASE_SERVICE_ACCOUNT_JSON` avec le contenu JSON d’un compte de service
   Firebase. Ne placez pas cette clé privée dans le dépôt, l’application ou le
   chat.
4. Redéployez le backend puis reconstruisez l’application Android.

Sans les deux configurations Firebase, la surveillance native reste disponible,
mais l’inscription aux notifications de messages indique explicitement que
Firebase n’est pas configuré.

## Création d’un espace client

Sur l’écran de connexion, touchez cinq fois rapidement pour afficher le bouton
**Nouveau client**. L’inscription nécessite un code d’activation à usage unique.
Le formulaire peut le scanner depuis le QR fourni par l’administrateur ou
permettre de saisir le code manuellement. La vérification d’empreinte ne fait
pas partie de la création d’un nouvel espace. Les comptes existants qui ont déjà
enregistré la biométrie peuvent continuer à la demander à la connexion. Le numéro
client attribué doit être conservé pour identifier l’espace et l’associer aux
appareils MQTT. Il est facultatif à la connexion tant que les identifiants
désignent un seul compte ; il devient nécessaire si plusieurs espaces ont le
même nom et mot de passe.

Avant l’inscription, l’administrateur du backend doit définir le secret
`CLIENT_ENROLLMENT_ADMIN_KEY` dans l’environnement du serveur. L’administrateur
ouvre ensuite `https://<backend>/admin/codes-activation`, saisit cette clé dans
la page protégée et génère un QR à usage unique (un jour par défaut, durée
modifiable jusqu’à 365 jours). Cette clé reste côté opérateur ; elle ne doit
jamais être intégrée à l’application mobile. Le backend ne conserve que le
hachage du code d’activation.

Après une inscription ou une connexion, l’application conserve la session dans
le stockage sécurisé du téléphone et la restaure au prochain lancement. Le
backend renouvelle les jetons d’accès ; **Se déconnecter** révoque la session
pour obliger à saisir de nouveau les identifiants. Déployer le backend avant
de publier cette version mobile.

Les données métier, utilisateurs, conversations, animaux et alertes sont
filtrés par l’espace client connecté. Pour rattacher un nouvel animal reçu par
MQTT avant qu’il existe dans la base, le message du collier doit inclure son
`numero_client`; `ferme` peut aussi être envoyé pour préciser sa ferme. Les
anciennes données sont rattachées au premier super administrateur existant lors
de l’initialisation du backend.

## Affectation des colliers

La page **Colliers** du compte propriétaire liste les identifiants détectés par
le backend. Le champ recommandé dans les messages MQTT est `collier_id`.
L’ingestion accepte aussi `device_id`, `imei`, `numero_serie` et
`serial_number`. Le numéro client peut être dans le message ou dans le sujet
`farm/{numero_client}/data`. Si le matériel envoie déjà son identifiant unique
sous l’un de ces noms, aucun changement matériel n’est nécessaire ; sinon, son
logiciel doit inclure cet identifiant dans les messages.

Le backend reconnaît un collier après son premier signal MQTT. Les
réaffectations côté serveur sont horodatées : chaque mesure est reliée à l’animal
qui portait le collier à l’heure de la mesure. L’historique n’est pas réétiqueté.
Tant qu’un collier n’est pas affecté, il n’est pas publié comme position d’un
animal.

Depuis la page des animaux, l’action Bluetooth **Identifier un collier** permet
de rechercher un nom BLE `COL-XXX` pendant cinq minutes maximum et d’afficher
une proximité estimée à partir du RSSI. Après confirmation, l’éleveur prend une
photo avec la caméra, choisit un animal déjà présent dans la liste, puis
l’application enregistre la photo et associe le collier à cet identifiant. Le
scan nécessite les autorisations Bluetooth (Android 12 et versions ultérieures)
ou la localisation (anciennes versions Android). Le Bluetooth doit être activé.

### Exemple de firmware ESP32

L’exemple [`esp32_gps_mqtt_ble.ino`](examples/esp32_gps_mqtt_ble/esp32_gps_mqtt_ble.ino)
lit un GPS UART, annonce le nom BLE `COL-001` pour l’identification de proximité
et publie les positions sur `farm/{numero_client}/data`. Il utilise ArduinoJson,
PubSubClient et TinyGPSPlus, ainsi que la bibliothèque BLE fournie avec le cœur
Arduino ESP32. Les broches GPS RX/TX dans le fichier sont des exemples à adapter
au câblage de la carte.

Renseignez le Wi-Fi, l’adresse du broker MQTT, le numéro client et l’identifiant
du collier avant le téléversement. L’adresse du broker doit être joignable depuis
le réseau Wi-Fi de la carte : `localhost` désigne la machine où tourne le
programme, pas l’ESP32. Le fichier `consumers.py` fourni séparément écoute les
topics `agriculture/temperature` et `agriculture/humidity` ; adaptez ses
abonnements et le format du message si c’est ce consommateur qui reçoit les
positions. N’exposez pas un broker MQTT sans authentification/TLS sur Internet
et ne publiez pas de vrais identifiants Wi-Fi dans le dépôt.

## Modules natifs du mini-projet GPS bétail

| Canal | Type | Méthodes / événements | Paramètres | Fichier Kotlin |
|---|---|---|---|---|
| `sms/recus` | Method + Event | `requestPermission`, `hasPermission`, `getLastSms` / `sms/recus/events` | aucun pour lecture ; permission Android à l’exécution | `SmsReceiver.kt`, `MainActivity.kt` |
| `sms/recus/events` | Event | réception d’un SMS | `sender`, `message`, `timestamp` | `SmsReceiver.kt` |
| `traceur_app/notifications` | Method | `requestNotificationPermission`, `getFcmRegistrationToken`, `startAlertMonitoring`, `stopAlertMonitoring`, `isAlertMonitoringActive` | URL, jetons, durée, titre et texte | `MainActivity.kt`, `AlertMonitoringService.kt` |
| `traceur_app/notifications/open_events` | Event | ouverture depuis une notification | `notification_type`, identifiant facultatif | `MainActivity.kt` |
| `traceur_app/widget` | Method | `saveAuth`, `readAuth`, `updateAlertCount`, `clearAuth` | URL, jetons, nombre d’animaux hors zone | `MainActivity.kt`, `AlertesWidget.kt` |
| `traceur_app/work_presence` | Method | `start`, `stop`, `isRunning`, `currentLocation`, `openLocationSettings` | identifiant de journée et URL | `MainActivity.kt`, `PresenceEmployeService.kt` |
| `traceur_app/offline_storage` | Method | lecture, écriture, suppression, DataStore, Room, photos et tuiles | `scope`, `key`, `value`, `prefix` | `MainActivity.kt`, `OfflinePersistence.kt` |
| `traceur_app/sales_contract` | Method | `printSaleContract` | données du contrat | `MainActivity.kt`, `ContratVentePrintAdapter.kt` |

### M1 — réception native des SMS de secours

Le `SmsReceiver` Android lit les SMS reçus, conserve le dernier SMS sur l’appareil
et l’envoie à Dart par le canal `sms/recus`. La permission `RECEIVE_SMS` est déclarée
dans le manifeste et demandée à l’exécution. Un SMS reçu sans l’application ouverte
reste disponible via `getLastSms`.

### M2 — alerte native en arrière-plan

Le service [AlertMonitoringService.kt](android/app/src/main/kotlin/com/example/traceur_app/AlertMonitoringService.kt)
vérifie les alertes HTTP toutes les 30 secondes pendant une durée limitée. Les
notifications métier ajoutent une action **Voir les alertes** qui ouvre `MainActivity`
dans l’onglet des alertes.

### M3 — widget d’écran d’accueil

Le widget Glance affiche le nombre distinct d’animaux ayant une alerte active de
type `sortie_zone`. Il devient rouge lorsqu’au moins un animal est hors zone,
et affiche un état hors connexion lorsqu’Internet est indisponible. Le WorkManager
périodique récupère la donnée depuis l’URL sécurisée reçue depuis Flutter.

Les seuils numériques d’alerte peuvent être enregistrés avec les méthodes
`lirePreferenceDouble` / `ecrirePreferenceDouble` du canal
`traceur_app/offline_storage`, puis lus depuis DataStore via
`readPreferenceDouble` / `writePreferenceDouble`.
