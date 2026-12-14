"""Teste le modèle LSTM actuel sur une trajectoire synthétique dans MongoDB.

Le script crée un troupeau de test isolé, exécute immédiatement le même cycle que
le backend avec trajectoire.onnx et enregistre les événements trouvés pour le client
choisi afin qu'ils apparaissent dans la page LSTM de l'application.

Utilisation (depuis le dossier du backend, avec le venv actif) :
    $env:MONGO_URI = "mongodb+srv://..."
    python tester_lstm.py --client-id <ObjectId>
    python tester_lstm.py --client-id <ObjectId> --supprimer --run-id <ID>
Options : --calmes 16  --agitees 6  --pas 200  --animaux 5
"""
import argparse
import math
import os
import random
from datetime import datetime, timedelta, timezone

from bson import ObjectId
from pymongo import MongoClient

import trajectoire_service as t

FERME_TEST = "Ferme principale"
LAT_PAR_M = 1 / 111_320.0
PARAMETRES_TEST = {
    "eps_troupeau_m": 30,
    "min_animaux_troupeau": 5,
    "distance_alerte_m": 120,
    "fraicheur_s": 600,
}


def deplacer(lat, lon, distance_m, angle):
    """Déplace un point de distance_m mètres dans la direction angle (radians)."""
    dlat = distance_m * math.cos(angle) * LAT_PAR_M
    dlon = distance_m * math.sin(angle) * LAT_PAR_M / math.cos(math.radians(lat))
    return lat + dlat, lon + dlon


def creer_positions(args, client_id, numero_client, intervalle_s):
    random.seed(args.graine)
    total = args.calmes + args.agitees
    maintenant = datetime.now(timezone.utc)
    fin_epoch = int(maintenant.timestamp()) // intervalle_s * intervalle_s
    fin = datetime.fromtimestamp(fin_epoch, timezone.utc)
    debut = fin - timedelta(seconds=intervalle_s * (total - 1))
    lat, lon = 36.8065, 10.1815
    docs = []

    for i in range(total):
        if i < args.calmes:
            lat, lon = deplacer(
                lat, lon, random.uniform(0, 10), random.uniform(0, 2 * math.pi)
            )
        else:
            lat, lon = deplacer(
                lat, lon, args.pas, random.uniform(0, 2 * math.pi)
            )

        instant = debut + timedelta(seconds=intervalle_s * i)
        for animal_index in range(args.animaux):
            angle = 2 * math.pi * animal_index / args.animaux
            lat_animal, lon_animal = deplacer(lat, lon, 3, angle)
            docs.append({
                "animal_id": f"test_lstm_{client_id}_{animal_index + 1:02d}",
                "client_id": client_id,
                "numero_client": numero_client,
                "ferme": FERME_TEST,
                "lat": lat_animal,
                "lon": lon_animal,
                "timestamp": instant,
            })

    return docs


def creer_evenements_visibles(alertes, client_id, numero_client, run_id):
    return [
        {
            **alerte,
            "animal_id": f"test_lstm_{run_id}",
            "client_id": client_id,
            "numero_client": numero_client,
            "nom_trajectoire": "Test du modèle LSTM",
            "source": "tester_lstm",
            "test_run_id": run_id,
            "cree_le": datetime.now(timezone.utc),
        }
        for alerte in alertes
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--client-id",
        required=True,
        help="ObjectId du client connecté à l'application qui doit voir le test",
    )
    ap.add_argument("--calmes", type=int, default=16, help="positions calmes au début")
    ap.add_argument("--agitees", type=int, default=6, help="positions agitées ensuite")
    ap.add_argument("--pas", type=float, default=200.0, help="distance (m) des sauts agités")
    ap.add_argument("--animaux", type=int, default=5, help="animaux du troupeau de test (minimum 5)")
    ap.add_argument("--graine", type=int, default=7, help="graine aléatoire (résultats reproductibles)")
    ap.add_argument(
        "--supprimer",
        action="store_true",
        help="supprimer un événement de test existant, sans toucher aux autres alertes",
    )
    ap.add_argument("--run-id", help="identifiant affiché après le test, requis avec --supprimer")
    args = ap.parse_args()

    try:
        client_id_application = ObjectId(args.client_id)
    except (TypeError, ValueError):
        ap.error("--client-id doit être un ObjectId MongoDB valide.")
    if args.run_id and not args.supprimer:
        ap.error("--run-id ne peut être utilisé qu'avec --supprimer.")
    if args.supprimer and not args.run_id:
        ap.error("--run-id est requis avec --supprimer.")

    if args.calmes < 0 or args.agitees < 0 or args.calmes + args.agitees < t.N + 2:
        ap.error(f"Il faut au moins {t.N + 2} positions au total.")
    if args.animaux < PARAMETRES_TEST["min_animaux_troupeau"]:
        ap.error("Le troupeau doit contenir au moins 5 animaux.")
    if args.pas <= 0:
        ap.error("--pas doit être une distance positive.")

    mongo_uri = os.environ.get("MONGO_URI")
    if not mongo_uri:
        ap.error("MONGO_URI est requis (définissez la variable d'environnement avant le lancement).")

    if args.supprimer:
        with MongoClient(mongo_uri, tz_aware=True) as mongo:
            resultat = mongo["traceur_gps"][t.COLL_ALERTES_SILENCIEUSES].delete_many({
                "client_id": client_id_application,
                "source": "tester_lstm",
                "test_run_id": args.run_id,
            })
        print(f"{resultat.deleted_count} événement(s) de test supprimé(s).")
        return

    client_test_id = ObjectId()
    run_id = str(client_test_id)
    modele = t.charger_modele()
    docs = creer_positions(
        args,
        client_test_id,
        f"test-{client_test_id}",
        modele.intervalle_s,
    )
    animal_ids = sorted({doc["animal_id"] for doc in docs})

    with MongoClient(mongo_uri, tz_aware=True) as mongo:
        base = mongo["traceur_gps"]
        try:
            client_application = base["clients"].find_one(
                {"_id": client_id_application},
                {"_id": 1, "numero_client": 1},
            )
            if client_application is None or not client_application.get("numero_client"):
                ap.error("Aucun client valide ne correspond à --client-id.")

            base["positions"].insert_many(docs)
            print(
                f"{len(docs)} positions injectées pour {args.animaux} animaux "
                f"({args.calmes} calmes puis {args.agitees} agitées)."
            )
            print(f"Modèle testé : {t.FICHIER_ONNX} | seuil : {modele.seuil:.1f} m")

            bilan = t.executer_cycle(
                base,
                predire=modele,
                client_id=client_test_id,
                parametres={
                    **PARAMETRES_TEST,
                    "min_animaux_troupeau": args.animaux,
                },
            )
            alertes = list(base[t.COLL_ALERTES_SILENCIEUSES].find(
                {
                    "client_id": client_test_id,
                    "animal_id": t.ID_TROUPEAU_PRINCIPAL,
                },
                {
                    "_id": 0,
                    "instant_local": 1,
                    "erreur_m": 1,
                    "seuil_m": 1,
                    "k": 1,
                    "reel_lat": 1,
                    "reel_lon": 1,
                    "prevu_lat": 1,
                    "prevu_lon": 1,
                },
            ))
            print(f"Résultat du cycle LSTM : {bilan}")
            if alertes:
                for alerte in alertes:
                    print(
                        f"  Alerte à {alerte['instant_local']} : "
                        f"erreur {alerte['erreur_m']:.1f} m "
                        f"(seuil {alerte['seuil_m']:.1f} m)."
                    )
                visibles = creer_evenements_visibles(
                    alertes,
                    client_id_application,
                    client_application["numero_client"],
                    run_id,
                )
                base[t.COLL_ALERTES_SILENCIEUSES].insert_many(visibles)
                print(
                    f"{len(visibles)} événement(s) ajouté(s) à la page LSTM "
                    f"pour le client {args.client_id}. Identifiant du test : {run_id}"
                )
            else:
                print("Aucune alerte détectée sur ce scénario.")
        finally:
            base["positions"].delete_many({
                "client_id": client_test_id,
                "animal_id": {"$in": animal_ids},
            })
            base[t.COLL_ETAT].delete_many({
                "_id": f"{client_test_id}:{t.ID_TROUPEAU_PRINCIPAL}",
            })
            base[t.COLL_ALERTES_SILENCIEUSES].delete_many({
                "client_id": client_test_id,
                "animal_id": t.ID_TROUPEAU_PRINCIPAL,
            })
            print("Positions et état temporaires supprimés; les événements copiés restent consultables.")


if __name__ == "__main__":
    main()
