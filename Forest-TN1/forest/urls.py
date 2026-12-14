from django.contrib import admin
from django.urls import path,include
from django.urls import path
urlpatterns = [
    path('admin/', admin.site.urls),
    path('',include('login.urls')),
    path('',include('accueil.urls')),
    path('',include('utilisateur.urls')),
    path('',include('espace_travaille.urls')),
    path('',include('LORA.urls')),
    path('chatbot/', include('chatbot.urls')),
    path('carte/', include('carte.urls')),
    path('', include('TTN.urls')),

]
