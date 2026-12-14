import unittest
from copy import deepcopy
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace

from fastapi import HTTPException

from colliers import (
    AffectationCollier,
    affecter_collier,
    animal_pour_collier,
    dissocier_collier,
    enregistrer_signal,
    lister_colliers,
)


class CollectionMemoire:
    def __init__(self, documents=()):
        self.documents = [deepcopy(document) for document in documents]

    @staticmethod
    def _correspond(document, filtre):
        for cle, valeur in filtre.items():
            courant = document.get(cle)
            if isinstance(valeur, dict):
                if "$ne" in valeur and courant == valeur["$ne"]:
                    return False
                if "$exists" in valeur and (cle in document) != valeur["$exists"]:
                    return False
            elif courant != valeur:
                return False
        return True

    def find_one(self, filtre, projection=None):
        document = next(
            (doc for doc in self.documents if self._correspond(doc, filtre)),
            None,
        )
        return deepcopy(document) if document else None

    def find(self, filtre, projection=None):
        return [
            deepcopy(doc)
            for doc in self.documents
            if self._correspond(doc, filtre)
        ]

    def update_one(self, filtre, modification, upsert=False):
        document = next(
            (doc for doc in self.documents if self._correspond(doc, filtre)),
            None,
        )
        if document is None and upsert:
            document = deepcopy(modification.get("$setOnInsert", {}))
            for cle, valeur in filtre.items():
                if not isinstance(valeur, dict):
                    document.setdefault(cle, valeur)
            self.documents.append(document)
        if document is None:
            return SimpleNamespace(matched_count=0)

        document.update(deepcopy(modification.get("$set", {})))
        return SimpleNamespace(matched_count=1)


class ColliersTests(unittest.TestCase):
    def setUp(self):
        maintenant = datetime.now(timezone.utc)
        self.debut_initial = maintenant - timedelta(days=2)
        self.client_id = "client-a"
        self.colliers = CollectionMemoire([
            {
                "client_id": self.client_id,
                "collier_id": "device-01",
                "animal_id": "animal-a",
                "revision": 0,
                "affectations": [{
                    "animal_id": "animal-a",
                    "debut": self.debut_initial,
                    "fin": None,
                    "affecte_par": "owner-a",
                }],
            },
            {
                "client_id": "client-b",
                "collier_id": "device-02",
                "animal_id": None,
                "revision": 0,
                "affectations": [],
            },
        ])
        self.animaux = CollectionMemoire()
        self.proprietaire = {
            "_id": "owner-a",
            "role": "superadmin",
            "client_id": self.client_id,
            "numero_client": "00000001",
        }

    def test_reeffectation_garde_l_historique_et_resout_selon_la_date(self):
        resultat = affecter_collier(
            self.colliers,
            self.animaux,
            "device-01",
            AffectationCollier(animal_id="animal-b"),
            self.proprietaire,
        )

        self.assertEqual(resultat["animal_id"], "animal-b")
        self.assertEqual(len(resultat["affectations"]), 2)
        ancienne, actuelle = resultat["affectations"]
        self.assertIsNotNone(ancienne["fin"])
        self.assertEqual(
            animal_pour_collier(
                self.colliers,
                self.client_id,
                "device-01",
                ancienne["debut"] + timedelta(hours=1),
            ),
            "animal-a",
        )
        self.assertEqual(
            animal_pour_collier(
                self.colliers,
                self.client_id,
                "device-01",
                actuelle["debut"] + timedelta(seconds=1),
            ),
            "animal-b",
        )

    def test_dissociation_clot_l_affectation_sans_supprimer_l_historique(self):
        resultat = dissocier_collier(
            self.colliers,
            "device-01",
            self.proprietaire,
        )

        self.assertIsNone(resultat["animal_id"])
        self.assertIsNotNone(resultat["affectations"][0]["fin"])
        self.assertIsNone(
            animal_pour_collier(
                self.colliers,
                self.client_id,
                "device-01",
                datetime.now(timezone.utc),
            )
        )

    def test_premier_signal_decouvre_un_collier_non_affecte(self):
        reception = datetime.now(timezone.utc)
        position = SimpleNamespace(
            timestamp=reception,
            lat=36.7,
            lon=3.1,
            vitesse=0.4,
            activite="repos",
        )
        client = {
            "_id": self.client_id,
            "numero_client": "00000001",
        }

        avant = datetime.now(timezone.utc)
        enregistrer_signal(
            self.colliers,
            client,
            "device-03",
            position,
        )
        apres = datetime.now(timezone.utc)

        collier = self.colliers.find_one({
            "client_id": self.client_id,
            "collier_id": "device-03",
        })
        self.assertLessEqual(avant, collier["derniere_reception"])
        self.assertLessEqual(collier["derniere_reception"], apres)
        self.assertEqual(
            collier["derniere_position"]["timestamp"],
            reception,
        )
        self.assertEqual(
            animal_pour_collier(
                self.colliers,
                self.client_id,
                "device-03",
                reception,
            ),
            None,
        )

    def test_liste_et_affectations_restent_isolees_par_client(self):
        resultat = lister_colliers(self.colliers, self.proprietaire)

        self.assertEqual([item["collier_id"] for item in resultat], ["device-01"])
        autre_client = {
            **self.proprietaire,
            "client_id": "client-c",
            "numero_client": "00000003",
        }
        with self.assertRaises(HTTPException) as erreur:
            affecter_collier(
                self.colliers,
                self.animaux,
                "device-02",
                AffectationCollier(animal_id="animal-x"),
                autre_client,
            )
        self.assertEqual(erreur.exception.status_code, 404)

    def test_un_animal_ne_peut_pas_avoir_deux_colliers_actifs(self):
        self.colliers.documents.append({
            "client_id": self.client_id,
            "collier_id": "device-03",
            "animal_id": "animal-b",
            "revision": 0,
            "affectations": [{
                "animal_id": "animal-b",
                "debut": self.debut_initial,
                "fin": None,
                "affecte_par": "owner-a",
            }],
        })
        with self.assertRaises(HTTPException) as erreur:
            affecter_collier(
                self.colliers,
                self.animaux,
                "device-01",
                AffectationCollier(animal_id="animal-b"),
                self.proprietaire,
            )
        self.assertEqual(erreur.exception.status_code, 409)

    def test_utilisateur_non_proprietaire_ne_peut_pas_gerer_les_colliers(self):
        utilisateur = {**self.proprietaire, "role": "utilisateur"}
        with self.assertRaises(HTTPException) as erreur:
            lister_colliers(self.colliers, utilisateur)
        self.assertEqual(erreur.exception.status_code, 403)


if __name__ == "__main__":
    unittest.main()
