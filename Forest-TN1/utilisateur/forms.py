from .models import User
from django import forms


METIER_CHOICES = [
        ('<select> ', '<select> '),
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
        ('inspecteur_environnement', 'Inspecteur de l\'environnement'),
        ('hydraulicien_forestier', 'Hydraulicien / gestion des eaux forestières'),
        ('cartographe_sig', 'Cartographe / spécialiste SIG'),
        ('chercheur_agronomique', 'Chercheur en recherche agronomique'),
        ('gestionnaire_parcs_naturels', 'Gestionnaire de parcs naturels'),
        ('administrateur', 'Administrateur / personnel administratif'),
        ('autre', 'Autre'),
    ]


class UserForm(forms.ModelForm):
    """
    Formulaire d'inscription standard — SANS le champ 'cle'.
    Utilisé par la page d'inscription "normale".
    Ne pas modifier ses champs ici : toute évolution commune doit
    rester compatible avec les deux pages qui l'utilisent.
    """
    nom = forms.CharField(label='Nom')
    prenom = forms.CharField(label='Prenom')
    age = forms.IntegerField(label='Age')
    cin = forms.CharField(label='CIN')
    email = forms.EmailField(label='Email')
    password = forms.CharField(label='Mot de passe', widget=forms.PasswordInput)
    password2 = forms.CharField(label='Vérification du mot de passe', widget=forms.PasswordInput)
    metier = forms.ChoiceField(
        choices=METIER_CHOICES,
        label='Métier'
    )
    date_naissance = forms.DateField(
        label='Date de naissance',
        widget=forms.DateInput(attrs={'type': 'date'})
    )

    class Meta:
        model = User
        fields = ['nom', 'prenom', 'age', 'cin', 'email', 'password', 'metier', 'date_naissance']

    def clean(self):
        cleaned_data = super().clean()
        password = cleaned_data.get('password')
        password2 = cleaned_data.get('password2')

        if password and password2 and password != password2:
            raise forms.ValidationError(
                "Les deux mots de passe ne correspondent pas."
            )

        return cleaned_data


class UserFormAvecCle(UserForm):
    """
    Variante du formulaire d'inscription, avec le champ facultatif 'cle'
    en plus. Utilisée UNIQUEMENT par la page qui doit permettre de
    distinguer un compte admin d'un compte utilisateur normal.
    L'autre page continue d'utiliser UserForm, qui reste inchangé.
    """
    cle = forms.CharField(
        label='Clé administrateur',
        required=False,
        widget=forms.PasswordInput(render_value=True),
        help_text="Laissez ce champ vide pour un compte utilisateur normal. "
                  "Renseignez une clé valide pour créer un compte administrateur."
    )

    class Meta(UserForm.Meta):
        fields = UserForm.Meta.fields + ['cle']