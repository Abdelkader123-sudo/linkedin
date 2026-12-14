# chatbot/urls.py
from django.urls import path
from . import views

urlpatterns = [
    path("", views.conversation_list, name="conversation_list"),
    path("start/", views.start_conversation, name="start_conversation"),
    path("new/", views.new_conversation, name="new_conversation"),
    path("status/", views.provider_status, name="provider_status"),

    path("conversations/<int:conversation_id>/", views.chat_view, name="chat"),
    path("conversations/<int:conversation_id>/send/", views.send_message, name="send_message"),
    path("conversations/<int:conversation_id>/send-stream/", views.send_message_stream, name="send_message_stream"),
    path("conversations/<int:conversation_id>/rename/", views.rename_conversation, name="rename_conversation"),
    path("conversations/<int:conversation_id>/delete/", views.delete_conversation, name="delete_conversation"),
]
