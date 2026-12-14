import json
from django.http import JsonResponse
from django.shortcuts import render, get_object_or_404
from django.views.decorators.http import require_POST, require_GET

from espace_travaille.decorators import connexion_requise

from .models import CapteurPosition


# ---------------------------------------------------------------------
# Pages
# ---------------------------------------------------------------------

@connexion_requise
def carte_edit(request):
    """Page admin : carte interactive, ajout et suppression de points."""
    return render(request, "carte/carte_edit.html")


@connexion_requise
def carte_view(request):
    """Page publique (lecture seule) : affiche les points sans possibilité de les modifier."""
    return render(request, "carte/carte_view.html")


# ---------------------------------------------------------------------
# API — points de la carte (utilisée par les deux pages)
# ---------------------------------------------------------------------

@connexion_requise
@require_GET
def api_list_points(request):
    points = CapteurPosition.objects.all()
    data = [
        {
            "id": p.id,
            "device_id": p.device_id,
            "nom": p.nom,
            "latitude": p.latitude,
            "longitude": p.longitude,
        }
        for p in points
    ]
    return JsonResponse({"points": data})


@connexion_requise
@require_POST
def api_add_point(request):
    try:
        body = json.loads(request.body)
        device_id = (body.get("device_id") or "").strip()
        nom = (body.get("nom") or "").strip()
        latitude = float(body["latitude"])
        longitude = float(body["longitude"])
    except (KeyError, ValueError, json.JSONDecodeError):
        return JsonResponse({"error": "Données invalides."}, status=400)

    if not device_id:
        return JsonResponse({"error": "Le device_id est obligatoire."}, status=400)

    point = CapteurPosition.objects.create(
        device_id=device_id, nom=nom, latitude=latitude, longitude=longitude
    )
    return JsonResponse({
        "id": point.id,
        "device_id": point.device_id,
        "nom": point.nom,
        "latitude": point.latitude,
        "longitude": point.longitude,
    })


@connexion_requise
@require_POST
def api_delete_point(request, point_id):
    point = get_object_or_404(CapteurPosition, id=point_id)
    point.delete()
    return JsonResponse({"deleted": True})


# ---------------------------------------------------------------------
# API — dernière mesure d'un capteur (pour le popup au clic sur un point)
# ---------------------------------------------------------------------

@connexion_requise
@require_GET
def api_latest_mesure(request, device_id):
    from LORA.models import Mesure

    mesure = Mesure.objects.filter(device_id=device_id).first()
    if not mesure:
        return JsonResponse({"found": False})

    return JsonResponse({
        "found": True,
        "device_id": mesure.device_id,
        "temperature": mesure.temperature,
        "humidite": mesure.humidite,
        "pression": mesure.pression,
        "gaz": mesure.gaz,
        "recu_le": mesure.recu_le.strftime("%d/%m/%Y %H:%M"),
    })