from . import views
from django.urls import path
urlpatterns = [
path('temps-reel/', views.temps_reel, name='temps_reel'),
path('api/derniere-mesure/', views.api_derniere_mesure, name='api_derniere_mesure'),
path('historique/', views.historique, name='historique'),
path('api/historique/', views.api_historique, name='api_historique'),
path('alertes/', views.alertes, name='alertes'),
]