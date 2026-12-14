#!/usr/bin/env python3
"""
MedReminder - Systeme de rappel de medicaments sur Raspberry Pi 4
VERSION CORRIGEE v2.8 - Corrections de compatibilite Pi/Web pour demo

CORRECTIONS v2.7 (critiques pour la validation):
  [FIX-R] CRITIQUE - Double declenchement alarme Pi+Web: ajout check_web_override()
          appelee dans mode_watcher() toutes les 3s. Si le Dashboard web marque
          un medicament comme 'pris' (source=manual_dashboard) PENDANT que
          l'alarme hardware sonne, le Pi arrete immediatement buzzer+LED.
          Sans ce fix: le buzzer continue meme apres que le prof clique sur le web.

  [FIX-M] CRITIQUE - Race condition alarm_start_time: variable initialisee
          hors du lock dans trigger_alarm(), pouvant causer None dans
          check_alarm_timeout(). CORRECTION: initialisation atomique.

  [FIX-N] CRITIQUE - Gestion erreur RFID: ajout compteur d'erreurs
          consecutives. Apres 10 erreurs, le systeme signale un etat
          critique dans Firebase et attend 30s avant retry.

  [FIX-O] IMPORTANT - Retry universel Firebase: wrapper @retry_firebase
          applique a TOUTES les operations Firebase (load, mode, status).

  [FIX-P] IMPORTANT - Nettoyage session robuste: verification au demarrage
          + toutes les heures (pas seulement a minuit), avec persistance
          de la date dans un fichier local.

  [FIX-Q] MINEUR - Synchronisation timezone: ajout champ 'timezone' dans
          system_status pour verification cote web.
"""

import RPi.GPIO as GPIO
import time
import threading
import schedule
from datetime import datetime, timezone, date, timedelta
import firebase_admin
from firebase_admin import credentials, firestore
from mfrc522 import SimpleMFRC522
import signal
import sys
import os
import socket
import functools

# FIX-J: forcer la timezone Africa/Tunis (Python 3.9+)
try:
    from zoneinfo import ZoneInfo
    TUNIS_TZ = ZoneInfo("Africa/Tunis")
except ImportError:
    try:
        import pytz
        TUNIS_TZ = pytz.timezone("Africa/Tunis")
    except ImportError:
        print("[AVERTISSEMENT] zoneinfo et pytz non disponibles.")
        print("  Installez: pip3 install pytz --break-system-packages")
        TUNIS_TZ = None

# ==================== CONFIGURATION ====================
LED_VERTE = 27
LED_ROUGE = 17
BUZZER    = 22

CREDENTIALS_PATH = "/home/sem2/service-account-key.json"
SESSION_FILE = "/tmp/medreminder_session_date.txt"
ALARM_TIMEOUT_SEC = 30 * 60
FIREBASE_RETRY_COUNT = 3
RFID_ERROR_THRESHOLD = 10

# ==================== DECORATEUR RETRY ====================
def retry_firebase(retries=FIREBASE_RETRY_COUNT, delay=1):
    """FIX-O: Decorateur retry pour toutes les operations Firebase."""
    def decorator(func):
        @functools.wraps(func)
        def wrapper(*args, **kwargs):
            last_exception = None
            for attempt in range(retries):
                try:
                    return func(*args, **kwargs)
                except Exception as e:
                    last_exception = e
                    if attempt < retries - 1:
                        print(f"[Retry] {func.__name__} tentative {attempt+1}/{retries}: {e}")
                        time.sleep(delay)
                    else:
                        print(f"[ERREUR] {func.__name__} echec apres {retries} tentatives: {e}")
                        raise last_exception
            return None
        return wrapper
    return decorator

# ==================== INITIALISATION ====================
@retry_firebase(retries=3, delay=2)
def init_firebase():
    """Initialise Firebase avec gestion d'erreur robuste."""
    try:
        if not firebase_admin._apps:
            if not os.path.exists(CREDENTIALS_PATH):
                print(f"[ERREUR CRITIQUE] Fichier credentials non trouve: {CREDENTIALS_PATH}")
                sys.exit(1)
            cred = credentials.Certificate(CREDENTIALS_PATH)
            firebase_admin.initialize_app(cred)
            print("[Firebase] Initialisation reussie")
        return firestore.client()
    except Exception as e:
        print(f"[ERREUR CRITIQUE] Firebase: {e}")
        sys.exit(1)

db = init_firebase()

try:
    rfid = SimpleMFRC522()
    print("[RFID] Lecteur MFRC522 initialise")
except Exception as e:
    print(f"[ERREUR CRITIQUE] RFID: {e}")
    sys.exit(1)

# Variables globales
lock = threading.Lock()
medications = []
alarme_active = False
medicament_attendu = None
current_mode = "normal"
system_running = True
medicaments_pris_session = set()
current_minute = 0
blink_thread_ref = None
alarm_start_time = None
start_time = time.time()
rfid_error_count = 0
rfid_error_last_time = 0

# FIX-P: date de session persistante
last_session_date = date.today().isoformat()
if os.path.exists(SESSION_FILE):
    try:
        with open(SESSION_FILE, 'r') as f:
            last_session_date = f.read().strip()
    except:
        pass

_last_checked_minute = None

# ==================== GPIO ====================
def init_gpio():
    try:
        GPIO.setmode(GPIO.BCM)
        GPIO.setwarnings(False)
        GPIO.setup(LED_VERTE, GPIO.OUT)
        GPIO.setup(LED_ROUGE, GPIO.OUT)
        GPIO.setup(BUZZER, GPIO.OUT)
        GPIO.output(LED_VERTE, GPIO.LOW)
        GPIO.output(LED_ROUGE, GPIO.LOW)
        GPIO.output(BUZZER, GPIO.LOW)
        print("[GPIO] Initialisation terminee")
    except Exception as e:
        print(f"[ERREUR CRITIQUE] GPIO: {e}")
        sys.exit(1)

def cleanup_gpio():
    print("[GPIO] Nettoyage...")
    try:
        GPIO.output(LED_VERTE, GPIO.LOW)
        GPIO.output(LED_ROUGE, GPIO.LOW)
        GPIO.output(BUZZER, GPIO.LOW)
    except:
        pass
    GPIO.cleanup()
    print("[GPIO] Nettoyage effectue")

# ==================== UTILITAIRES ====================
def get_utc_now():
    return datetime.now(timezone.utc)

def get_local_now():
    if TUNIS_TZ is not None:
        return datetime.now(TUNIS_TZ)
    return datetime.now()

def get_local_time_str():
    return get_local_now().strftime("%H:%M")

def normalize_time_str(t):
    if not t:
        return t
    parts = str(t).strip().split(":")
    if len(parts) == 2:
        try:
            return f"{int(parts[0]):02d}:{int(parts[1]):02d}"
        except ValueError:
            return t
    return t

def get_today_str():
    return get_local_now().strftime("%Y-%m-%d")

def get_ip_address():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "unknown"

# ==================== FIREBASE (avec retry universel) ====================
@retry_firebase(retries=FIREBASE_RETRY_COUNT, delay=1)
def firebase_add_doc(collection_name, doc_data):
    db.collection(collection_name).add(doc_data)
    return True

@retry_firebase(retries=3, delay=2)
def load_medications():
    """FIX-O: Retry sur chargement des medicaments."""
    global medications
    docs = db.collection('medications').stream()
    new_meds = []
    for doc in docs:
        med = doc.to_dict()
        med['id'] = doc.id
        if 'scheduledTime' in med:
            med['scheduledTime'] = normalize_time_str(med['scheduledTime'])
        new_meds.append(med)
    with lock:
        medications = new_meds
    print(f"[Firebase] {len(medications)} medicament(s) charge(s)")
    for med in medications:
        print(f"   - {med.get('name', 'N/A')} a {med.get('scheduledTime', 'N/A')} (ID: {med.get('rfidId', 'N/A')})")
    return True

@retry_firebase(retries=3, delay=2)
def get_current_mode():
    """FIX-O: Retry sur lecture du mode."""
    global current_mode
    doc_ref = db.collection('system_config').document('rfid_mode')
    doc = doc_ref.get()
    if doc.exists:
        new_mode = doc.to_dict().get('mode', 'normal')
        with lock:
            if new_mode != current_mode:
                current_mode = new_mode
                print(f"[Mode] Change: {current_mode}")
    else:
        doc_ref.set({
            'mode': 'normal',
            'updatedAt': firestore.SERVER_TIMESTAMP,
            'updatedBy': 'raspberry_pi'
        })
        with lock:
            current_mode = 'normal'
    return current_mode

@retry_firebase(retries=2, delay=1)
def log_scan_to_firestore(rfid_id, scan_type, medication_found=None):
    doc = {
        'rfidId': str(rfid_id),
        'mode': scan_type,
        'medicationFound': medication_found,
        'timestamp': firestore.SERVER_TIMESTAMP,
        'scannedBy': 'raspberry_pi',
        'date': get_today_str()
    }
    firebase_add_doc('temp_scans', doc)
    print(f"[Scan] Enregistre: {rfid_id}")
    return True

@retry_firebase(retries=2, delay=1)
def log_medication_taken(medication_id, success, attempted_rfid=None,
                         medication_name=None, scheduled_time=None,
                         user_id='raspberry_pi', source=None, reason=None):
    if source is None:
        source = 'rfid_scan'
    if reason is None:
        if success:
            reason = 'Prise confirmee par RFID'
        elif source == 'auto_timeout':
            reason = 'Timeout - medicament non pris dans 30 minutes'
        else:
            reason = 'Mauvais medicament scanne'

    today = get_today_str()

    # FIX-E + FIX-K: Verifier doublons (taken ET missed)
    try:
        if success:
            existing = db.collection('medication_logs') \
                         .where('medicationId', '==', medication_id) \
                         .where('date', '==', today) \
                         .where('status', '==', 'taken') \
                         .limit(1) \
                         .stream()
            for _ in existing:
                print(f"[Log] Doublon 'taken' detecte pour {medication_name} ({today}), log ignore")
                return True
        else:
            existing_missed = db.collection('medication_logs') \
                                .where('medicationId', '==', medication_id) \
                                .where('date', '==', today) \
                                .where('status', '==', 'missed') \
                                .limit(1) \
                                .stream()
            for _ in existing_missed:
                print(f"[Log] Doublon 'missed' detecte pour {medication_name} ({today}), log ignore")
                return True
            existing_taken = db.collection('medication_logs') \
                               .where('medicationId', '==', medication_id) \
                               .where('date', '==', today) \
                               .where('status', '==', 'taken') \
                               .limit(1) \
                               .stream()
            for _ in existing_taken:
                print(f"[Log] Log 'taken' existe deja pour {medication_name}, pas de log 'missed' cree")
                return True
    except Exception as e:
        print(f"[AVERTISSEMENT] Verification doublon echouee: {e}")

    doc = {
        'medicationId':   medication_id,
        'medicationName': medication_name or 'Inconnu',
        'rfidId':         str(attempted_rfid) if attempted_rfid else '',
        'scheduledTime':  scheduled_time or '',
        'date':           today,
        'status':         'taken' if success else 'missed',
        'reason':         reason,
        'detectedAt':     firestore.SERVER_TIMESTAMP,
        'userId':         user_id,
        'source':         source,
        'success':        success,
        'method':         'rfid' if source == 'rfid_scan' else 'auto',
        'device':         'raspberry_pi_4'
    }
    firebase_add_doc('medication_logs', doc)
    status_str = "✓ PRIS" if success else "✗ MANQUE"
    print(f"[Log] {status_str}: {medication_name} a {scheduled_time}")
    return True

@retry_firebase(retries=2, delay=1)
def update_system_status():
    """FIX-F + FIX-Q: Mise a jour statut avec timezone."""
    with lock:
        mode_snap       = current_mode
        alarm_snap      = alarme_active
        meds_count      = len(medications)
        med_att         = medicament_attendu
        start_snap      = alarm_start_time

    alarm_remaining = None
    if alarm_snap and start_snap is not None:
        elapsed = time.time() - start_snap
        alarm_remaining = max(0, int(ALARM_TIMEOUT_SEC - elapsed))

    status_ref = db.collection('system_status').document('raspberry_pi')
    status_ref.set({
        'lastSeen': firestore.SERVER_TIMESTAMP,
        'mode': mode_snap,
        'alarmActive': alarm_snap,
        'alarmRemainingSeconds': alarm_remaining,
        'medicationsCount': meds_count,
        'currentMedication': med_att.get('name') if med_att else None,
        'currentMedicationId': med_att.get('id') if med_att else None,
        'ipAddress': get_ip_address(),
        'uptime': time.time() - start_time,
        'version': '2.8-fixed',
        'timezone': 'Africa/Tunis',
        'timezoneOffset': '+01:00',
        'rfidStatus': 'error' if rfid_error_count >= RFID_ERROR_THRESHOLD else 'ok',
        'rfidErrorCount': rfid_error_count
    })

# ==================== RFID ====================
def read_rfid_blocking():
    try:
        print("[RFID] En attente d'un badge...")
        id_val, text = rfid.read()
        rfid_id = str(id_val).strip()
        print(f"[RFID] Badge lu: {rfid_id}")
        return rfid_id
    except Exception as e:
        print(f"[ERREUR] Lecture RFID: {e}")
        return None

# ==================== ALARME ====================
def blink_red_led():
    while True:
        with lock:
            if not alarme_active:
                break
        GPIO.output(LED_ROUGE, GPIO.HIGH)
        time.sleep(0.5)
        with lock:
            if not alarme_active:
                break
        GPIO.output(LED_ROUGE, GPIO.LOW)
        time.sleep(0.5)
    GPIO.output(LED_ROUGE, GPIO.LOW)

def trigger_alarm():
    """FIX-M: Initialisation atomique de alarm_start_time."""
    global alarme_active, blink_thread_ref, alarm_start_time

    # FIX-M: Toute l'initialisation sous lock pour atomicite
    with lock:
        if alarme_active:
            return
        alarme_active = True
        alarm_start_time = time.time()  # Initialise ICI sous lock
        med_att = medicament_attendu

    med_name = med_att.get('name', 'medicament') if med_att else 'medicament'
    print(f"\n{'='*50}")
    print(f"[ALARME] HEURE DE PRISE: {med_name} !")
    print(f"{'='*50}\n")

    for _ in range(5):
        GPIO.output(BUZZER, GPIO.HIGH)
        GPIO.output(LED_ROUGE, GPIO.HIGH)
        time.sleep(0.2)
        GPIO.output(BUZZER, GPIO.LOW)
        GPIO.output(LED_ROUGE, GPIO.LOW)
        time.sleep(0.1)

    if blink_thread_ref is not None and blink_thread_ref.is_alive():
        blink_thread_ref.join(timeout=2.0)

    blink_thread_ref = threading.Thread(target=blink_red_led, daemon=True, name="BlinkLED")
    blink_thread_ref.start()

def stop_alarm():
    global alarme_active, alarm_start_time
    with lock:
        alarme_active    = False
        alarm_start_time = None
    GPIO.output(LED_ROUGE, GPIO.LOW)
    GPIO.output(BUZZER, GPIO.LOW)
    print("[ALARME] Arretee")

def success_feedback():
    GPIO.output(LED_VERTE, GPIO.HIGH)
    time.sleep(0.5)
    GPIO.output(LED_VERTE, GPIO.LOW)
    time.sleep(0.2)
    GPIO.output(LED_VERTE, GPIO.HIGH)
    time.sleep(0.5)
    GPIO.output(LED_VERTE, GPIO.LOW)

def error_feedback():
    for _ in range(3):
        GPIO.output(LED_ROUGE, GPIO.HIGH)
        time.sleep(0.3)
        GPIO.output(LED_ROUGE, GPIO.LOW)
        time.sleep(0.2)

# ==================== VERIFICATION MEDICAMENTS ====================
def check_schedule_realtime():
    global _last_checked_minute

    now = get_local_now()
    current_hhmm = now.strftime("%H:%M")

    if now.second != 0:
        return False
    if current_hhmm == _last_checked_minute:
        return False
    _last_checked_minute = current_hhmm

    return _do_check_schedule(current_hhmm)

def check_schedule():
    now = get_local_time_str()
    print(f"[Schedule] Verification periodique: {now}")
    load_medications()
    return _do_check_schedule(now)

def _do_check_schedule(now_str):
    global medicament_attendu

    med_a_declencher = None

    with lock:
        if alarme_active:
            return False

        meds_a_prendre = []
        for med in medications:
            med_time = med.get('scheduledTime')
            if med_time == now_str:
                session_key = f"{med['id']}_{now_str}_{get_today_str()}"
                if session_key not in medicaments_pris_session:
                    meds_a_prendre.append(med)

        if meds_a_prendre:
            medicament_attendu = meds_a_prendre[0]
            med_a_declencher = medicament_attendu
            print(f"[Schedule] ALARME: {medicament_attendu['name']} a prendre!")

    if med_a_declencher is not None:
        trigger_alarm()
        return True

    return False

def verify_medication(rfid_id):
    global alarme_active, medicament_attendu, medicaments_pris_session

    with lock:
        mode     = current_mode
        is_alarm = alarme_active
        med_att  = medicament_attendu

    if mode != "normal":
        print(f"[Mode] Actuel: {mode} - verification medicament ignoree")
        return False

    if not is_alarm:
        print("[Verify] Aucune alarme active")
        return False

    if not med_att:
        print("[Verify] Aucun medicament attendu")
        return False

    expected_rfid = str(med_att.get('rfidId', '') or '').strip()
    rfid_id       = str(rfid_id).strip()
    med_id        = med_att['id']
    med_name      = med_att.get('name', 'Inconnu')
    med_time      = med_att.get('scheduledTime')

    if rfid_id == expected_rfid:
        print(f"[Verify] MEDICAMENT CORRECT: {med_name}")
        success_feedback()

        session_key = f"{med_id}_{med_time}_{get_today_str()}"
        with lock:
            medicaments_pris_session.add(session_key)

        log_medication_taken(med_id, True, rfid_id, med_name, med_time)

        now = get_local_time_str()
        remaining = []
        with lock:
            for med in medications:
                if (med.get('scheduledTime') == now
                        and med['id'] != med_id
                        and f"{med['id']}_{now}_{get_today_str()}" not in medicaments_pris_session):
                    remaining.append(med)

        if remaining:
            print(f"[Verify] Encore {len(remaining)} medicament(s) a prendre")
            stop_alarm()
            with lock:
                medicament_attendu = remaining[0]
            trigger_alarm()
        else:
            print("[Verify] Tous les medicaments pris - alarme arretee")
            stop_alarm()
            with lock:
                medicament_attendu = None

        return True

    else:
        print(f"[Verify] MAUVAIS MEDICAMENT!")
        print(f"   Attendu: {expected_rfid}")
        print(f"   Scanne:  {rfid_id}")
        error_feedback()
        log_medication_taken(med_id, False, rfid_id, med_name, med_time)
        return False

# ==================== THREADS ====================
def check_alarm_timeout():
    global medicament_attendu

    with lock:
        is_alarm = alarme_active
        start    = alarm_start_time
        med_att  = medicament_attendu

    if not is_alarm or start is None:
        return

    elapsed = time.time() - start
    if elapsed < ALARM_TIMEOUT_SEC:
        remaining = int(ALARM_TIMEOUT_SEC - elapsed)
        if remaining % 60 == 0:
            print(f"[Alarme] Temps restant: {remaining // 60} min avant arret auto")
        return

    med_name = med_att.get('name', 'Inconnu') if med_att else 'Inconnu'
    med_id   = med_att.get('id')              if med_att else None
    med_time = med_att.get('scheduledTime')   if med_att else None
    print(f"[TIMEOUT] Alarme auto-stoppee apres {ALARM_TIMEOUT_SEC // 60} min: {med_name}")

    if med_id:
        log_medication_taken(
            medication_id   = med_id,
            success         = False,
            attempted_rfid  = None,
            medication_name = med_name,
            scheduled_time  = med_time,
            user_id         = 'auto_timeout',
            source          = 'auto_timeout',
            reason          = 'Timeout - medicament non pris dans 30 minutes'
        )

    stop_alarm()
    with lock:
        medicament_attendu = None

@retry_firebase(retries=2, delay=1)
def check_web_override():
    """
    [FIX-R] Detecte si le Dashboard web a marque un medicament comme 'pris'
    manuellement PENDANT que l'alarme hardware est active.
    Sans ce correctif : le prof clique 'Marquer pris' sur le web,
    le log est ecrit, mais le buzzer/LED continuent de sonner.
    Ce check tourne toutes les 3s dans mode_watcher().
    """
    global alarme_active, medicament_attendu, medicaments_pris_session

    with lock:
        if not alarme_active or medicament_attendu is None:
            return
        med_id   = medicament_attendu.get('id')
        med_name = medicament_attendu.get('name', 'Inconnu')
        med_time = medicament_attendu.get('scheduledTime')

    if not med_id:
        return

    today = get_today_str()

    try:
        existing = db.collection('medication_logs') \
                     .where('medicationId', '==', med_id) \
                     .where('date', '==', today) \
                     .where('status', '==', 'taken') \
                     .limit(1) \
                     .stream()

        for doc_snap in existing:
            source = doc_snap.to_dict().get('source', '')
            if source in ('manual_dashboard', 'web_dashboard', 'dashboard'):
                print(f"[Override] Prise confirmee via Dashboard web pour '{med_name}', arret alarme hardware")
                stop_alarm()
                success_feedback()
                session_key = f"{med_id}_{med_time}_{today}"
                with lock:
                    medicaments_pris_session.add(session_key)
                    medicament_attendu = None
            return  # log trouve (taken par n'importe quelle source) -> ne pas relancer

    except Exception as e:
        print(f"[AVERTISSEMENT] check_web_override: {e}")


def mode_watcher():
    global system_running
    print("[Thread] Mode watcher demarre")
    while system_running:
        try:
            get_current_mode()
            update_system_status()
            check_alarm_timeout()
            check_web_override()   # [FIX-R] Synchronisation alarme web <-> hardware
        except Exception as e:
            print(f"[ERREUR] Mode watcher: {e}")
        time.sleep(3)

def rfid_listener():
    """FIX-N: Gestion robuste des erreurs RFID avec compteur."""
    global system_running, rfid_error_count, rfid_error_last_time
    print("[Thread] RFID listener demarre")

    while system_running:
        try:
            with lock:
                mode = current_mode

            rfid_id = None
            if mode in ["normal", "scan_only", "identify"]:
                rfid_id = read_rfid_blocking()

            if rfid_id:
                # Reset compteur d'erreurs en cas de succes
                if rfid_error_count > 0:
                    print(f"[RFID] Recuperation apres {rfid_error_count} erreurs")
                    rfid_error_count = 0

                if mode == "normal":
                    with lock:
                        has_alarm = alarme_active
                    if has_alarm:
                        verify_medication(rfid_id)
                    else:
                        print("[RFID] Scan ignore - pas d'alarme active")

                elif mode == "scan_only":
                    print(f"[Mode Scan] ID lu: {rfid_id}")
                    success_feedback()
                    log_scan_to_firestore(rfid_id, 'scan_only')

                elif mode == "identify":
                    print(f"[Mode Identify] ID lu: {rfid_id}")
                    med_found = None
                    with lock:
                        for med in medications:
                            if str(med.get('rfidId', '')).strip() == rfid_id:
                                med_found = med
                                break
                    if med_found:
                        print(f"[Identify] Trouve: {med_found.get('name')}")
                        success_feedback()
                        log_scan_to_firestore(rfid_id, 'identify', med_found.get('name'))
                    else:
                        print("[Identify] Aucun medicament trouve")
                        error_feedback()
                        log_scan_to_firestore(rfid_id, 'identify', None)
            else:
                # FIX-B: sleep pour eviter boucle CPU
                time.sleep(0.1)

        except Exception as e:
            rfid_error_count += 1
            rfid_error_last_time = time.time()
            print(f"[ERREUR] RFID listener ({rfid_error_count}/{RFID_ERROR_THRESHOLD}): {e}")

            # FIX-N: Si trop d'erreurs, attendre plus longtemps
            if rfid_error_count >= RFID_ERROR_THRESHOLD:
                print(f"[CRITIQUE] RFID en erreur critique ({rfid_error_count} erreurs)")
                print("[CRITIQUE] Verifiez le cablage du lecteur MFRC522")
                time.sleep(30)  # Attendre 30s avant retry
                rfid_error_count = max(0, rfid_error_count - 5)  # Decrementer progressivement
            else:
                time.sleep(1)

# ==================== TACHES PERIODIQUES ====================
def periodic_health_check():
    now_str = get_utc_now().strftime('%H:%M:%S')
    with lock:
        status = f"Mode: {current_mode} | Alarme: {'ACTIVE' if alarme_active else 'inactive'} | Meds: {len(medications)}"
    print(f"[Heartbeat] {now_str} | {status}")

def periodic_reload():
    print("[Reload] Rechargement des medicaments...")
    load_medications()

def clear_old_session_data():
    global medicaments_pris_session, last_session_date
    today = get_local_now().date().isoformat()
    print(f"[Cleanup] Reinitialisation des donnees de session ({today})")
    with lock:
        medicaments_pris_session.clear()
    last_session_date = today
    # FIX-P: Persister la date
    try:
        with open(SESSION_FILE, 'w') as f:
            f.write(today)
    except:
        pass

def check_session_date():
    """FIX-P: Verification toutes les heures + au demarrage."""
    today = get_local_now().date().isoformat()
    if today != last_session_date:
        print(f"[Cleanup] Nouveau jour detecte ({today}), nettoyage session...")
        clear_old_session_data()

# ==================== GESTION SIGNALS ====================
def signal_handler(sig, frame):
    global system_running
    print("\n\n[STOP] Signal d'arret recu...")
    system_running = False
    stop_alarm()
    cleanup_gpio()
    print("[STOP] Systeme arrete proprement")
    sys.exit(0)

signal.signal(signal.SIGINT, signal_handler)
signal.signal(signal.SIGTERM, signal_handler)

# ==================== MAIN ====================
def main():
    global system_running, current_minute

    print("="*60)
    print("  MedReminder - Systeme de rappel de medicaments")
    print("  Raspberry Pi 4 - VERSION CORRIGEE v2.8")
    print("  Compatible application web Firebase")
    print("="*60)

    print("\n[INIT] Verifications preliminaires...")
    utc_now   = get_utc_now()
    local_now = get_local_now()
    print(f"  Heure UTC:    {utc_now.strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"  Heure locale (Tunis): {local_now.strftime('%Y-%m-%d %H:%M:%S')}")

    if TUNIS_TZ is not None:
        print(f"  [OK] Timezone Africa/Tunis chargee correctement")
    else:
        print("  [AVERTISSEMENT] Timezone non chargee, utilisation de l'heure systeme")

    check_session_date()
    init_gpio()

    if not load_medications():
        print("[AVERTISSEMENT] Demarrage avec liste vide de medicaments")
    get_current_mode()

    print("\n[INIT] Configuration des taches planifiees...")
    schedule.every(1).minutes.do(check_schedule)
    schedule.every(2).minutes.do(periodic_reload)
    schedule.every(30).seconds.do(periodic_health_check)
    schedule.every().day.at("00:01").do(clear_old_session_data)
    # FIX-P: Verification session toutes les heures
    schedule.every().hour.do(check_session_date)

    print("\n[INIT] Demarrage des threads...")
    threads = []

    mode_thread = threading.Thread(target=mode_watcher, daemon=True, name="ModeWatcher")
    mode_thread.start()
    threads.append(mode_thread)
    print("   [OK] Mode watcher demarre")

    rfid_thread = threading.Thread(target=rfid_listener, daemon=True, name="RFIDListener")
    rfid_thread.start()
    threads.append(rfid_thread)
    print("   [OK] RFID listener demarre")

    print("\n" + "="*60)
    print("  SYSTEME PRET")
    print(f"  Mode actif: {current_mode}")
    print(f"  LEDs: Rouge=GPIO{LED_ROUGE}, Verte=GPIO{LED_VERTE}")
    print(f"  Buzzer: GPIO{BUZZER}")
    print(f"  RFID: SPI (GPIO 10, 9, 11, 8)")
    print("  En attente des heures de medicaments...")
    print("  Appuyez sur Ctrl+C pour arreter")
    print("="*60)

    try:
        while system_running:
            schedule.run_pending()
            current_minute = get_local_now().minute
            check_schedule_realtime()
            check_session_date()
            time.sleep(1)
    except KeyboardInterrupt:
        print("\n\n[STOP] Arret demande par l'utilisateur...")
    except Exception as e:
        print(f"\n[CRITIQUE] Erreur non geree: {e}")
        import traceback
        traceback.print_exc()
    finally:
        system_running = False
        stop_alarm()
        cleanup_gpio()
        for t in threads:
            t.join(timeout=2)
        print("[STOP] Systeme arrete proprement")

if __name__ == "__main__":
    main()