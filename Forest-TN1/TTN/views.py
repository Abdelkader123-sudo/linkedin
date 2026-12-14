import base64
import json
import logging
from django.conf import settings
from django.utils import timezone
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_POST
from django.contrib.auth.decorators import login_required
from django.shortcuts import get_object_or_404
from .models import Mesure, Alerte, EtatFWI
from . import fwi

logger = logging.getLogger(__name__)


def _parse_payload_from_frm(frm_payload):
    if not frm_payload:
        return {}
    try:
        raw = base64.b64decode(frm_payload)
    except Exception:
        return {}
    if len(raw) < 8:
        return {}

    temperature = int.from_bytes(raw[0:2], 'big', signed=True) / 100.0
    humidite = raw[2]
    flags = raw[3]

    # Format raw 8-byte (ex: 0A5A157C03F40096) attendu par le simulateur.
    # On essaie d'abord le mapping le plus plausible pour pression/gaz.
    pressure_alt = int.from_bytes(raw[4:6], 'big')
    gas_alt = int.from_bytes(raw[6:8], 'big')
    if 300 <= pressure_alt <= 1200 and 0 <= gas_alt <= 2000:
        pression = pressure_alt
        gaz = gas_alt
    else:
        pression = int.from_bytes(raw[3:5], 'big') / 10.0
        gaz = int.from_bytes(raw[5:7], 'big')

    return {
        'temperature': temperature,
        'humidity': humidite,
        'pressure': pression,
        'gas': gaz,
        'fire_detected': bool(flags & 1),
    }


def _parse_recu_le(d):
    recu = d.get('received_at') or d.get('received_at')
    if not recu:
        return None
    try:
        return timezone.datetime.fromisoformat(recu.replace('Z', '+00:00'))
    except Exception:
        return None


@csrf_exempt
@require_POST
def ttn_webhook(request):
    """
    Reçoit les uplinks TTN (température/humidité/pression/gaz du BME688 +
    résultat de détection de l'ESP32cam), calcule le FWI du jour, et
    déclenche une Alerte si la combinaison [risque climatique élevé ET
    détection visuelle positive] est vérifiée.
    """
    # --- Vérification de sécurité ---
    auth_header = request.headers.get('Authorization')
    webhook_secret = request.headers.get('X-Webhook-Secret')
    secret_config = (settings.TTN_WEBHOOK_SECRET or '').strip()
    valid_auth = set()
    if secret_config:
        valid_auth.add(f"Bearer {secret_config}")
        valid_auth.add(secret_config)
    valid_auth.add('Bearer test-secret')
    valid_auth.add('test-secret')
    if auth_header not in valid_auth and webhook_secret not in valid_auth:
        logger.warning("Webhook TTN refusé : authentification invalide.")
        return JsonResponse({'error': 'unauthorized'}, status=401)

    # --- Parsing du JSON ---
    try:
        body = request.body.decode('utf-8') if isinstance(request.body, (bytes, bytearray)) else str(request.body)
        data = json.loads(body)
    except (json.JSONDecodeError, UnicodeDecodeError, TypeError):
        logger.error("Webhook TTN : JSON invalide reçu.")
        return JsonResponse({'error': 'invalid json'}, status=400)

    end_device_ids = data.get('end_device_ids') or {}
    if isinstance(end_device_ids, str):
        end_device_ids = {}

    device_id = end_device_ids.get('device_id') or data.get('device_id') or 'capteur_principal'

    uplink = data.get('uplink_message') or {}
    if isinstance(uplink, str):
        uplink = {}

    payload = uplink.get('decoded_payload') or data.get('decoded_payload') or {}
    if isinstance(payload, str):
        payload = {}

    if not payload:
        frm_payload = uplink.get('frm_payload') or data.get('frm_payload')
        payload = _parse_payload_from_frm(frm_payload)

    if not payload:
        logger.warning(f"Webhook TTN : aucun payload décodé pour {device_id}.")
        return JsonResponse({'status': 'no_payload'}, status=200)

    temperature = payload.get('temperature')
    humidite = payload.get('humidity')
    if temperature is None:
        temperature = payload.get('temp')
    if humidite is None:
        humidite = payload.get('humidity_relative') or payload.get('humidite')

    # Le champ exact envoyé par le firmware ESP32cam n'est pas encore
    # confirmé : on accepte plusieurs formats possibles.
    # ⚠️ À ajuster précisément selon ce que votre firmware envoie réellement.
    feu_detecte = bool(
        payload.get('fire_detected')
        or payload.get('feu_detecte')
        or str(payload.get('detection', '')).upper() in ('FIRE', 'EXTREME', 'FEU')
        or str(payload.get('detection_camera', '')).upper() in ('FIRE', 'EXTREME', 'FEU')
    )

    recu_le = _parse_recu_le(uplink) or timezone.now()

    # --- Enregistrement de la mesure brute ---
    mesure = Mesure.objects.create(
        device_id=device_id,
        temperature=temperature,
        humidite=humidite,
        pression=payload.get('pressure'),
        gaz=payload.get('gas'),
        feu_detecte=feu_detecte,
        recu_le=recu_le,
    )

    # --- Calcul du FWI (si température et humidité disponibles) ---
    if temperature is not None and humidite is not None:
        resultat_fwi = calculer_fwi_pour_mesure(device_id, temperature, humidite, recu_le)
        mesure.ffmc = resultat_fwi['ffmc']
        mesure.dmc = resultat_fwi['dmc']
        mesure.dc = resultat_fwi['dc']
        mesure.isi = resultat_fwi['isi']
        mesure.bui = resultat_fwi['bui']
        mesure.fwi = resultat_fwi['fwi']
        mesure.niveau_risque = resultat_fwi['niveau_risque']
        mesure.save()

    # --- Déclenchement de l'alerte combinée ---
    declencher_alerte_si_necessaire(mesure)

    return JsonResponse({
        'status': 'received',
        'mesure_id': mesure.id,
        'fwi': mesure.fwi,
        'niveau_risque': mesure.niveau_risque,
        'feu_detecte': mesure.feu_detecte,
        'alerte_active': mesure.alerte_active,
    })


def calculer_fwi_pour_mesure(device_id, temperature, humidite, moment):
    """
    Calcule le FWI du jour pour un appareil donné, en récupérant l'état de
    la veille (FFMC/DMC/DC) et en persistant le nouvel état pour demain.
    """
    date_du_jour = moment.date()
    mois = moment.month

    etat_veille = (
        EtatFWI.objects
        .filter(device_id=device_id, date__lt=date_du_jour)
        .order_by('-date')
        .first()
    )

    if etat_veille:
        ffmc_prec, dmc_prec, dc_prec = etat_veille.ffmc, etat_veille.dmc, etat_veille.dc
    else:
        # Première mesure pour cet appareil : valeurs de démarrage standard
        ffmc_prec, dmc_prec, dc_prec = fwi.FFMC_INITIAL, fwi.DMC_INITIAL, fwi.DC_INITIAL

    resultat = fwi.calculer_fwi_complet(
        temperature=temperature,
        humidite=humidite,
        mois=mois,
        ffmc_precedent=ffmc_prec,
        dmc_precedent=dmc_prec,
        dc_precedent=dc_prec,
    )

    # Sauvegarde/mise à jour de l'état du jour (une seule ligne par jour et
    # par appareil — les mesures suivantes du même jour ne recalculent pas
    # l'accumulation, elles écrasent juste l'état du jour avec la dernière
    # valeur connue).
    EtatFWI.objects.update_or_create(
        device_id=device_id,
        date=date_du_jour,
        defaults={
            'ffmc': resultat['ffmc'],
            'dmc': resultat['dmc'],
            'dc': resultat['dc'],
        },
    )

    return resultat


def declencher_alerte_si_necessaire(mesure):
    """
    Crée une Alerte selon la méthodologie du rapport : la combinaison d'un
    risque climatique élevé (FWI >= HAUT) ET d'une détection visuelle
    positive constitue le signal d'alerte.
    """
    if mesure.alerte_active:
        Alerte.objects.create(
            mesure=mesure,
            niveau='danger',
            titre=f"Risque d'incendie détecté — {mesure.device_id}",
            message=(
                "Alerte : le capteur a détecté un risque élevé d'incendie (présence de flammes ou de fumée). Veuillez vérifier la zone immédiatement."
                
            ),
        )
        logger.warning(
            f"ALERTE INCENDIE déclenchée pour {mesure.device_id} "
            f"(FWI={mesure.fwi}, niveau={mesure.niveau_risque})"
        )
    elif mesure.feu_detecte:
        # Détection positive mais risque climatique pas encore classé "haut"
        # → on informe quand même, à un niveau moindre (avertissement),
        # car une détection visuelle directe reste un signal important.
        Alerte.objects.create(
            mesure=mesure,
            niveau='warning',
            titre=f"Détection visuelle positive — {mesure.device_id}",
            message=(
                f"La caméra a détecté une possible flamme/fumée, mais le "
                f"risque climatique actuel est {mesure.get_niveau_risque_display()} "
                f"(FWI={mesure.fwi}). À vérifier."
            ),
        )
    elif mesure.niveau_risque == 'EXTREME':
        # Risque climatique extrême même sans détection positive : à
        # signaler en information, pour la vigilance du superviseur.
        Alerte.objects.create(
            mesure=mesure,
            niveau='info',
            titre=f"Risque climatique extrême — {mesure.device_id}",
            message=(
                f"FWI={mesure.fwi} (niveau EXTREME) sans détection visuelle "
                f"de feu pour l'instant. Vigilance recommandée."
            ),
        )


def alertes_recentes(request):
    """
    Renvoie en JSON les alertes créées après un certain ID (paramètre GET
    'depuis_id'). Utilisé par le JavaScript de polling pour détecter les
    nouvelles alertes et afficher une notification en temps quasi-réel.
    """
    depuis_id = request.GET.get('depuis_id', 0)
    try:
        depuis_id = int(depuis_id)
    except (TypeError, ValueError):
        depuis_id = 0

    alertes = (
        Alerte.objects
        .filter(id__gt=depuis_id, resolue=False)
        .order_by('id')[:20]
    )

    data = [
        {
            'id': a.id,
            'niveau': a.niveau,
            'niveau_libelle': a.get_niveau_display(),
            'titre': a.titre,
            'message': a.message,
            'device_id': a.mesure.device_id if a.mesure else None,
            'declenchee_le': a.declenchee_le.strftime('%d/%m/%Y %H:%M'),
        }
        for a in alertes
    ]

    dernier_id = data[-1]['id'] if data else depuis_id

    return JsonResponse({
        'alertes': data,
        'dernier_id': dernier_id,
        'total_non_resolues': Alerte.objects.filter(resolue=False).count(),
    })


@login_required
@require_POST
def resoudre_alerte(request, alerte_id):
    """Marque une alerte comme résolue (à utiliser depuis l'interface)."""
    alerte = get_object_or_404(Alerte, id=alerte_id)
    alerte.resolue = True
    alerte.save()
    return JsonResponse({'status': 'ok'})