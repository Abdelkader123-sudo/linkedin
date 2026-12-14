from . import views
from django.urls import path

urlpatterns = [
    path('inscription/',views.inscription,name='inscription'),
    path('liste',views.liste,name='liste'),
    path('inscription1',views.inscription1,name='inscription1'),
    path('supprimer/<str:pk>',views.supprimer_utilisateur,name='supprimer'),
    path('bloquer/<str:pk>',views.bloquer_utilisateur,name='bloquer'),
    path('debloquer/<str:pk>',views.debloquer_utilisateur,name='debloquer'),
]