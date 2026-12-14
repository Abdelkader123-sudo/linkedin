"""Ajoute des mesures au client choisi et vérifie leur historique avec Isolation Forest.

Les dernières 24 heures simulent une activité très basse pour collier09 et très élevée
pour collier08. Les données existantes et les autres animaux ne sont jamais modifiés.

Usage depuis la racine du backend :
    python -m IA.seed_historique --client-id <ObjectId> [--jours 7]
"""

import argparse
import os
import random
from datetime import datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from bson import ObjectId
from pymongo import MongoClient

PAS_S = 300
TZ = ZoneInfo("Africa/Tunis")
PROFILS = {"repos": (0.02, 0), "marche": (0.12, 1.0)}
ANOMALIES = {"collier09": "calme", "collier08": "forte"}
DECALAGE_TEST_S = 150


def rythme(heure: int) -> float:
    if heure >= 22 or heure < 5:
        return 0.15
    if 6 <= heure < 10 or 16 <= heure < 19:
        return 1.0
    return 0.6


def debut_periode(jours: int, fin: datetime) -> datetime:
    premier_jour = fin.astimezone(TZ).date() - timedelta(days=jours - 1)
    return datetime.combine(premier_jour, time.min, TZ).astimezone(timezone.utc)


def creer_mesures(jours: int, animal_id: str, fin: datetime) -> list[dict]:
    debut = debut_periode(jours, fin) + timedelta(seconds=DECALAGE_TEST_S)
    rng = random.Random(42 + int(animal_id[-2:]))
    echelle = rng.uniform(0.7, 1.4)
    docs = []
    t = debut

    while t < fin:
        dans_anomalie = t >= fin - timedelta(hours=24)
        facteur = rythme(t.astimezone(TZ).hour)
        marche = rng.random() < min(0.95, max(0.01, 0.4 * facteur))
        acc, cad = PROFILS["marche" if marche else "repos"]

        if dans_anomalie and ANOMALIES[animal_id] == "calme":
            reduction = 0.01
            mi = float(max(0, round(acc * 100 * echelle * reduction * rng.uniform(0.8, 1.2))))
            steps = float(max(0, round(cad * echelle * PAS_S * reduction * rng.uniform(0.8, 1.2))))
        elif dans_anomalie and ANOMALIES[animal_id] == "forte":
            acc, cad = PROFILS["marche"]
            mi = float(round(acc * 100 * echelle * 8 * rng.uniform(0.9, 1.1)))
            steps = float(round(cad * echelle * PAS_S * 8 * rng.uniform(0.9, 1.1)))
        else:
            mi = float(max(0, round(acc * 100 * echelle * rng.uniform(0.8, 1.2))))
            steps = float(max(0, round(cad * echelle * PAS_S * rng.uniform(0.8, 1.2))))

        docs.append({
            "animal_id": animal_id,
            "timestamp": t,
            "mi": mi,
            "steps": steps,
            "duree_s": float(PAS_S),
            "source": "seed",
        })
        t += timedelta(seconds=PAS_S)

    return docs


def filtrer_mesures_existantes(
    docs: list[dict], cles_existantes: set[tuple[str, datetime]]
) -> list[dict]:
    return [
        doc for doc in docs
        if (doc["animal_id"], doc["timestamp"]) not in cles_existantes
    ]


def associer_client(
    docs: list[dict], client_id: ObjectId, numero_client: str
) -> list[dict]:
    return [
        {**doc, "client_id": client_id, "numero_client": numero_client}
        for doc in docs
    ]


def fin_periode(maintenant: datetime) -> datetime:
    minute = maintenant.minute - maintenant.minute % (PAS_S // 60)
    return maintenant.replace(minute=minute, second=0, microsecond=0)


def main() -> None:
    parser = argparse.ArgumentParser(
        description=(
            "Ajouter les 7 derniers jours calendaires : collier09 plus calme et "
            "collier08 plus active sur les dernières 24 h, pour un client donné. "
            "Aucune mesure n'est supprimée."
        )
    )
    parser.add_argument(
        "--client-id",
        required=True,
        help="Identifiant MongoDB (ObjectId) du client dont l'historique sera testé",
    )
    parser.add_argument(
        "--jours",
        type=int,
        default=7,
        help="Nombre de jours calendaires à générer, aujourd'hui inclus (4 à 30)",
    )
    args = parser.parse_args()
    jours = max(4, min(args.jours, 30))

    mongo_uri = os.environ.get("MONGO_URI")
    if not mongo_uri:
        parser.error("MONGO_URI est requis (définissez la variable d'environnement avant le lancement).")

    try:
        client_id = ObjectId(args.client_id)
    except (TypeError, ValueError):
        parser.error("--client-id doit être un ObjectId MongoDB valide.")

    from IA.ia_routes import calculer_historique, charger_modele

    charger_modele()

    fin = fin_periode(datetime.now(timezone.utc))
    debut = debut_periode(jours, fin)
    with MongoClient(mongo_uri, tz_aware=True) as mongo:
        base = mongo["traceur_gps"]
        collection = base["mesures_activite"]
        client = base["clients"].find_one(
            {"_id": client_id}, {"_id": 1, "numero_client": 1}
        )
        if client is None or not client.get("numero_client"):
            parser.error("Aucun client valide ne correspond à --client-id.")

        docs = associer_client(
            [
                doc
                for animal_id in ANOMALIES
                for doc in creer_mesures(jours, animal_id, fin)
            ],
            client_id,
            client["numero_client"],
        )
        filtre = {
            "client_id": client_id,
            "animal_id": {"$in": list(ANOMALIES)},
            "timestamp": {"$gte": debut, "$lt": fin},
        }
        cles_existantes = {
            (doc["animal_id"], doc["timestamp"])
            for doc in collection.find(
                filtre,
                {"_id": 0, "animal_id": 1, "timestamp": 1},
            )
        }
        nouvelles = filtrer_mesures_existantes(docs, cles_existantes)

        for i in range(0, len(nouvelles), 5000):
            collection.insert_many(nouvelles[i:i + 5000])

        print(
            f"{len(nouvelles)} mesures ajoutées sur {len(docs)} prévues pour collier09 et collier08 "
            f"({jours} jours calendaires, du {debut.astimezone(TZ):%d/%m} au "
            f"{(fin - timedelta(seconds=PAS_S - DECALAGE_TEST_S)).astimezone(TZ):%d/%m %H:%M} "
            f"heure locale) ; {len(cles_existantes)} mesures existantes conservées. "
            "Anomalies des dernières 24 h : collier09 plus calme, collier08 plus active."
        )

        print("Vérification Isolation Forest sur les historiques enregistrés :")
        for animal_id, anomalie in ANOMALIES.items():
            historique = calculer_historique(
                collection,
                animal_id,
                heures=jours * 24,
                reference_heures=jours * 24,
                client_id=client_id,
            )
            statut = historique["statut"] if historique else "sans historique"
            heures_alerte = (
                historique.get("heures_alerte_24h")
                if historique
                else None
            )
            resultat = (
                "détectée"
                if statut == "a_surveiller"
                else "non détectée ou historique insuffisant"
            )
            print(
                f"  {animal_id} ({anomalie}) : {resultat} — "
                f"{statut}, {heures_alerte} h en alerte sur 24 h "
                "(attendu : à surveiller)."
            )


if __name__ == "__main__":
    main()
