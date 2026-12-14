from django.test import TestCase
from django.utils import timezone

from TTN.models import Mesure
from utilisateur.models import User


class AlertesPageTests(TestCase):
    def test_api_derniere_mesure_returns_latest_measure_without_login(self):
        Mesure.objects.create(
            device_id='forestttn',
            temperature=21.5,
            humidite=65.0,
            pression=1013.0,
            gaz=120.0,
            recu_le=timezone.now(),
        )

        response = self.client.get('/api/derniere-mesure/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['trouve'], True)
        self.assertEqual(response.json()['temperature'], 21.5)

    def test_alertes_page_includes_sound_notification_script(self):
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

        response = self.client.get('/alertes/')

        self.assertEqual(response.status_code, 200)
        self.assertContains(response, 'notifications sonores')
        self.assertContains(response, 'AudioContext')
        self.assertContains(response, 'resume()')
        self.assertContains(response, 'alertes_recentes')
