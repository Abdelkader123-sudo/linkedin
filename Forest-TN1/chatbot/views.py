# chatbot/views.py
import json

from django.shortcuts import render, get_object_or_404, redirect
from django.http import JsonResponse, StreamingHttpResponse
from django.views.decorators.http import require_POST

from espace_travaille.decorators import connexion_requise, get_utilisateur_connecte

from .models import ChatbotConversation, Message
from .services import get_chat_response, stream_chat_response, stream_agent_response

# Nombre maximum de messages (user + assistant) envoyés au modèle comme contexte.
MAX_HISTORY_MESSAGES = 20


# ---------------------------------------------------------------------
# Statut du provider (pour l'indicateur en ligne / hors ligne dans l'UI)
# ---------------------------------------------------------------------

@connexion_requise
def provider_status(request):
    from django.conf import settings
    import requests

    provider = getattr(settings, "LLM_PROVIDER", "ollama")

    if provider == "anthropic":
        api_key = getattr(settings, "ANTHROPIC_API_KEY", None)
        online = bool(api_key)
        label = "Claude (Anthropic)"
    else:
        try:
            resp = requests.get("http://localhost:11434/api/tags", timeout=2)
            online = resp.status_code == 200
        except Exception:
            online = False
        label = "Ranger"

    return JsonResponse({"online": online, "provider": label})


# ---------------------------------------------------------------------
# Liste des conversations
# ---------------------------------------------------------------------

@connexion_requise
def conversation_list(request):
    utilisateur = get_utilisateur_connecte(request)
    conversations = ChatbotConversation.objects.filter(user=utilisateur).order_by("-created_at")
    return render(request, "chatbot/conversation_liste.html", {"conversations": conversations})


@connexion_requise
def start_conversation(request):
    utilisateur = get_utilisateur_connecte(request)
    conversation = ChatbotConversation.objects.filter(user=utilisateur).order_by("-created_at").first()
    if not conversation:
        conversation = ChatbotConversation.objects.create(user=utilisateur)
    return redirect("chat", conversation_id=conversation.id)


@connexion_requise
def new_conversation(request):
    utilisateur = get_utilisateur_connecte(request)
    conversation = ChatbotConversation.objects.create(user=utilisateur)
    return redirect("chat", conversation_id=conversation.id)


@connexion_requise
@require_POST
def rename_conversation(request, conversation_id):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(ChatbotConversation, id=conversation_id, user=utilisateur)
    new_title = request.POST.get("title", "").strip()
    if new_title:
        conversation.title = new_title
        conversation.save()
    return redirect("conversation_list")


@connexion_requise
@require_POST
def delete_conversation(request, conversation_id):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(ChatbotConversation, id=conversation_id, user=utilisateur)
    conversation.delete()
    return redirect("conversation_list")


# ---------------------------------------------------------------------
# Vue de chat (affichage d'une conversation)
# ---------------------------------------------------------------------

@connexion_requise
def chat_view(request, conversation_id):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(ChatbotConversation, id=conversation_id, user=utilisateur)
    messages_history = conversation.messages.order_by("created_at")
    return render(request, "chatbot/chat.html", {
        "conversation": conversation,
        "messages_history": messages_history,
    })


# ---------------------------------------------------------------------
# Envoi de message — version simple (non-streaming)
# ---------------------------------------------------------------------

@connexion_requise
@require_POST
def send_message(request, conversation_id):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(ChatbotConversation, id=conversation_id, user=utilisateur)
    body = json.loads(request.body)
    user_text = body["message"]

    Message.objects.create(conversation=conversation, role="user", content=user_text)

    history = [
        {"role": m.role, "content": m.content}
        for m in conversation.messages.order_by("created_at")
        if m.role != "system"
    ]
    history = history[-MAX_HISTORY_MESSAGES:]

    reply = get_chat_response(history, system="Tu es un assistant utile.")
    Message.objects.create(conversation=conversation, role="assistant", content=reply)

    return JsonResponse({"reply": reply})


# ---------------------------------------------------------------------
# Envoi de message — version streaming (utilisée par chat.html)
# ---------------------------------------------------------------------

@connexion_requise
@require_POST
def send_message_stream(request, conversation_id):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(ChatbotConversation, id=conversation_id, user=utilisateur)
    body = json.loads(request.body)
    user_text = body["message"]

    Message.objects.create(conversation=conversation, role="user", content=user_text)

    history = [
        {"role": m.role, "content": m.content}
        for m in conversation.messages.order_by("created_at")
        if m.role != "system"
    ]
    history = history[-MAX_HISTORY_MESSAGES:]

    system_prompt = (
        "Tu es l'assistant Forest-TN. Tu as accès à des outils couvrant plusieurs domaines : "
        "la surveillance de capteurs environnementaux (température, humidité, pression, gaz) "
        "et la gestion des alertes ; les profils et données des utilisateurs de l'application ; "
        "les rapports de terrain envoyés par les agents ; et la carte des capteurs positionnés "
        "en Tunisie (emplacement, recherche par coordonnées, gouvernorat). "
        "N'hésite jamais à utiliser l'outil approprié, quel que soit le domaine de la question — "
        "tu n'es PAS limité aux seuls capteurs. Réponds toujours en français, de façon claire "
        "et concise."
    )

    agent_context = {"user_email": getattr(utilisateur, "email", None)}

    def event_stream():
        full_reply = ""
        for chunk in stream_agent_response(history, system=system_prompt, context=agent_context):
            full_reply += chunk
            yield chunk
        Message.objects.create(conversation=conversation, role="assistant", content=full_reply)

    response = StreamingHttpResponse(event_stream(), content_type="text/plain")
    response["Cache-Control"] = "no-cache"
    response["X-Accel-Buffering"] = "no"
    return response