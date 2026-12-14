from . import views
from django.urls import path
urlpatterns = [
    path('',views.login,name='login'),
    path('logout',views.logout,name='logout'),
    path('mot_de_passe_oublie/', views.mot_de_passe_oublie, name='mot_de_passe_oublie'),
]