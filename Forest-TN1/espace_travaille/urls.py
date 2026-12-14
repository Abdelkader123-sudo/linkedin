from . import views
from django.urls import path

urlpatterns = [
    path('espace/', views.espace, name='espace'),
    path('etape/', views.etape, name='etape'),
    path('rapport/', views.creer_rapport, name='rapport'),
    path('rapport1/', views.creer_rapport1, name='rapport1'),
    path('espace/messagerie', views.messagerie, name='messagerie'),
    path('messagerie/<str:pk>', views.messagerie_detail, name='messagerie_detail'),
    path('messagerie/<str:pk>/supprimer', views.supprimer_conversation, name='supprimer_conversation'),
    path('administrateur/',views.admininistrateur,name='admininistrateur'),
    path('liste_rapport/',views.liste_rapport,name="liste_rapport"),
    path('profile/',views.profile,name='profile'),
    path('verifier/',views.verifier,name='verifier'),
    path('incendies-forets/', views.incendies_forets, name='incendies_forets'),
]