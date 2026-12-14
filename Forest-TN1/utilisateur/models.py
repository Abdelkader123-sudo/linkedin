from django.db import models
from django.core.exceptions import ValidationError
from datetime import date


def valider_date_naissance(valeur):
    date_max = date(2006, 12, 31)
    if valeur > date_max:
        raise ValidationError("La date de naissance ne peut pas être postérieure à 2006.")
    if valeur > date.today():
        raise ValidationError("La date de naissance ne peut pas être dans le futur.")


class User(models.Model):
    nom = models.CharField(max_length=10)
    prenom = models.CharField(max_length=10)
    age = models.IntegerField()
    cin = models.CharField(max_length=8, unique=True)
    email = models.EmailField(primary_key=True)
    password = models.CharField(max_length=10)
    metier = models.CharField(max_length=150)
    date_naissance = models.DateField(validators=[valider_date_naissance]) 
    is_active = models.BooleanField(default=True)
    cle = models.CharField(max_length=12, blank=True)