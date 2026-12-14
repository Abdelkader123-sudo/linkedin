from django.db import models
from django.utils import timezone


class Mesure(models.Model):
    NIVEAU_RISQUE_CHOICES = [
        ('BAS', 'Bas'),
        ('MODERE', 'Modéré'),
        ('HAUT', 'Haut'),
        ('TRES_HAUT', 'Très haut'),
        ('EXTREME', 'Extrême'),
    ]

    device_id = models.CharField(max_length=100, blank=True, default="capteur_principal", db_index=True)

    # --- Données brutes du capteur BME688 ---
    temperature = models.FloatField(null=True, blank=True)
    humidite = models.FloatField(null=True, blank=True)
    pression = models.FloatField(null=True, blank=True)
    gaz = models.FloatField(null=True, blank=True)

    # --- Volet "Prédiction" : composants du FWI calculés ---
    ffmc = models.FloatField(null=True, blank=True, verbose_name="FFMC")
    dmc = models.FloatField(null=True, blank=True, verbose_name="DMC")
    dc = models.FloatField(null=True, blank=True, verbose_name="DC")
    isi = models.FloatField(null=True, blank=True, verbose_name="ISI")
    bui = models.FloatField(null=True, blank=True, verbose_name="BUI")
    fwi = models.FloatField(null=True, blank=True, verbose_name="FWI")
    niveau_risque = models.CharField(
        max_length=10, choices=NIVEAU_RISQUE_CHOICES, null=True, blank=True
    )

    # --- Volet "Détection" : résultat du modèle CNN/FOMO embarqué (ESP32cam) ---
    feu_detecte = models.BooleanField(default=False, verbose_name="Feu détecté (caméra)")

    # --- Marqueur explicite de mesure de test (évite de déduire ce statut
    # via un filtre `endswith` sur device_id à chaque requête, ce qui ne peut
    # exploiter aucun index). Renseigné à la création dans les vues/handlers. ---
    est_test = models.BooleanField(default=False, db_index=True, verbose_name="Mesure de test")

    recu_le = models.DateTimeField(db_index=True)

    class Meta:
        ordering = ['-recu_le']
        verbose_name = "Mesure"
        verbose_name_plural = "Mesures"

    def __str__(self):
        return f"{self.device_id} — {timezone.localtime(self.recu_le):%d/%m/%Y %H:%M}"

    @property
    def alerte_active(self):
        """
        Signal d'alerte tel que défini dans la méthodologie : combinaison
        d'un risque climatique élevé (FWI >= HAUT) ET d'une détection
        visuelle positive.
        """
        risque_eleve = self.niveau_risque in ('HAUT', 'TRES_HAUT', 'EXTREME')
        return risque_eleve and self.feu_detecte


class EtatFWI(models.Model):
    """
    Conserve, pour chaque appareil (parcelle), l'état journalier du FWI
    (FFMC/DMC/DC de la veille), nécessaire au calcul cumulatif du jour
    suivant. Une seule ligne par (device_id, date).
    """
    device_id = models.CharField(max_length=100, db_index=True)
    date = models.DateField()

    ffmc = models.FloatField()
    dmc = models.FloatField()
    dc = models.FloatField()

    class Meta:
        ordering = ['-date']
        verbose_name = "État FWI journalier"
        verbose_name_plural = "États FWI journaliers"
        constraints = [
            models.UniqueConstraint(
                fields=['device_id', 'date'],
                name='unique_etat_fwi_par_device_et_jour',
            )
        ]

    def __str__(self):
        return f"{self.device_id} — {self.date} (FFMC={self.ffmc}, DMC={self.dmc}, DC={self.dc})"


class Alerte(models.Model):
    NIVEAU_CHOICES = [
        ('info', 'Information'),
        ('warning', 'Avertissement'),
        ('danger', 'Danger'),
    ]

    mesure = models.ForeignKey(
        Mesure,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='alertes'
    )
    niveau = models.CharField(max_length=10, choices=NIVEAU_CHOICES, default='warning')
    titre = models.CharField(max_length=150)
    message = models.TextField()
    declenchee_le = models.DateTimeField(auto_now_add=True)
    resolue = models.BooleanField(default=False)

    class Meta:
        ordering = ['-declenchee_le']
        verbose_name = "Alerte"
        verbose_name_plural = "Alertes"

    def __str__(self):
        return f"[{self.get_niveau_display()}] {self.titre}"