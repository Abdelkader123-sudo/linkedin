import json
import logging

from django.http import JsonResponse, HttpResponseForbidden
from django.views.decorators.csrf import csrf_exempt
from django.conf import settings
from django.shortcuts import render
from django.db.models import Max, Min
from django.db.models.functions import TruncDate
from django.utils import timezone
from django.utils.dateparse import parse_date

from espace_travaille.decorators import connexion_requise
from TTN.models import Mesure, Alerte

logger = logging.getLogger(__name__)


def _format_recu_le(dt):
    """Formate un datetime en heure locale, format unique utilisé partout
    (SSR et API JSON) pour éviter toute divergence d'affichage."""
    return timezone.localtime(dt).strftime('%d/%m/%Y %H:%M')


def _serialiser_derniere_mesure(derniere):
    if not derniere:
        return None
    return {
        'trouve': True,
        'device_id': derniere.device_id,
        'temperature': derniere.temperature,
        'humidite': derniere.humidite,
        'pression': derniere.pression,
        'gaz': derniere.gaz,
        'recu_le': _format_recu_le(derniere.recu_le),
        'recu_le_iso': timezone.localtime(derniere.recu_le).isoformat(),
    }


@csrf_exempt
def ttn_webhook(request):
    if request.method != "POST":
        return JsonResponse({"error": "Méthode non autorisée"}, status=405)

    secret_attendu = settings.TTN_WEBHOOK_SECRET
    secret_recu = request.headers.get("X-Webhook-Secret")

    # Si le secret n'est pas configuré côté serveur, on refuse systématiquement
    # (sinon `None != None` laisserait passer toute requête sans header).
    if not secret_attendu or secret_recu != secret_attendu:
        return HttpResponseForbidden("Non autorisé")

    try:
        data = json.loads(request.body)
    except json.JSONDecodeError:
        return JsonResponse({"error": "JSON invalide"}, status=400)

    device_id = data.get("end_device_ids", {}).get("device_id", "capteur_principal")
    uplink = data.get("uplink_message", {})
    payload = uplink.get("decoded_payload", {}) or {}
    recu_le = uplink.get("received_at")

    if not recu_le:
        return JsonResponse({"error": "Champ 'received_at' manquant"}, status=400)

    # ⚠️ adapte ces clés aux noms EXACTS renvoyés par ton payload formatter TTN
    champs_attendus = ("temperature", "humidity", "pressure", "gas")
    champs_manquants = [c for c in champs_attendus if c not in payload]
    if champs_manquants:
        logger.warning(
            "Payload TTN incomplet pour device %s : champs manquants %s (payload brut: %s)",
            device_id, champs_manquants, payload,
        )

    Mesure.objects.create(
        device_id=device_id,
        temperature=payload.get("temperature"),
        humidite=payload.get("humidity"),
        pression=payload.get("pressure"),
        gaz=payload.get("gas"),
        recu_le=recu_le,
    )

    return JsonResponse({"status": "ok"})


def _derniere_mesure_prioritaire():
    """Retourne la mesure la plus récente.

    En production, la page temps réel doit afficher de préférence la
    mesure réelle du capteur plutôt qu'une mesure de test, même si celle-ci
    est plus récente. Les mesures de test ne sont utilisées que si aucune
    mesure réelle n'est disponible.
    """
    mesure_reelle = (
        Mesure.objects.exclude(device_id__endswith='-test')
        .order_by('-recu_le')
        .first()
    )
    if mesure_reelle:
        return mesure_reelle

    return (
        Mesure.objects.filter(device_id__endswith='-test')
        .order_by('-recu_le')
        .first()
    )


@connexion_requise
def temps_reel(request):
    derniere_mesure = _derniere_mesure_prioritaire()
    recu_le_tunis = _format_recu_le(derniere_mesure.recu_le) if derniere_mesure else None

    return render(request, 'LORA/temps_reel.html', {
        'derniere_mesure': derniere_mesure,
        'recu_le_tunis': recu_le_tunis,
    })


@connexion_requise
def api_derniere_mesure(request):
    derniere = _derniere_mesure_prioritaire()
    data = _serialiser_derniere_mesure(derniere)
    if not data:
        return JsonResponse({'trouve': False})
    return JsonResponse(data)


@connexion_requise
def historique(request):
    return render(request, 'LORA/historique.html')


def _parser_date_filtre(valeur, nom_param):
    """Parse une date de filtre en toute sécurité. Retourne None si absente,
    lève ValueError si présente mais invalide (pour renvoyer un 400 propre
    plutôt qu'un 500 non catché)."""
    if not valeur:
        return None
    parsed = parse_date(valeur)
    if parsed is None:
        raise ValueError(f"Paramètre '{nom_param}' invalide : {valeur!r} (format attendu AAAA-MM-JJ)")
    return parsed


@connexion_requise
def api_historique(request):
    try:
        start_date = _parser_date_filtre(request.GET.get('start_date'), 'start_date')
        end_date = _parser_date_filtre(request.GET.get('end_date'), 'end_date')
    except ValueError as exc:
        return JsonResponse({'error': str(exc)}, status=400)

    mesures = Mesure.objects.all()
    if start_date:
        mesures = mesures.filter(recu_le__date__gte=start_date)
    if end_date:
        mesures = mesures.filter(recu_le__date__lte=end_date)

    donnees = (
        mesures
        .annotate(jour=TruncDate('recu_le'))
        .values('jour')
        .annotate(
            temp_max=Max('temperature'), temp_min=Min('temperature'),
            hum_max=Max('humidite'), hum_min=Min('humidite'),
            pression_max=Max('pression'), pression_min=Min('pression'),
            gaz_max=Max('gaz'), gaz_min=Min('gaz'),
        )
        .order_by('jour')
    )
    resultat = [{
        'jour': item['jour'].strftime('%d/%m'),
        'temp_max': item['temp_max'], 'temp_min': item['temp_min'],
        'hum_max': item['hum_max'], 'hum_min': item['hum_min'],
        'pression_max': item['pression_max'], 'pression_min': item['pression_min'],
        'gaz_max': item['gaz_max'], 'gaz_min': item['gaz_min'],
    } for item in donnees]
    return JsonResponse({'donnees': resultat})


@connexion_requise
def alertes(request):
    try:
        start_date = _parser_date_filtre(request.GET.get('start_date'), 'start_date')
        end_date = _parser_date_filtre(request.GET.get('end_date'), 'end_date')
    except ValueError as exc:
        return JsonResponse({'error': str(exc)}, status=400)

    liste_alertes = Alerte.objects.all()
    if start_date:
        liste_alertes = liste_alertes.filter(declenchee_le__date__gte=start_date)
    if end_date:
        liste_alertes = liste_alertes.filter(declenchee_le__date__lte=end_date)

    return render(request, 'LORA/alertes.html', {
        'alertes': liste_alertes,
        'start_date': start_date,
        'end_date': end_date,
    })