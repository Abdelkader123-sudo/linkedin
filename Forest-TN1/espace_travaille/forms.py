from django import forms
from .models import Rapport
from utilisateur.models import User

METIER_CHOICES = [
    ('', '--- Sélectionner ---'),
    ('ingenieur_forestier', 'Ingénieur forestier'),
    ('technicien_forestier', 'Technicien forestier'),
    ('garde_forestier', 'Garde forestier'),
    ('agent_forestier', 'Agent forestier'),
    ('chef_district_forestier', 'Chef de district forestier'),
    ('conservateur_forets', 'Conservateur des forêts'),
    ('ingenieur_agronome', 'Ingénieur agronome'),
    ('technicien_agricole', 'Technicien agricole'),
    ('vulgarisateur_agricole', 'Vulgarisateur agricole'),
    ('veterinaire', 'Vétérinaire'),
    ('technicien_veterinaire', 'Technicien vétérinaire'),
    ('agent_developpement_rural', 'Agent de développement rural'),
    ('responsable_reboisement', 'Responsable de reboisement'),
    ('agent_lutte_incendies', 'Agent de lutte contre les incendies de forêt'),
    ('inspecteur_environnement', "Inspecteur de l'environnement"),
    ('hydraulicien_forestier', 'Hydraulicien / gestion des eaux forestières'),
    ('cartographe_sig', 'Cartographe / spécialiste SIG'),
    ('chercheur_agronomique', 'Chercheur en recherche agronomique'),
    ('gestionnaire_parcs_naturels', 'Gestionnaire de parcs naturels'),
    ('administrateur', 'Administrateur / personnel administratif'),
    ('autre', 'Autre'),
]

GOUVERNORAT_CHOICES = [
    ('', '--- Sélectionner ---'),
    ('ariana', 'Ariana'), ('beja', 'Béja'), ('ben_arous', 'Ben Arous'),
    ('bizerte', 'Bizerte'), ('gabes', 'Gabès'), ('gafsa', 'Gafsa'),
    ('jendouba', 'Jendouba'), ('kairouan', 'Kairouan'), ('kasserine', 'Kasserine'),
    ('kebili', 'Kébili'), ('le_kef', 'Le Kef'), ('mahdia', 'Mahdia'),
    ('manouba', 'La Manouba'), ('medenine', 'Médenine'), ('monastir', 'Monastir'),
    ('nabeul', 'Nabeul'), ('sfax', 'Sfax'), ('sidi_bouzid', 'Sidi Bouzid'),
    ('siliana', 'Siliana'), ('sousse', 'Sousse'), ('tataouine', 'Tataouine'),
    ('tozeur', 'Tozeur'), ('tunis', 'Tunis'), ('zaghouan', 'Zaghouan'),
]


class RapportForm(forms.ModelForm):
    metier = forms.ChoiceField(choices=METIER_CHOICES)
    lieu_travaille = forms.ChoiceField(choices=GOUVERNORAT_CHOICES)

    class Meta:
        model = Rapport
        fields = ['nom', 'prenom', 'cin', 'metier', 'lieu_travaille', 'contenu', 'date', 'temps']
        widgets = {
            'contenu': forms.Textarea(attrs={'rows': 6}),
            'date': forms.DateInput(attrs={'type': 'date'}),
            'temps': forms.TimeInput(attrs={'type': 'time'}),
        }


class ConversationCreateForm(forms.Form):
    recipients = forms.ModelMultipleChoiceField(queryset=User.objects.all())
    group_name = forms.CharField(required=False, max_length=255)
    is_group = forms.BooleanField(required=False)

    def clean(self):
        cleaned = super().clean()
        recipients = cleaned.get('recipients')
        is_group = cleaned.get('is_group')
        if is_group and recipients and len(recipients) < 2:
            raise forms.ValidationError(
                "Une conversation de groupe nécessite au moins 2 autres participants."
            )
        return cleaned


class VerifierForm(forms.Form):
    nom = forms.CharField(max_length=20, label="Nom")
    prenom = forms.CharField(max_length=20, label="Prenom")
    cle = forms.CharField(max_length=12, label="Cle")
    cin = forms.CharField(max_length=8, label="CIN")
    email = forms.EmailField(label="Email")
     