import json

from django.test import TestCase
from django.utils import timezone

from TTN.models import Alerte, Mesure
from utilisateur.models import User


class AlertesApiTests(TestCase):
    def test_simulation_uses_recent_timestamps_for_latest_measure(self):
        mesure = Mesure.objects.create(
            device_id='capteur_test',
            temperature=45,
            humidite=15,
            pression=1010,
            gaz=120,
            feu_detecte=True,
            recu_le=timezone.now(),
        )

        latest = Mesure.objects.order_by('-recu_le').first()

        self.assertEqual(latest.id, mesure.id)

    def test_alertes_recentes_returns_json_for_custom_session_user(self):
        utilisateur = User.objects.create(
            nom='Durand',
            prenom='Paul',
            age=35,
            cin='12345678',
            email='paul@example.com',
            password='secret',
            metier='garde forestier',
            date_naissance='1990-01-15',
            is_active=True,
            cle='',
        )

        session = self.client.session
        session['user_id'] = utilisateur.email
        session.save()

        mesure = Mesure.objects.create(
            device_id='capteur_test',
            temperature=45,
            humidite=15,
            pression=1010,
            gaz=120,
            feu_detecte=True,
            recu_le='2026-01-01T12:00:00Z',
        )
        Alerte.objects.create(
            mesure=mesure,
            niveau='danger',
            titre='Alerte incendie',
            message='Test',
        )

        response = self.client.get('/api/alertes/recentes/')

        self.assertEqual(response.status_code, 200)
        payload = json.loads(response.content)
        self.assertGreaterEqual(payload['total_non_resolues'], 1)
        self.assertTrue(payload['alertes'])
