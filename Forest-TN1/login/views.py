import random
import string

from django.contrib import messages
from django.shortcuts import redirect, render

from espace_travaille.decorators import connexion_requise
from utilisateur.models import User

from .forms import LoginForm


def login(request):
    if request.method == 'POST':
        form = LoginForm(request.POST)
        if form.is_valid():
            email = form.cleaned_data['email']
            cin = form.cleaned_data['cin']
            mot_de_passe = form.cleaned_data['password']
            try:
                utilisateur = User.objects.get(email=email, cin=cin, password=mot_de_passe)
                request.session['user_id'] = utilisateur.email
                return redirect('accueil')
            except User.DoesNotExist:
                messages.error(request, "Aucun utilisateur trouvé avec ces informations.")
    else:
        form = LoginForm()

    return render(request, 'login/login.html', {'form': form})


@connexion_requise
def logout(request):
    if 'user_id' in request.session:
        del request.session['user_id']
    return redirect('login')


def generate_password(length=10):
    digits = string.digits
    return ''.join(random.choice(digits) for _ in range(length))


def mot_de_passe_oublie(request):
    success = False
    email = None
    new_password = None
    username = None
    nom = None

    if request.method == 'POST':
        email = request.POST.get('email', '').strip()
        try:
            utilisateur = User.objects.get(email=email)
            new_password = generate_password(10)
            utilisateur.password = new_password
            utilisateur.save(update_fields=['password'])

            success = True
            username = utilisateur.prenom
            nom = utilisateur.nom
            messages.success(request, "Un nouveau mot de passe a été généré et sera envoyé à votre adresse e-mail.")

            return render(request, 'login/mot_de_passe_oublie.html', {
                'success': success,
                'email': email,
                'username': username,
                'new_password': new_password,
                'nom': nom,
            })

        except User.DoesNotExist:
            messages.error(request, "Aucun utilisateur trouvé avec cet e-mail.")

    return render(request, 'login/mot_de_passe_oublie.html', {
        'success': success,
        'email': email,
        'new_password': new_password,
        'username': username,
        'nom': nom,
    })