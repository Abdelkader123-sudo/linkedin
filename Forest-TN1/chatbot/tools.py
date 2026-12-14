# chatbot/tools.py
"""
Définition des outils utilisables par l'agent, et pont vers les vraies
données Django (app LORA : Mesure, Alerte).
"""

from datetime import timedelta
from django.utils import timezone
import math


# ---------------------------------------------------------------------
# 1. Déclaration des outils (format compatible OpenAI / Ollama)
# ---------------------------------------------------------------------

tools = [
    {
        "type": "function",
        "function": {
            "name": "get_latest_measure",
            "description": (
                "Récupère la dernière mesure enregistrée par un capteur "
                "(température, humidité, pression, gaz). "
                "Utilise cet outil si l'utilisateur demande l'état actuel/en direct d'un capteur."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "device_id": {
                        "type": "string",
                        "description": (
                            "Identifiant du capteur (ex: 'capteur_principal'). "
                            "Laisse vide pour prendre la dernière mesure toutes zones confondues."
                        )
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_measure_stats",
            "description": (
                "Calcule des statistiques (moyenne, min, max) de température, humidité, "
                "pression et gaz sur une période donnée. "
                "Utilise cet outil pour des questions du type 'quelle a été la température moyenne "
                "ces dernières 24h ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "device_id": {
                        "type": "string",
                        "description": "Identifiant du capteur. Laisse vide pour inclure tous les capteurs."
                    },
                    "hours": {
                        "type": "integer",
                        "description": "Nombre d'heures à analyser en arrière (ex: 24 pour les dernières 24h). Par défaut 24."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "list_active_alerts",
            "description": (
                "Liste les alertes actives (non résolues), avec possibilité de filtrer par niveau "
                "(info, warning, danger). Utilise cet outil si l'utilisateur demande s'il y a des "
                "problèmes, alertes, ou dangers en cours."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "niveau": {
                        "type": "string",
                        "enum": ["info", "warning", "danger"],
                        "description": "Filtre optionnel sur le niveau de l'alerte."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_measure_history",
            "description": (
                "Récupère les N dernières mesures d'un capteur, en liste chronologique. "
                "Utile pour observer une tendance ou un historique récent."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "device_id": {
                        "type": "string",
                        "description": "Identifiant du capteur. Laisse vide pour tous les capteurs."
                    },
                    "limit": {
                        "type": "integer",
                        "description": "Nombre de mesures à récupérer (par défaut 10, max 50)."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_zone_summary",
            "description": (
                "Donne un résumé complet et rapide d'une zone : dernière mesure du capteur "
                "ET alertes actives en cours. Utilise cet outil pour des questions générales "
                "comme 'comment va la forêt ?' ou 'tout va bien dans la zone ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "device_id": {
                        "type": "string",
                        "description": "Identifiant du capteur. Laisse vide pour un résumé global."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_user_profile",
            "description": (
                "Récupère le profil de l'utilisateur actuellement connecté (nom, métier, "
                "âge, etc.). Utilise cet outil si l'utilisateur demande des infos sur "
                "'mon profil', 'mon compte', 'qui suis-je', etc. Cet outil ne prend AUCUN "
                "paramètre et ne peut jamais renvoyer le profil de quelqu'un d'autre."
            ),
            "parameters": {
                "type": "object",
                "properties": {},
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "search_rapports",
            "description": (
                "Recherche des rapports de terrain par métier, lieu de travail, ou mot-clé "
                "dans le contenu. Utilise cet outil pour des questions comme 'quels rapports "
                "ont été envoyés par des gardes forestiers ?' ou 'y a-t-il des rapports sur "
                "les incendies ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "metier": {
                        "type": "string",
                        "description": "Filtre optionnel par métier (ex: 'garde_forestier')."
                    },
                    "lieu_travaille": {
                        "type": "string",
                        "description": "Filtre optionnel par lieu de travail."
                    },
                    "keyword": {
                        "type": "string",
                        "description": "Mot-clé optionnel à chercher dans le contenu du rapport."
                    },
                    "limit": {
                        "type": "integer",
                        "description": "Nombre maximum de résultats (par défaut 5, max 20)."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_rapport_stats",
            "description": (
                "Donne le nombre de rapports envoyés sur une période donnée. "
                "Utilise cet outil pour des questions comme 'combien de rapports ont été "
                "envoyés cette semaine ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "days": {
                        "type": "integer",
                        "description": "Nombre de jours à analyser en arrière (par défaut 7)."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "count_users",
            "description": (
                "Donne le nombre total d'utilisateurs enregistrés dans l'application. "
                "Utilise cet outil pour des questions comme 'combien d'utilisateurs y a-t-il ?' "
                "ou 'combien de personnes utilisent l'application ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {},
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_user_data",
            "description": (
                "Recherche les données d'un ou plusieurs utilisateurs (nom, prénom, âge, métier, "
                "email, date de naissance, statut actif) — le mot de passe n'est JAMAIS inclus. "
                "Utilise cet outil pour des questions comme 'donne-moi les infos de Karim Ben Ali' "
                "ou 'liste les utilisateurs qui sont gardes forestiers'. "
                "Laisse 'query' vide pour lister plusieurs utilisateurs sans filtre."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "query": {
                        "type": "string",
                        "description": (
                            "Terme de recherche : nom, prénom, CIN, email, ou métier. "
                            "Laisse vide pour une liste générale."
                        )
                    },
                    "limit": {
                        "type": "integer",
                        "description": "Nombre maximum de résultats (par défaut 10, max 30)."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "find_users_with_key",
            "description": (
                "Liste les utilisateurs qui possèdent une clé enregistrée dans l'application — "
                "ce champ 'clé' sert à distinguer les comptes administrateurs des comptes "
                "normaux. Utilise cet outil pour des questions comme 'quels utilisateurs ont "
                "une clé ?', 'liste les administrateurs', 'qui sont les admins de "
                "l'application ?', ou toute question sur les comptes administrateurs."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "limit": {
                        "type": "integer",
                        "description": "Nombre maximum de résultats (par défaut 10, max 50)."
                    }
                },
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "list_capteurs_carte",
            "description": (
                "Donne le nombre total de capteurs positionnés sur la carte, ainsi que leur "
                "emplacement (latitude, longitude, device_id). Utilise cet outil pour des "
                "questions comme 'combien de capteurs sont enregistrés sur la carte ?' ou "
                "'où se trouvent les capteurs ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {},
                "required": []
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "find_capteur_by_location",
            "description": (
                "Trouve le(s) capteur(s) le(s) plus proche(s) de coordonnées géographiques "
                "données (latitude, longitude). Utilise cet outil pour des questions comme "
                "'quel capteur se trouve près de 36.8, 10.1 ?' ou 'y a-t-il un capteur proche "
                "de cet endroit ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "latitude": {
                        "type": "number",
                        "description": "Latitude du point de référence."
                    },
                    "longitude": {
                        "type": "number",
                        "description": "Longitude du point de référence."
                    },
                    "radius_km": {
                        "type": "number",
                        "description": (
                            "Rayon de recherche en kilomètres. Si fourni, seuls les capteurs "
                            "dans ce rayon sont renvoyés. Sinon, le capteur le plus proche est "
                            "renvoyé quelle que soit la distance."
                        )
                    }
                },
                "required": ["latitude", "longitude"]
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_gouvernorat_of_capteur",
            "description": (
                "Détermine dans quel gouvernorat de Tunisie se trouve un capteur donné, "
                "d'après sa position sur la carte. Utilise cet outil pour des questions "
                "comme 'dans quel gouvernorat se trouve le capteur principal ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "device_id": {
                        "type": "string",
                        "description": "Identifiant du capteur dont on veut connaître le gouvernorat."
                    }
                },
                "required": ["device_id"]
            }
        }
    },
    {
        "type": "function",
        "function": {
            "name": "get_capteurs_by_gouvernorat",
            "description": (
                "Liste les capteurs situés dans un gouvernorat de Tunisie donné (ex: 'Sfax', "
                "'Bizerte', 'Tunis'). Utilise cet outil pour des questions comme 'quels "
                "capteurs se trouvent à Sfax ?' ou 'y a-t-il des capteurs dans le gouvernorat "
                "de Nabeul ?'."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "gouvernorat": {
                        "type": "string",
                        "description": "Nom du gouvernorat (ex: 'Sfax', 'Tunis', 'Bizerte')."
                    }
                },
                "required": ["gouvernorat"]
            }
        }
    },
]


# ---------------------------------------------------------------------
# Utilitaire : distance géographique entre deux points (formule de Haversine)
# ---------------------------------------------------------------------

def _haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Distance en kilomètres entre deux points GPS."""
    R = 6371.0  # rayon moyen de la Terre en km
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lon2 - lon1)

    a = math.sin(d_phi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2) ** 2
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return R * c


# ---------------------------------------------------------------------
# Gouvernorats de Tunisie (coordonnées approximatives du centre)
# ---------------------------------------------------------------------

TUNISIA_GOVERNORATES = [
    {"nom": "Tunis", "lat": 36.8065, "lng": 10.1815},
    {"nom": "Ariana", "lat": 36.8663, "lng": 10.1647},
    {"nom": "Ben Arous", "lat": 36.7533, "lng": 10.2189},
    {"nom": "Manouba", "lat": 36.8081, "lng": 10.0972},
    {"nom": "Nabeul", "lat": 36.4561, "lng": 10.7376},
    {"nom": "Zaghouan", "lat": 36.4029, "lng": 10.1429},
    {"nom": "Bizerte", "lat": 37.2744, "lng": 9.8739},
    {"nom": "Béja", "lat": 36.7256, "lng": 9.1817},
    {"nom": "Jendouba", "lat": 36.5011, "lng": 8.7757},
    {"nom": "Le Kef", "lat": 36.1826, "lng": 8.7148},
    {"nom": "Siliana", "lat": 36.0844, "lng": 9.3708},
    {"nom": "Sousse", "lat": 35.8256, "lng": 10.6084},
    {"nom": "Monastir", "lat": 35.7643, "lng": 10.8113},
    {"nom": "Mahdia", "lat": 35.5047, "lng": 11.0622},
    {"nom": "Sfax", "lat": 34.7406, "lng": 10.7603},
    {"nom": "Kairouan", "lat": 35.6781, "lng": 10.0963},
    {"nom": "Kasserine", "lat": 35.1676, "lng": 8.8365},
    {"nom": "Sidi Bouzid", "lat": 35.0382, "lng": 9.4849},
    {"nom": "Gabès", "lat": 33.8815, "lng": 10.0982},
    {"nom": "Médenine", "lat": 33.3549, "lng": 10.5055},
    {"nom": "Tataouine", "lat": 32.9297, "lng": 10.4518},
    {"nom": "Gafsa", "lat": 34.4250, "lng": 8.7842},
    {"nom": "Tozeur", "lat": 33.9197, "lng": 8.1335},
    {"nom": "Kébili", "lat": 33.7044, "lng": 8.9690},
]


def _gouvernorat_le_plus_proche(lat: float, lng: float) -> str:
    """Renvoie le nom du gouvernorat dont le centre est le plus proche du point donné."""
    meilleur = min(
        TUNISIA_GOVERNORATES,
        key=lambda g: _haversine_km(lat, lng, g["lat"], g["lng"])
    )
    return meilleur["nom"]


# ---------------------------------------------------------------------
# 2. Exécution réelle des outils (accès à la base Django)
# ---------------------------------------------------------------------

def execute_tool(name: str, arguments: dict, context: dict | None = None) -> str:
    """
    Reçoit le nom de l'outil et ses arguments (déjà parsés en dict),
    exécute la vraie requête Django, et renvoie un résultat texte
    que le modèle pourra lire et reformuler.
    """
    from TTN.models import Mesure, Alerte
    from espace_travaille.models import Rapport
    from utilisateur.models import User
    from carte.models import CapteurPosition

    context = context or {}

    try:
        if name == "get_latest_measure":
            device_id = arguments.get("device_id")
            qs = Mesure.objects.all()
            if device_id:
                qs = qs.filter(device_id=device_id)
            mesure = qs.first()

            if not mesure:
                return "Aucune mesure trouvée pour ce capteur."

            return (
                f"Dernière mesure du capteur « {mesure.device_id} » "
                f"le {mesure.recu_le:%d/%m/%Y à %H:%M} : "
                f"température={mesure.temperature}°C, "
                f"humidité={mesure.humidite}%, "
                f"pression={mesure.pression} hPa, "
                f"gaz={mesure.gaz}."
            )

        elif name == "get_measure_stats":
            device_id = arguments.get("device_id")
            hours = int(arguments.get("hours") or 24)
            since = timezone.now() - timedelta(hours=hours)

            qs = Mesure.objects.filter(recu_le__gte=since)
            if device_id:
                qs = qs.filter(device_id=device_id)

            count = qs.count()
            if count == 0:
                return f"Aucune mesure disponible sur les {hours} dernières heures."

            from django.db.models import Avg, Min, Max
            stats = qs.aggregate(
                temp_avg=Avg("temperature"), temp_min=Min("temperature"), temp_max=Max("temperature"),
                hum_avg=Avg("humidite"), hum_min=Min("humidite"), hum_max=Max("humidite"),
                gaz_avg=Avg("gaz"), gaz_min=Min("gaz"), gaz_max=Max("gaz"),
            )

            def fmt(v):
                return f"{v:.1f}" if v is not None else "N/A"

            return (
                f"Statistiques sur les {hours} dernières heures ({count} mesures) : "
                f"température moyenne={fmt(stats['temp_avg'])}°C (min {fmt(stats['temp_min'])}, max {fmt(stats['temp_max'])}), "
                f"humidité moyenne={fmt(stats['hum_avg'])}% (min {fmt(stats['hum_min'])}, max {fmt(stats['hum_max'])}), "
                f"gaz moyen={fmt(stats['gaz_avg'])} (min {fmt(stats['gaz_min'])}, max {fmt(stats['gaz_max'])})."
            )

        elif name == "list_active_alerts":
            niveau = arguments.get("niveau")
            qs = Alerte.objects.filter(resolue=False)
            if niveau:
                qs = qs.filter(niveau=niveau)

            alertes = list(qs[:10])
            if not alertes:
                return "Aucune alerte active actuellement." + (f" (niveau {niveau})" if niveau else "")

            lignes = [
                f"- [{a.get_niveau_display()}] {a.titre} (déclenchée le {a.declenchee_le:%d/%m %H:%M})"
                for a in alertes
            ]
            return f"{len(alertes)} alerte(s) active(s) :\n" + "\n".join(lignes)

        elif name == "get_measure_history":
            device_id = arguments.get("device_id")
            limit = min(int(arguments.get("limit") or 10), 50)

            qs = Mesure.objects.all()
            if device_id:
                qs = qs.filter(device_id=device_id)
            mesures = list(qs[:limit])

            if not mesures:
                return "Aucune mesure trouvée."

            lignes = [
                f"- {m.recu_le:%d/%m %H:%M} : temp={m.temperature}°C, hum={m.humidite}%, gaz={m.gaz}"
                for m in mesures
            ]
            return f"{len(mesures)} dernière(s) mesure(s) :\n" + "\n".join(lignes)

        elif name == "get_zone_summary":
            device_id = arguments.get("device_id")

            mesure_qs = Mesure.objects.all()
            if device_id:
                mesure_qs = mesure_qs.filter(device_id=device_id)
            derniere = mesure_qs.first()

            alertes_qs = Alerte.objects.filter(resolue=False)
            if device_id:
                alertes_qs = alertes_qs.filter(mesure__device_id=device_id)
            alertes = list(alertes_qs[:5])

            parts = []
            if derniere:
                parts.append(
                    f"Dernière mesure ({derniere.recu_le:%d/%m %H:%M}) : "
                    f"température={derniere.temperature}°C, humidité={derniere.humidite}%, "
                    f"pression={derniere.pression} hPa, gaz={derniere.gaz}."
                )
            else:
                parts.append("Aucune mesure disponible.")

            if alertes:
                lignes = [f"- [{a.get_niveau_display()}] {a.titre}" for a in alertes]
                parts.append(f"{len(alertes)} alerte(s) active(s) :\n" + "\n".join(lignes))
            else:
                parts.append("Aucune alerte active.")

            return "\n\n".join(parts)

        elif name == "get_user_profile":
            user_email = context.get("user_email")
            if not user_email:
                return "Impossible de déterminer l'utilisateur connecté."

            try:
                profil = User.objects.get(email=user_email)
            except User.DoesNotExist:
                return "Aucun profil trouvé pour cet utilisateur dans le système."

            return (
                f"Profil de {profil.prenom} {profil.nom} : "
                f"métier={profil.metier}, âge={profil.age}, "
                f"date de naissance={profil.date_naissance:%d/%m/%Y}, "
                f"email={profil.email}, compte actif={'oui' if profil.is_active else 'non'}."
            )

        elif name == "search_rapports":
            metier = arguments.get("metier")
            lieu_travaille = arguments.get("lieu_travaille")
            keyword = arguments.get("keyword")
            limit = min(int(arguments.get("limit") or 5), 20)

            qs = Rapport.objects.all().order_by("-date", "-temps")
            if metier:
                qs = qs.filter(metier__icontains=metier)
            if lieu_travaille:
                qs = qs.filter(lieu_travaille__icontains=lieu_travaille)
            if keyword:
                qs = qs.filter(contenu__icontains=keyword)

            rapports = list(qs[:limit])
            if not rapports:
                return "Aucun rapport trouvé pour ces critères."

            lignes = [
                f"- {r.date:%d/%m/%Y} : {r.prenom} {r.nom} ({r.metier}, {r.lieu_travaille}) — "
                f"{r.contenu[:80]}{'...' if len(r.contenu) > 80 else ''}"
                for r in rapports
            ]
            return f"{len(rapports)} rapport(s) trouvé(s) :\n" + "\n".join(lignes)

        elif name == "get_rapport_stats":
            days = int(arguments.get("days") or 7)
            since = timezone.now().date() - timedelta(days=days)

            count = Rapport.objects.filter(date__gte=since).count()
            return f"{count} rapport(s) envoyé(s) au cours des {days} derniers jours."

        elif name == "count_users":
            total = User.objects.count()
            return f"Il y a exactement {total} utilisateur(s) enregistré(s) dans l'application."

        elif name == "get_user_data":
            query = (arguments.get("query") or "").strip()
            limit = min(int(arguments.get("limit") or 10), 30)

            qs = User.objects.all()
            if query:
                from django.db.models import Q
                qs = qs.filter(
                    Q(nom__icontains=query) |
                    Q(prenom__icontains=query) |
                    Q(cin__icontains=query) |
                    Q(email__icontains=query) |
                    Q(metier__icontains=query)
                )

            utilisateurs = list(qs[:limit])
            if not utilisateurs:
                return "Aucun utilisateur trouvé pour ces critères."

            lignes = [
                f"- {u.prenom} {u.nom} | métier={u.metier} | âge={u.age} | "
                f"email={u.email} | CIN={u.cin} | actif={'oui' if u.is_active else 'non'}"
                for u in utilisateurs
            ]
            return f"{len(utilisateurs)} utilisateur(s) trouvé(s) :\n" + "\n".join(lignes)

        elif name == "find_users_with_key":
            limit = min(int(arguments.get("limit") or 10), 50)

            utilisateurs = list(User.objects.exclude(cle="")[:limit])
            if not utilisateurs:
                return "Aucun utilisateur ne possède actuellement de clé enregistrée (aucun administrateur)."

            lignes = [
                f"- {u.prenom} {u.nom} | email={u.email}"
                for u in utilisateurs
            ]
            return f"{len(utilisateurs)} utilisateur(s) administrateur(s) (avec une clé enregistrée) :\n" + "\n".join(lignes)

        elif name == "list_capteurs_carte":
            positions = list(CapteurPosition.objects.all())
            total = len(positions)

            if total == 0:
                return "Aucun capteur n'est actuellement positionné sur la carte."

            lignes = [
                f"- {p.nom or p.device_id} (device_id={p.device_id}) : "
                f"latitude={p.latitude}, longitude={p.longitude}"
                for p in positions
            ]
            return f"{total} capteur(s) positionné(s) sur la carte :\n" + "\n".join(lignes)

        elif name == "find_capteur_by_location":
            try:
                lat_ref = float(arguments["latitude"])
                lng_ref = float(arguments["longitude"])
            except (KeyError, ValueError, TypeError):
                return "Latitude et longitude sont obligatoires et doivent être des nombres."

            radius_km = arguments.get("radius_km")
            radius_km = float(radius_km) if radius_km else None

            positions = list(CapteurPosition.objects.all())
            if not positions:
                return "Aucun capteur n'est actuellement positionné sur la carte."

            resultats = []
            for p in positions:
                distance = _haversine_km(lat_ref, lng_ref, p.latitude, p.longitude)
                resultats.append((distance, p))

            resultats.sort(key=lambda x: x[0])

            if radius_km is not None:
                resultats = [(d, p) for d, p in resultats if d <= radius_km]
                if not resultats:
                    return f"Aucun capteur trouvé dans un rayon de {radius_km} km autour de ce point."

            lignes = [
                f"- {p.nom or p.device_id} (device_id={p.device_id}) : "
                f"à {distance:.2f} km, position ({p.latitude}, {p.longitude})"
                for distance, p in resultats[:10]
            ]
            return f"{len(resultats)} capteur(s) trouvé(s), du plus proche au plus loin :\n" + "\n".join(lignes)

        elif name == "get_gouvernorat_of_capteur":
            device_id = (arguments.get("device_id") or "").strip()
            if not device_id:
                return "Le device_id est obligatoire pour cet outil."

            position = CapteurPosition.objects.filter(device_id=device_id).first()
            if not position:
                return f"Aucun capteur avec le device_id « {device_id} » n'est positionné sur la carte."

            gouvernorat = _gouvernorat_le_plus_proche(position.latitude, position.longitude)
            return (
                f"Le capteur « {position.nom or position.device_id} » (device_id={device_id}) "
                f"se trouve dans le gouvernorat de {gouvernorat} (approximation par proximité)."
            )

        elif name == "get_capteurs_by_gouvernorat":
            gouvernorat_recherche = (arguments.get("gouvernorat") or "").strip().lower()
            if not gouvernorat_recherche:
                return "Le nom du gouvernorat est obligatoire pour cet outil."

            positions = list(CapteurPosition.objects.all())
            if not positions:
                return "Aucun capteur n'est actuellement positionné sur la carte."

            correspondants = [
                p for p in positions
                if _gouvernorat_le_plus_proche(p.latitude, p.longitude).lower() == gouvernorat_recherche
            ]

            if not correspondants:
                return f"Aucun capteur trouvé dans le gouvernorat de « {arguments.get('gouvernorat')} »."

            lignes = [
                f"- {p.nom or p.device_id} (device_id={p.device_id}) : "
                f"position ({p.latitude}, {p.longitude})"
                for p in correspondants
            ]
            return (
                f"{len(correspondants)} capteur(s) trouvé(s) dans le gouvernorat de "
                f"{arguments.get('gouvernorat')} (approximation par proximité) :\n" + "\n".join(lignes)
            )

        else:
            return f"Outil inconnu : {name}"

    except Exception as e:
        return f"Erreur lors de l'exécution de l'outil « {name} » : {str(e)}"