import os
import unittest
from datetime import datetime, timezone
from unittest.mock import patch

os.environ.setdefault("MQTT_USER", "animal-health-test")
os.environ.setdefault("MQTT_PASSWORD", "animal-health-test")
os.environ.setdefault("MONGO_URI", "mongodb://127.0.0.1:27017")
os.environ.setdefault(
    "JWT_SECRET",
    "animal-health-tests-secret-with-at-least-32-bytes",
)

import main


class CollectionMemoire:
    def __init__(self):
        self.documents = {}

    def find(self, filtre, projection=None):
        resultat = []
        for document in self.documents.values():
            if all(document.get(cle) == valeur for cle, valeur in filtre.items()):
                resultat.append(
                    {
                        cle: valeur
                        for cle, valeur in document.items()
                        if cle not in {"_id", "client_id"}
                    }
                )
        return resultat

    def update_one(self, filtre, modifications, upsert=False):
        cle = (
            filtre["client_id"],
            filtre["animal_id"],
            filtre["event_id"],
        )
        document = self.documents.setdefault(cle, {})
        document.update(modifications["$set"])


class SanteAnimauxTests(unittest.TestCase):
    def setUp(self):
        self.collection = CollectionMemoire()
        self.patch_collection = patch.object(main, "sante_animaux", self.collection)
        self.patch_collection.start()
        self.addCleanup(self.patch_collection.stop)
        self.client = {"client_id": "client-a", "numero_client": "00000001"}
        self.autre_client = {
            "client_id": "client-b",
            "numero_client": "00000002",
        }

    def test_evenement_est_idempotent_et_limite_au_client(self):
        evenement = main.EvenementSante(
            type="vaccination",
            titre="Rappel annuel",
            date=datetime(2026, 11, 19, tzinfo=timezone.utc),
            prochaine_echeance=datetime(2027, 11, 19, tzinfo=timezone.utc),
            note="Vaccin administré",
        )

        main.enregistrer_evenement_sante(
            "animal-1",
            "event-1",
            evenement,
            u=self.client,
        )
        main.enregistrer_evenement_sante(
            "animal-1",
            "event-1",
            evenement,
            u=self.client,
        )

        resultat = main.lire_evenements_sante("animal-1", u=self.client)
        self.assertEqual(len(resultat), 1)
        self.assertEqual(resultat[0]["id"], "event-1")
        self.assertEqual(resultat[0]["titre"], "Rappel annuel")
        self.assertEqual(
            main.lire_evenements_sante("animal-1", u=self.autre_client),
            [],
        )

    def test_evenements_distincts_restent_ordonnes_par_date(self):
        ancien = main.EvenementSante(
            type="consultation",
            titre="Consultation",
            date=datetime(2026, 1, 1, tzinfo=timezone.utc),
        )
        recent = main.EvenementSante(
            type="traitement",
            titre="Traitement",
            date=datetime(2026, 2, 1, tzinfo=timezone.utc),
        )

        main.enregistrer_evenement_sante(
            "animal-1", "event-ancien", ancien, u=self.client
        )
        main.enregistrer_evenement_sante(
            "animal-1", "event-recent", recent, u=self.client
        )

        resultat = main.lire_evenements_sante("animal-1", u=self.client)
        self.assertEqual(
            [evenement["id"] for evenement in resultat],
            ["event-recent", "event-ancien"],
        )


if __name__ == "__main__":
    unittest.main()
