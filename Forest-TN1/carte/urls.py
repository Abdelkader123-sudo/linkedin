from django.urls import path
from . import views

urlpatterns = [
    path("", views.carte_view, name="carte_view"),
    path("editer/", views.carte_edit, name="carte_edit"),

    path("api/points/", views.api_list_points, name="api_list_points"),
    path("api/points/ajouter/", views.api_add_point, name="api_add_point"),
    path("api/points/<int:point_id>/supprimer/", views.api_delete_point, name="api_delete_point"),
    path("api/mesure/<str:device_id>/", views.api_latest_mesure, name="api_latest_mesure"),
]