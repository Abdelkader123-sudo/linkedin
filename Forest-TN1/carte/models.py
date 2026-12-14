from django.db import models


class CapteurPosition(models.Model):
    """
    Position géographique d'un capteur sur la carte.
    Le lien avec les données réelles (température, etc.) se fait via
    device_id, qui doit correspondre à LORA.Mesure.device_id.
    """
    device_id = models.CharField(
        max_length=100,
        help_text="Doit correspondre au device_id utilisé dans les mesures LORA."
    )
    nom = models.CharField(max_length=150, blank=True, help_text="Nom affiché sur la carte (optionnel).")
    latitude = models.FloatField()
    longitude = models.FloatField()
    ajoute_le = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-ajoute_le']

    def __str__(self):
        return f"{self.nom or self.device_id} ({self.latitude}, {self.longitude})"