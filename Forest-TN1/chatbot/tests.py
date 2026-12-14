from datetime import date

from django.contrib.auth.middleware import AuthenticationMiddleware
from django.contrib.auth.models import User as DjangoUser
from django.contrib.sessions.middleware import SessionMiddleware
from django.test import RequestFactory, TestCase

from chatbot.models import ChatbotConversation
from chatbot.tools import execute_tool
from chatbot.views import start_conversation
from utilisateur.models import User as CustomUser


class ChatbotConversationTests(TestCase):
    def _build_request(self, custom_user):
        factory = RequestFactory()
        request = factory.get("/chatbot/start/")
        SessionMiddleware(lambda req: None).process_request(request)
        request.session["user_id"] = custom_user.email
        request.session.save()
        AuthenticationMiddleware(lambda req: None).process_request(request)
        return request

    def test_start_conversation_uses_custom_user_instance(self):
        custom_user = CustomUser.objects.create(
            nom="Abdel",
            prenom="Kader",
            age=30,
            cin="12345678",
            email="abdelkader@example.com",
            password="secret",
            metier="Agent",
            date_naissance=date(1995, 1, 1),
        )
        DjangoUser.objects.create_user(
            username=custom_user.email,
            email=custom_user.email,
            password="secret",
        )

        request = self._build_request(custom_user)
        response = start_conversation(request)

        self.assertEqual(response.status_code, 302)
        conversation = ChatbotConversation.objects.get(user=custom_user)
        self.assertEqual(conversation.user, custom_user)

    def test_find_users_with_key_returns_users_with_key(self):
        CustomUser.objects.create(
            nom="Alice",
            prenom="A",
            age=25,
            cin="11111111",
            email="alice@example.com",
            password="secret",
            metier="Agent",
            date_naissance=date(1998, 1, 1),
            cle="KEY-001",
        )
        CustomUser.objects.create(
            nom="Bob",
            prenom="B",
            age=30,
            cin="22222222",
            email="bob@example.com",
            password="secret",
            metier="Agent",
            date_naissance=date(1995, 1, 1),
            cle="",
        )

        result = execute_tool("find_users_with_key", {"limit": 10})

        self.assertIn("Alice", result)
        self.assertNotIn("KEY-001", result)
        self.assertNotIn("Bob", result)
