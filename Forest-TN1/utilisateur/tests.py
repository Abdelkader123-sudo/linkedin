from datetime import date

from types import SimpleNamespace

from django.contrib.messages import get_messages
from django.contrib.messages.middleware import MessageMiddleware
from django.contrib.sessions.middleware import SessionMiddleware
from django.test import RequestFactory, TestCase

from utilisateur.models import User
from utilisateur.views import bloquer_utilisateur, debloquer_utilisateur, supprimer_utilisateur


class UserManagementViewsTests(TestCase):
    def setUp(self):
        self.factory = RequestFactory()

    def _build_request(self, method="get", path="/", user_id=None):
        request = self.factory.generic(method, path)
        session_middleware = SessionMiddleware(lambda req: None)
        session_middleware.process_request(request)
        request.session["user_id"] = user_id
        request.session.save()
        request.user = SimpleNamespace(is_authenticated=True, email=user_id)
        message_middleware = MessageMiddleware(lambda req: None)
        message_middleware.process_request(request)
        return request

    def _create_user(self, **overrides):
        defaults = {
            "nom": "Test",
            "prenom": "User",
            "age": 30,
            "cin": "00000000",
            "email": "test@example.com",
            "password": "secret",
            "metier": "Agent",
            "date_naissance": date(1995, 1, 1),
            "is_active": True,
            "cle": "",
        }
        defaults.update(overrides)
        return User.objects.create(**defaults)

    def test_cannot_delete_user_with_key(self):
        user = self._create_user(email="withkey@example.com", cle="KEY-123")
        request = self._build_request(method="post", path=f"/utilisateurs/{user.pk}/supprimer/", user_id=user.email)

        response = supprimer_utilisateur(request, user.pk)

        self.assertEqual(response.status_code, 200)
        self.assertTrue(User.objects.filter(pk=user.pk).exists())
        messages = list(get_messages(request))
        self.assertTrue(any("Impossible de supprimer" in str(message) for message in messages))

    def test_cannot_block_user_with_key(self):
        user = self._create_user(email="withkey2@example.com", cle="KEY-456")
        request = self._build_request(method="get", path=f"/utilisateurs/{user.pk}/bloquer/", user_id=user.email)

        response = bloquer_utilisateur(request, user.pk)

        self.assertEqual(response.status_code, 302)
        user.refresh_from_db()
        self.assertTrue(user.is_active)

    def test_cannot_unblock_user_with_key(self):
        user = self._create_user(email="withkey3@example.com", cle="KEY-789", is_active=False)
        request = self._build_request(method="get", path=f"/utilisateurs/{user.pk}/debloquer/", user_id=user.email)

        response = debloquer_utilisateur(request, user.pk)

        self.assertEqual(response.status_code, 302)
        user.refresh_from_db()
        self.assertFalse(user.is_active)
