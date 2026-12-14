import email

from django.shortcuts import render, redirect
from .forms import UserForm, UserFormAvecCle
from .models import User
from django.shortcuts import get_object_or_404
from django.contrib import messages
from espace_travaille.decorators import connexion_requise




def inscription(request):
    success = False
    nom = prenom = password = None
    email = None
    if request.method == 'POST':
        form = UserForm(request.POST)
        if form.is_valid():
            utilisateur = form.save()
            success = True
            email = utilisateur.email
            nom = utilisateur.nom
            prenom = utilisateur.prenom
            password = form.cleaned_data['password']
            form = UserForm()  # formulaire vide affiché après succès
    else:
        form = UserForm()

    return render(request, "utilisateur/inscription.html", {
        'form': form,
        'success': success,
        'nom': nom,
        'prenom': prenom,
        'password': password,
        'email':email,
    })

@connexion_requise
def liste(request):
    utilisateurs = User.objects.all()
    if request.method == 'POST':
        return redirect('liste')
    return render(request, 'utilisateur/liste_utilisateur.html', {'utilisateurs': utilisateurs})

def inscription1(request):
    success = False
    nom = prenom = password = email = cle = None

    if request.method == 'POST':
        form = UserFormAvecCle(request.POST)
        if form.is_valid():
            utilisateur = form.save()
            success = True
            nom = utilisateur.nom
            prenom = utilisateur.prenom
            email = utilisateur.email
            password = form.cleaned_data['password']
            cle = form.cleaned_data.get('cle')
            if cle:
                messages.success(request, "L'utilisateur administrateur a été ajouté avec succès.")
            else:
                messages.success(request, "L'utilisateur a été ajouté avec succès.")
            form = UserFormAvecCle() 
    else:
        form = UserFormAvecCle()

    return render(request, "utilisateur/inscription(Admin).html", {
        'form': form,
        'success': success,
        'nom': nom,
        'prenom': prenom,
        'password': password,
        'email': email,
        'cle': cle,  
    })

@connexion_requise
def supprimer_utilisateur(request, pk):
    utilisateur = get_object_or_404(User, pk=pk)

    if request.method == 'POST' and not utilisateur.cle:
        nom = utilisateur.nom
        prenom = utilisateur.prenom
        utilisateur.delete()
        messages.success(request, f"L'utilisateur {nom} {prenom} a été supprimé avec succès.")
        return redirect('liste')

    if request.method == 'POST':
        messages.error(request, "Impossible de supprimer un utilisateur qui possède une clé.")

    # Si la méthode est GET, on affiche la page de confirmation
    return render(request, 'utilisateur/supprimer_utilisateur.html', {'utilisateur': utilisateur})

@connexion_requise
def bloquer_utilisateur(request, pk):
    utilisateur = get_object_or_404(User, pk=pk)

    if utilisateur.cle:
        messages.error(request, "Impossible de bloquer un utilisateur qui possède une clé.")
    elif utilisateur.is_active:
        utilisateur.is_active = False
        utilisateur.save()
        messages.success(request, f"L'utilisateur {utilisateur.nom} {utilisateur.prenom} a été bloqué avec succès.")
    else:
        messages.info(request, f"L'utilisateur {utilisateur.nom} {utilisateur.prenom} est déjà bloqué.")

    return redirect('liste')

@connexion_requise
def debloquer_utilisateur(request, pk):
    utilisateur = get_object_or_404(User, pk=pk)

    if utilisateur.cle:
        messages.error(request, "Impossible de débloquer un utilisateur qui possède une clé.")
    elif not utilisateur.is_active:
        utilisateur.is_active = True
        utilisateur.save()
        messages.success(request, f"L'utilisateur {utilisateur.nom} {utilisateur.prenom} a été débloqué avec succès.")
    else:
        messages.info(request, f"L'utilisateur {utilisateur.nom} {utilisateur.prenom} est déjà actif.")

    return redirect('liste')