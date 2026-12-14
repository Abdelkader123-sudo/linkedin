from django.test import TestCase
from django.urls import reverse

from utilisateur.models import User


class PasswordResetTests(TestCase):
    def test_password_reset_generates_and_saves_new_password(self):
        user = User.objects.create(
            nom='Doe',
            prenom='John',
            age=30,
            cin='12345678',
            email='john@example.com',
            password='oldpass',
            metier='Test',
            date_naissance='1990-01-01',
            is_active=True,
        )

        response = self.client.post(reverse('mot_de_passe_oublie'), {'email': 'john@example.com'})

        self.assertEqual(response.status_code, 200)
        user.refresh_from_db()
        self.assertNotEqual(user.password, 'oldpass')
        self.assertEqual(len(user.password), 10)
        self.assertContains(response, 'Un nouveau mot de passe a été généré')
