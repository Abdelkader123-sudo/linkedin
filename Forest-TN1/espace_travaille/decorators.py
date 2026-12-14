from functools import wraps
from urllib.parse import urlencode

from django.shortcuts import redirect
from django.urls import reverse
from django.contrib.auth import login as django_login
from django.contrib.auth.models import User as DjangoUser

from utilisateur.models import User


def connexion_requise(view_func):
    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        user_id = request.session.get('user_id')
        if not user_id:
            login_url = reverse('login')
            return redirect(f"{login_url}?{urlencode({'next': request.path})}")

        utilisateur = User.objects.filter(email=user_id).first()
        if not utilisateur:
            login_url = reverse('login')
            return redirect(f"{login_url}?{urlencode({'next': request.path})}")

        # Synchronise avec Django si ce n'est pas déjà fait pour cet utilisateur
        if not request.user.is_authenticated or request.user.email != utilisateur.email:
            django_user = DjangoUser.objects.filter(email=utilisateur.email).first()
            if not django_user:
                django_user = DjangoUser.objects.create(
                    username=utilisateur.email,
                    email=utilisateur.email,
                    first_name=utilisateur.prenom,
                    last_name=utilisateur.nom,
                )
            django_user.backend = 'django.contrib.auth.backends.ModelBackend'
            django_login(request, django_user)

        return view_func(request, *args, **kwargs)
    return wrapper


def get_utilisateur_connecte(request):
    """Récupère l'utilisateur connecté à partir de la session, ou None."""
    user_id = request.session.get('user_id')
    if not user_id:
        return None
    return User.objects.filter(email=user_id).first()