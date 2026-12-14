from django.db import models
from utilisateur.models import User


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


class Rapport(models.Model):
    nom = models.CharField(max_length=50)
    prenom = models.CharField(max_length=50)
    cin = models.CharField(max_length=8)
    metier = models.CharField(max_length=50)
    lieu_travaille = models.CharField(max_length=50)
    contenu = models.TextField(max_length=1000)
    date = models.DateField()
    temps = models.TimeField()

    def __str__(self):
        return f"Rapport de {self.prenom} {self.nom} - {self.date}"


class Conversation(models.Model):
    name = models.CharField(max_length=255, blank=True, null=True)
    is_group = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.name or f"Conversation #{self.pk}"


class Participant(models.Model):
    conversation = models.ForeignKey(
        Conversation, on_delete=models.CASCADE, related_name='participants'
    )
    user = models.ForeignKey(
        User, on_delete=models.CASCADE, related_name='conversation_participations'
    )

    class Meta:
        unique_together = ('conversation', 'user')

    def __str__(self):
        return f"{self.user} in {self.conversation}"


class Message(models.Model):
    conversation = models.ForeignKey(
        Conversation, on_delete=models.CASCADE, related_name='messages'
    )
    sender = models.ForeignKey(
        User, on_delete=models.CASCADE, related_name='sent_messages'
    )
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['created_at']

    def __str__(self):
        return f"{self.sender} — {self.content[:30]}"
        