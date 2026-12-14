from django.contrib import admin
from .models import Mesure, Alerte, EtatFWI


@admin.register(Mesure)
class MesureAdmin(admin.ModelAdmin):
    list_display = (
        'device_id', 'recu_le',
        'temperature', 'humidite', 'pression', 'gaz',
        'fwi', 'niveau_risque', 'feu_detecte', 'alerte_active_affichage',
    )
    list_filter = ('device_id', 'niveau_risque', 'feu_detecte')
    ordering = ('-recu_le',)
    readonly_fields = ('recu_le',)

    fieldsets = (
        ('Identification', {'fields': ('device_id', 'recu_le')}),
        ('Données brutes (BME688)', {
            'fields': ('temperature', 'humidite', 'pression', 'gaz')
        }),
        ('Volet Prédiction — FWI', {
            'fields': ('ffmc', 'dmc', 'dc', 'isi', 'bui', 'fwi', 'niveau_risque')
        }),
        ('Volet Détection — Caméra', {
            'fields': ('feu_detecte',)
        }),
    )

    def alerte_active_affichage(self, obj):
        return obj.alerte_active
    alerte_active_affichage.boolean = True
    alerte_active_affichage.short_description = "Alerte active ?"


@admin.register(EtatFWI)
class EtatFWIAdmin(admin.ModelAdmin):
    list_display = ('device_id', 'date', 'ffmc', 'dmc', 'dc')
    list_filter = ('device_id',)
    ordering = ('-date',)


@admin.register(Alerte)
class AlerteAdmin(admin.ModelAdmin):
    list_display = ('titre', 'niveau', 'mesure', 'declenchee_le', 'resolue')
    list_filter = ('niveau', 'resolue')
    ordering = ('-declenchee_le',)
    actions = ['marquer_resolue']

    def marquer_resolue(self, request, queryset):
        queryset.update(resolue=True)
    marquer_resolue.short_description = "Marquer les alertes sélectionnées comme résolues"