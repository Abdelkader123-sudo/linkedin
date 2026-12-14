from . import views
from django.urls import path
urlpatterns = [
    path('accueil/',views.accueil,name='accueil'),
    path('propos',views.propos,name='propos')
]