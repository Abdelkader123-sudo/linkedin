import os
import unittest
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from unittest.mock import patch

os.environ.setdefault("JWT_SECRET", "messagerie-test-secret-with-at-least-32-bytes")

import jwt
from bson import ObjectId
from fastapi import BackgroundTasks, HTTPException
from pymongo.errors import DuplicateKeyError

from auth import SECRET, creer_dependance_courant
from messagerie import (
    ConversationDirecte,
    NouveauGroupe,
    NouveauMessage,
    NouveauxMembres,
    InstallationFCM,
    ModifierTelephoneAnnuaire,
    creer_routeur_messagerie,
    nettoyer_conversations,
)


class Curseur(list):
    def sort(self, key, direction=None):
        if isinstance(key, list):
            for champ, sens in reversed(key):
                super().sort(key=lambda document: document.get(champ), reverse=sens < 0)
        else:
            super().sort(key=lambda document: document.get(key), reverse=direction == -1)
        return self

    def limit(self, limite):
        return Curseur(self[:limite])


class CollectionMemoire:
    def __init__(self):
        self.documents = []
        self.index_uniques = set()

    def create_index(self, *args, **kwargs):
        if kwargs.get("unique"):
            self.index_uniques.add(kwargs.get("name", "direct_key"))

    def _correspond(self, document, filtre):
        for cle, valeur in filtre.items():
            courant = document
            for partie in cle.split("."):
                courant = (
                    courant.get(partie)
                    if isinstance(courant, dict)
                    else None
                )
            if isinstance(valeur, dict):
                if "$in" in valeur:
                    options = valeur["$in"]
                    if isinstance(courant, list):
                        if not any(element in courant for element in options):
                            return False
                    elif courant not in options:
                        return False
                elif "$exists" in valeur and (cle in document) != valeur["$exists"]:
                    return False
                elif "$ne" in valeur and (
                    courant == valeur["$ne"]
                    or (
                        isinstance(courant, list)
                        and valeur["$ne"] in courant
                    )
                ):
                    return False
                elif "$lt" in valeur and not courant < valeur["$lt"]:
                    return False
                elif "$gte" in valeur and not courant >= valeur["$gte"]:
                    return False
            elif isinstance(courant, list):
                if valeur not in courant:
                    return False
            elif courant != valeur:
                return False
        return True

    def find_one(self, filtre, projection=None):
        return next(
            (document for document in self.documents
             if self._correspond(document, filtre)),
            None,
        )

    def find(self, filtre, projection=None):
        return Curseur(
            document for document in self.documents
            if self._correspond(document, filtre)
        )

    def insert_one(self, document):
        if document.get("direct_key") and any(
            actuel.get("direct_key") == document["direct_key"]
            for actuel in self.documents
        ):
            raise DuplicateKeyError("direct key exists")
        document["_id"] = document.get("_id", ObjectId())
        self.documents.append(document)
        return SimpleNamespace(inserted_id=document["_id"])

    def update_one(self, filtre, changements):
        document = self.find_one(filtre)
        if document is None:
            return SimpleNamespace(matched_count=0, modified_count=0)
        for cle, valeur in changements.get("$set", {}).items():
            document[cle] = valeur
        for cle, valeur in changements.get("$addToSet", {}).items():
            if isinstance(valeur, dict) and "$each" in valeur:
                ajouts = valeur["$each"]
            else:
                ajouts = [valeur]
            document.setdefault(cle, [])
            document[cle] = list(dict.fromkeys(document[cle] + ajouts))
        for cle, valeur in changements.get("$pull", {}).items():
            document[cle] = [element for element in document.get(cle, []) if element != valeur]
        for cle in changements.get("$unset", {}):
            document.pop(cle, None)
        return SimpleNamespace(matched_count=1, modified_count=1)

    def find_one_and_delete(self, filtre):
        document = self.find_one(filtre)
        if document is not None:
            self.documents.remove(document)
        return document

    def delete_many(self, filtre):
        supprimés = [
            document for document in self.documents
            if self._correspond(document, filtre)
        ]
        self.documents = [
            document for document in self.documents
            if not self._correspond(document, filtre)
        ]
        return SimpleNamespace(deleted_count=len(supprimés))

    def update_many(self, filtre, changements):
        modifies = 0
        for document in self.documents:
            if not self._correspond(document, filtre):
                continue
            for cle, valeur in changements.get("$pull", {}).items():
                document[cle] = [
                    element for element in document.get(cle, []) if element != valeur
                ]
            modifies += 1
        return SimpleNamespace(modified_count=modifies)


class BaseMemoire:
    def __init__(self):
        self.collections = {}

    def __getitem__(self, nom):
        return self.collections.setdefault(nom, CollectionMemoire())


def _route(routeur, chemin, methode):
    return next(
        route.endpoint
        for route in routeur.routes
        if route.path == chemin and methode in route.methods
    )


def _utilisateur(nom):
    return {
        "_id": ObjectId(),
        "nom": nom,
        "prenom": "",
        "nom_cle": nom.lower(),
        "prenom_cle": "",
        "role": "utilisateur",
        "client_id": "client-test",
        "numero_client": "00001",
    }


class MessagerieTests(unittest.TestCase):
    def test_nettoyage_supprime_conversation_inactive_et_messages_du_tenant(self):
        base = BaseMemoire()
        maintenant = datetime(2026, 5, 1, tzinfo=timezone.utc)
        limite = maintenant - timedelta(days=3)
        ancienne = ObjectId()
        autre_tenant = ObjectId()
        active = ObjectId()
        conversations = base["conversations"]
        conversations.insert_one({
            "_id": ancienne,
            "client_id": "ferme-a",
            "updated_at": limite - timedelta(seconds=1),
        })
        conversations.insert_one({
            "_id": autre_tenant,
            "client_id": "ferme-b",
            "updated_at": limite - timedelta(days=1),
        })
        conversations.insert_one({
            "_id": active,
            "client_id": "ferme-a",
            "updated_at": limite,
        })
        messages = base["messages"]
        messages.insert_one({"conversation_id": ancienne})
        messages.insert_one({"conversation_id": autre_tenant})
        messages.insert_one({"conversation_id": active})

        resultat = nettoyer_conversations(base, limite, client_id="ferme-a")

        self.assertEqual(resultat, {"conversations": 1, "messages": 1})
        self.assertIsNone(conversations.find_one({"_id": ancienne}))
        self.assertIsNotNone(conversations.find_one({"_id": autre_tenant}))
        self.assertIsNotNone(conversations.find_one({"_id": active}))
        self.assertEqual(len(messages.documents), 2)

    def test_annuaire_liste_les_numeros_de_la_ferme_uniquement(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob, sans_numero, autre_ferme = map(
            _utilisateur,
            ("Alice", "Bob", "Carole", "Dina"),
        )
        alice["telephone"] = "+216 12345678"
        bob["telephone"] = "98765432"
        sans_numero["telephone"] = ""
        autre_ferme["telephone"] = "12345678"
        autre_ferme["client_id"] = "autre-ferme"
        users = base["utilisateurs"]
        for utilisateur in (alice, bob, sans_numero, autre_ferme):
            users.insert_one(utilisateur)

        lister = _route(routeur, "/messagerie/annuaire", "GET")
        resultat = lister(utilisateur=alice)

        self.assertEqual(
            resultat["contacts"],
            [
                {
                    "id": str(alice["_id"]),
                    "nom": "Alice",
                    "prenom": "",
                    "telephone": "+216 12345678",
                },
                {
                    "id": str(bob["_id"]),
                    "nom": "Bob",
                    "prenom": "",
                    "telephone": "98765432",
                },
            ],
        )

    def test_utilisateur_peut_modifier_ou_supprimer_son_numero(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob = map(_utilisateur, ("Alice", "Bob"))
        alice["telephone"] = "12345678"
        bob["telephone"] = "87654321"
        users = base["utilisateurs"]
        users.insert_one(alice)
        users.insert_one(bob)
        modifier = _route(routeur, "/messagerie/annuaire/telephone", "PATCH")

        resultat = modifier(
            ModifierTelephoneAnnuaire(telephone="+216 11223344"),
            utilisateur=alice,
        )
        self.assertEqual(resultat, {"telephone": "+216 11223344"})
        self.assertEqual(alice["telephone"], "+216 11223344")
        self.assertEqual(bob["telephone"], "87654321")

        resultat = modifier(
            ModifierTelephoneAnnuaire(telephone=""),
            utilisateur=alice,
        )
        self.assertEqual(resultat, {"telephone": ""})
        self.assertEqual(alice["telephone"], "")

    def test_annuaire_refuse_un_numero_invalide(self):
        routeur = creer_routeur_messagerie(BaseMemoire())
        modifier = _route(routeur, "/messagerie/annuaire/telephone", "PATCH")

        with self.assertRaises(HTTPException) as erreur:
            modifier(
                ModifierTelephoneAnnuaire(telephone="12AB"),
                utilisateur=_utilisateur("Alice"),
            )

        self.assertEqual(erreur.exception.status_code, 422)

    def test_numero_du_proprietaire_est_synchronise_avec_le_client(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        proprietaire = _utilisateur("Propriétaire")
        proprietaire["role"] = "superadmin"
        proprietaire["telephone"] = "11111111"
        base["utilisateurs"].insert_one(proprietaire)
        client = {"_id": proprietaire["client_id"], "telephone": "11111111"}
        base["clients"].insert_one(client)
        modifier = _route(routeur, "/messagerie/annuaire/telephone", "PATCH")

        modifier(
            ModifierTelephoneAnnuaire(telephone="22222222"),
            utilisateur=proprietaire,
        )

        self.assertEqual(proprietaire["telephone"], "22222222")
        self.assertEqual(client["telephone"], "22222222")

    def test_routes_reutilisent_la_session_jwt_existante(self):
        users = CollectionMemoire()
        alice = _utilisateur("Alice")
        users.insert_one(alice)
        courant = creer_dependance_courant(users)
        jeton = jwt.encode(
            {
                "sub": str(alice["_id"]),
                "role": alice["role"],
                "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
            },
            SECRET,
            algorithm="HS256",
        )

        self.assertIs(courant(f"Bearer {jeton}"), alice)
        with self.assertRaises(HTTPException) as erreur:
            courant(None)
        self.assertEqual(erreur.exception.status_code, 401)

    def test_discussion_directe_unique_et_messages_prives(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob, charlie = map(_utilisateur, ("Alice", "Bob", "Charlie"))
        users = base["utilisateurs"]
        for utilisateur in (alice, bob, charlie):
            users.insert_one(utilisateur)

        ouvrir = _route(routeur, "/messagerie/conversations/direct", "POST")
        premiere = ouvrir(
            ConversationDirecte(destinataire_id=str(bob["_id"])),
            utilisateur=alice,
        )
        seconde = ouvrir(
            ConversationDirecte(destinataire_id=str(alice["_id"])),
            utilisateur=bob,
        )
        self.assertEqual(premiere["id"], seconde["id"])
        self.assertEqual(premiere["titre"], "Bob")
        self.assertEqual(seconde["titre"], "Alice")

        envoyer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "POST",
        )
        message = envoyer(
            premiere["id"],
            NouveauMessage(texte="Bonjour"),
            background_tasks=BackgroundTasks(),
            utilisateur=alice,
        )
        lire = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "GET",
        )
        self.assertEqual(
            lire(premiere["id"], limite=100, utilisateur=bob),
            [message],
        )
        with self.assertRaises(HTTPException) as erreur:
            lire(premiere["id"], limite=100, utilisateur=charlie)
        self.assertEqual(erreur.exception.status_code, 404)

    def test_suppression_pour_moi_masque_seulement_le_message_et_maj_le_dernier(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob = map(_utilisateur, ("Alice", "Bob"))
        base["utilisateurs"].insert_one(alice)
        base["utilisateurs"].insert_one(bob)
        conversation = _route(
            routeur,
            "/messagerie/conversations/direct",
            "POST",
        )(
            ConversationDirecte(destinataire_id=str(bob["_id"])),
            utilisateur=alice,
        )
        envoyer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "POST",
        )
        premier = envoyer(
            conversation["id"],
            NouveauMessage(texte="Message conservé"),
            background_tasks=BackgroundTasks(),
            utilisateur=alice,
        )
        dernier = envoyer(
            conversation["id"],
            NouveauMessage(texte="Message à supprimer"),
            background_tasks=BackgroundTasks(),
            utilisateur=alice,
        )
        supprimer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages/{message_id}",
            "DELETE",
        )
        reponse = supprimer(
            conversation["id"],
            dernier["id"],
            portee="moi",
            utilisateur=alice,
        )

        lire = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "GET",
        )
        self.assertEqual(reponse.status_code, 204)
        self.assertEqual(
            [message["id"] for message in lire(
                conversation["id"],
                limite=100,
                utilisateur=alice,
            )],
            [premier["id"]],
        )
        self.assertEqual(
            [message["id"] for message in lire(
                conversation["id"],
                limite=100,
                utilisateur=bob,
            )],
            [premier["id"], dernier["id"]],
        )
        dernier_message_alice = _route(
            routeur,
            "/messagerie/conversations",
            "GET",
        )(utilisateur=alice)[0]["dernier_message"]
        self.assertEqual(dernier_message_alice["id"], premier["id"])

    def test_suppression_pour_tous_remplace_le_contenu_et_est_reservee_a_l_expediteur(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob = map(_utilisateur, ("Alice", "Bob"))
        base["utilisateurs"].insert_one(alice)
        base["utilisateurs"].insert_one(bob)
        conversation = _route(
            routeur,
            "/messagerie/conversations/direct",
            "POST",
        )(
            ConversationDirecte(destinataire_id=str(bob["_id"])),
            utilisateur=alice,
        )
        message = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "POST",
        )(
            conversation["id"],
            NouveauMessage(texte="Secret"),
            background_tasks=BackgroundTasks(),
            utilisateur=alice,
        )
        supprimer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages/{message_id}",
            "DELETE",
        )

        with self.assertRaises(HTTPException) as erreur:
            supprimer(
                conversation["id"],
                message["id"],
                portee="tous",
                utilisateur=bob,
            )
        self.assertEqual(erreur.exception.status_code, 403)
        reponse = supprimer(
            conversation["id"],
            message["id"],
            portee="tous",
            utilisateur=alice,
        )
        lire = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "GET",
        )
        message_visible = lire(
            conversation["id"],
            limite=100,
            utilisateur=bob,
        )[0]

        self.assertEqual(reponse.status_code, 204)
        self.assertEqual(message_visible["id"], message["id"])
        self.assertEqual(message_visible["texte"], "")
        self.assertTrue(message_visible["supprime_pour_tous"])
        self.assertEqual(
            base["messages"].find_one({"_id": ObjectId(message["id"])})["texte"],
            "",
        )
        dernier_message = _route(
            routeur,
            "/messagerie/conversations",
            "GET",
        )(utilisateur=bob)[0]["dernier_message"]
        self.assertEqual(dernier_message["texte"], "")
        self.assertTrue(dernier_message["supprime_pour_tous"])

    def test_nouveau_message_planifie_fcm_pour_les_autres_membres(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob = map(_utilisateur, ("Alice", "Bob"))
        alice["fcm_installation_ids"] = ["installation-alice"]
        bob["fcm_installation_ids"] = ["installation-bob"]
        users = base["utilisateurs"]
        users.insert_one(alice)
        users.insert_one(bob)

        ouvrir = _route(routeur, "/messagerie/conversations/direct", "POST")
        conversation = ouvrir(
            ConversationDirecte(destinataire_id=str(bob["_id"])),
            utilisateur=alice,
        )
        envoyer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "POST",
        )
        taches = BackgroundTasks()
        with patch("messagerie.fcm_prete", return_value=True):
            envoyer(
                conversation["id"],
                NouveauMessage(texte="Bonjour"),
                background_tasks=taches,
                utilisateur=alice,
            )

        self.assertEqual(len(taches.tasks), 1)
        self.assertEqual(taches.tasks[0].args[1], ["installation-bob"])
        self.assertEqual(taches.tasks[0].args[2], conversation["id"])

    def test_groupe_et_refus_message_vide(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        alice, bob, charlie = map(_utilisateur, ("Alice", "Bob", "Charlie"))
        users = base["utilisateurs"]
        for utilisateur in (alice, bob, charlie):
            users.insert_one(utilisateur)

        creer = _route(routeur, "/messagerie/conversations/groupe", "POST")
        groupe = creer(
            NouveauGroupe(
                titre="Équipe",
                membres=[str(bob["_id"])],
            ),
            utilisateur=alice,
        )
        self.assertEqual(groupe["type"], "groupe")
        self.assertEqual(groupe["titre"], "Équipe")
        self.assertEqual(
            {membre["id"] for membre in groupe["membres"]},
            {str(alice["_id"]), str(bob["_id"])},
        )

        envoyer = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/messages",
            "POST",
        )
        with self.assertRaises(HTTPException) as erreur:
            envoyer(
                groupe["id"],
                NouveauMessage(texte="   "),
                background_tasks=BackgroundTasks(),
                utilisateur=alice,
            )
        self.assertEqual(erreur.exception.status_code, 422)

        ajouter = _route(
            routeur,
            "/messagerie/conversations/{conversation_id}/membres",
            "POST",
        )
        actualise = ajouter(
            groupe["id"],
            NouveauxMembres(membres=[str(charlie["_id"])]),
            utilisateur=alice,
        )
        self.assertEqual(len(actualise["membres"]), 3)

    def test_identifiant_fcm_enregistre_et_est_supprime_a_la_deconnexion(self):
        base = BaseMemoire()
        routeur = creer_routeur_messagerie(base)
        utilisateur = _utilisateur("Alice")
        autre = _utilisateur("Bob")
        autre["fcm_installation_ids"] = ["installation-de-test"]
        base["utilisateurs"].insert_one(utilisateur)
        base["utilisateurs"].insert_one(autre)
        enregistrer = _route(routeur, "/messagerie/installation-fcm", "POST")
        supprimer = _route(routeur, "/messagerie/installation-fcm", "DELETE")
        jeton = InstallationFCM(identifiant="installation-de-test")

        with patch("messagerie.fcm_prete", return_value=True):
            enregistrer(jeton, utilisateur=utilisateur)
            enregistrer(jeton, utilisateur=utilisateur)
        self.assertEqual(
            base["utilisateurs"].find_one({"_id": utilisateur["_id"]})[
                "fcm_installation_ids"
            ],
            ["installation-de-test"],
        )
        self.assertEqual(autre["fcm_installation_ids"], [])

        supprimer(jeton, utilisateur=utilisateur)
        self.assertEqual(
            base["utilisateurs"].find_one({"_id": utilisateur["_id"]})[
                "fcm_installation_ids"
            ],
            [],
        )

    def test_refuse_l_activation_fcm_si_le_serveur_n_est_pas_configure(self):
        routeur = creer_routeur_messagerie(BaseMemoire())
        enregistrer = _route(routeur, "/messagerie/installation-fcm", "POST")
        with patch("messagerie.fcm_prete", return_value=False):
            with self.assertRaises(HTTPException) as erreur:
                enregistrer(
                    InstallationFCM(identifiant="installation-de-test"),
                    utilisateur=_utilisateur("Alice"),
                )
        self.assertEqual(erreur.exception.status_code, 503)


if __name__ == "__main__":
    unittest.main()
