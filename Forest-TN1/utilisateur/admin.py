from django.contrib import admin

from .models import User


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ("email", "nom", "prenom", "is_active")
    search_fields = ("email", "nom", "prenom", "cin")