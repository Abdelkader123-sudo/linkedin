from django.shortcuts import render, redirect, get_object_or_404
from django.contrib import messages
from utilisateur.models import User
from .forms import RapportForm, ConversationCreateForm ,VerifierForm
from .models import Conversation, Participant, Message , Rapport
from .decorators import connexion_requise, get_utilisateur_connecte
from chatbot.models import ChatbotConversation

@connexion_requise
def espace(request):
    utilisateur = get_utilisateur_connecte(request)
    conversations = ChatbotConversation.objects.filter(user=utilisateur).order_by("-created_at")
    return render(request, "espace_travaille/espace_travaille.html", {"conversations": conversations})

@connexion_requise
def etape(request):
    return render(request, 'espace_travaille/etape.html')

@connexion_requise
def creer_rapport(request):
    if request.method == 'POST':
        form = RapportForm(request.POST)
        if form.is_valid():
            form.save()
            messages.success(request, "votre rapport a été envoyé avec succès")
            return redirect('rapport')
        else:
            messages.error(request, "Désolé votre rapport n'a pas été envoyé")
    else:
        form = RapportForm()

    return render(request, 'espace_travaille/rapport.html', {'form': form})

@connexion_requise
def creer_rapport1(request):
    if request.method == 'POST':
        form = RapportForm(request.POST)
        if form.is_valid():
            form.save()
            messages.success(request, "votre rapport a été envoyé avec succès")
            return redirect('rapport')
        else:
            messages.error(request, "Désolé votre rapport n'a pas été envoyé")
    else:
        form = RapportForm()

    return render(request, 'espace_travaille/rapport_A.html', {'form': form})


@connexion_requise
def messagerie(request):
    utilisateur = get_utilisateur_connecte(request)
    search_query = request.GET.get('q', '')
    users = User.objects.exclude(pk=utilisateur.pk)
    if search_query:
        users = users.filter(nom__icontains=search_query)  # adapte au(x) champ(s) réel(s) de recherche

    if request.method == 'POST' and 'start_conversation' in request.POST:
        form = ConversationCreateForm(request.POST)
        if form.is_valid():
            recipients = list(form.cleaned_data['recipients'])
            is_group = form.cleaned_data['is_group']
            group_name = form.cleaned_data['group_name']

            conversation = Conversation.objects.create(
                name=group_name if is_group else None,
                is_group=is_group,
            )
            Participant.objects.create(conversation=conversation, user=utilisateur)
            for user in recipients:
                Participant.objects.create(conversation=conversation, user=user)

            messages.success(request, "Conversation créée.")
            return redirect('messagerie_detail', pk=conversation.pk)
        else:
            messages.error(request, "Impossible de créer la conversation.")

    conversations = Conversation.objects.filter(participants__user=utilisateur).distinct()

    return render(request, 'espace_travaille/messagerie.html', {
        'titre': 'Messagerie',
        'users': users,
        'search_query': search_query,
        'conversations': conversations,
        'utilisateur': utilisateur,
    })


@connexion_requise
def messagerie_detail(request, pk):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(Conversation, pk=pk, participants__user=utilisateur)

    if request.method == 'POST' and 'send_message' in request.POST:
        content = request.POST.get('content', '').strip()
        if content:
            Message.objects.create(conversation=conversation, sender=utilisateur, content=content)
        return redirect('messagerie_detail', pk=conversation.pk)

    conv_messages = conversation.messages.all()
    return render(request, 'espace_travaille/messagerie_detail.html', {
        'conversation': conversation,
        'conv_messages': conv_messages,
        'utilisateur': utilisateur,
    })


@connexion_requise
def supprimer_conversation(request, pk):
    utilisateur = get_utilisateur_connecte(request)
    conversation = get_object_or_404(Conversation, pk=pk, participants__user=utilisateur)
    if request.method == 'POST':
        conversation.delete()
        messages.success(request, "Conversation supprimée.")
    return redirect('messagerie')

@connexion_requise
def admininistrateur(request):
    return render(request,"espace_travaille/Admin.html")

@connexion_requise
def liste_rapport(request):
    rapports = Rapport.objects.all()
    if request.method == 'POST':
        return redirect('liste_rapport')
    return render(request,'espace_travaille/liste_rapport.html')
    


def verifier(request):
    if request.method == "POST":
        form = VerifierForm(request.POST)
        if form.is_valid():
            nom = form.cleaned_data['nom']
            prenom = form.cleaned_data['prenom']
            cle = form.cleaned_data['cle']
            cin = form.cleaned_data['cin']
            email = form.cleaned_data['email']

            utilisateur = User.objects.filter(
                nom=nom,
                prenom=prenom,
                cin=cin,
                cle=cle,
                email=email,
            ).first()

            if utilisateur and utilisateur.email == request.session.get("user_id"):
                request.session["is_admin_verified"] = True
                return redirect('admininistrateur')
            else:
                messages.error(request, "Aucun administrateur trouvé avec ces informations.")
    else:
        form = VerifierForm()

    return render(request, "espace_travaille/verifier.html", {"form": form})
        
@connexion_requise
def profile(request):
    utilisateur = get_utilisateur_connecte(request)
    return render(request, "espace_travaille/profile.html", {"utilisateur": utilisateur})

@connexion_requise
def incendies_forets(request):
    return render(request, 'espace_travaille/incendies_forets.html')