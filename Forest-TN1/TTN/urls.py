from django.urls import path
from . import views

urlpatterns = [
    path('api/ttn/webhook/', views.ttn_webhook, name='ttn_webhook'),
    path('api/alertes/recentes/', views.alertes_recentes, name='alertes_recentes'),
    path('api/alertes/<int:alerte_id>/resoudre/', views.resoudre_alerte, name='resoudre_alerte'),
]