import unittest
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace

import numpy as np

from trajectoire_service import construire_centres_troupeau, executer_cycle


PARAMETRES = {
    "eps_troupeau_m": 30,
    "min_animaux_troupeau": 5,
    "distance_alerte_m": 120,
    "fraicheur_s": 600,
}


class Curseur(list):
    def sort(self, key, direction=None):
        if isinstance(key, list):
            for champ, sens in reversed(key):
                super().sort(
                    key=lambda document: document.get(champ),
                    reverse=sens < 0,
                )
        else:
            super().sort(
                key=lambda document: document.get(key),
                reverse=direction == -1,
            )
        return self


class CollectionMemoire:
    def __init__(self):
        self.documents = []

    def _correspond(self, document, filtre):
        for champ, valeur in filtre.items():
            courant = document.get(champ)
            if isinstance(valeur, dict):
                if "$gte" in valeur and courant < valeur["$gte"]:
                    return False
            elif courant != valeur:
                return False
        return True

    def find(self, filtre, projection=None):
        return Curseur(
            document for document in self.documents
            if self._correspond(document, filtre)
        )

    def find_one(self, filtre, projection=None):
        return next(
            (doc for doc in self.documents if self._correspond(doc, filtre)),
            None,
        )

    def replace_one(self, filtre, document, upsert=False):
        actuel = self.find_one(filtre)
        if actuel is not None:
            self.documents.remove(actuel)
        if actuel is not None or upsert:
            self.documents.append(document)


class BaseMemoire:
    def __init__(self):
        self.collections = {}

    def __getitem__(self, nom):
        return self.collections.setdefault(nom, CollectionMemoire())


class Predicteur:
    seuil = 100
    intervalle_s = 300

    def __call__(self, fenetres):
        return np.zeros((len(fenetres), 2), dtype=np.float32)


def _position(animal_id, instant, lat, ferme="Ferme principale"):
    return {
        "animal_id": animal_id,
        "timestamp": instant,
        "lat": lat,
        "lon": 10.0,
        "ferme": ferme,
        "client_id": "client-a",
        "numero_client": "00001",
    }


class TrajectoireServiceTests(unittest.TestCase):
    def test_centres_suivent_le_plus_grand_groupe_actif(self):
        debut = datetime(2026, 1, 1, 12, tzinfo=timezone.utc)
        positions = []
        for index in range(5):
            positions.append(_position(f"a{index}", debut, 36.8))
        for index in range(6):
            positions.append(_position(f"b{index}", debut, 36.81))
        positions.append(_position("autre-ferme", debut, 36.82, "Ferme secondaire"))

        instant_suivant = debut + timedelta(minutes=5)
        for index in range(5):
            positions.append(_position(f"a{index}", instant_suivant, 36.8))
        for index in range(6):
            positions.append(_position(f"b{index}", instant_suivant, 36.81))
        positions.extend(
            _position(f"a{index}", instant_suivant, 36.8)
            for index in range(5, 7)
        )

        centres = construire_centres_troupeau(
            positions,
            debut + timedelta(minutes=10),
            PARAMETRES,
            intervalle_s=300,
            historique_h=1,
        )

        self.assertEqual(len(centres), 2)
        self.assertAlmostEqual(centres[0]["lat"], 36.81, places=5)
        self.assertEqual(centres[0]["nb_animaux"], 6)
        self.assertAlmostEqual(centres[1]["lat"], 36.8, places=5)
        self.assertEqual(centres[1]["nb_animaux"], 7)

    def test_cycle_stocke_un_etat_unique_pour_le_troupeau(self):
        base = BaseMemoire()
        debut = datetime(2026, 1, 1, 12, tzinfo=timezone.utc)
        for pas in range(16):
            instant = debut + timedelta(minutes=5 * pas)
            for index in range(6):
                base["positions"].documents.append(
                    _position(f"animal-{index}", instant, 36.8 + pas * 0.00001)
                )

        bilan = executer_cycle(
            base,
            predire=Predicteur(),
            client_id="client-a",
            parametres=PARAMETRES,
            maintenant=debut + timedelta(minutes=75),
        )

        self.assertEqual(bilan, {"troupeaux": 1, "alertes": 0})
        etats = base["lstm_etat"].documents
        self.assertEqual(len(etats), 1)
        self.assertEqual(etats[0]["_id"], "client-a:troupeau_principal")
        self.assertEqual(etats[0]["animal_id"], "troupeau_principal")
        self.assertEqual(etats[0]["nom_trajectoire"], "Troupeau principal")
