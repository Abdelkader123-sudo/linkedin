"""
Commande de test : simule plusieurs jours de données météo pour un
appareil donné, afin de vérifier l'évolution du FWI sans avoir besoin
d'attendre des jours réels ni de renvoyer manuellement depuis TTN.

Usage :
    python manage.py simuler_fwi --device forestttn --jours 14 --temp 34 --humidite 20
    python manage.py simuler_fwi --device forestttn --jours 5 --temp 25 --humidite 60 --pluie 10 --detecte
    python manage.py simuler_fwi --device forestttn --reset   # supprime les données de test de cet appareil
"""

import datetime
import random
from html import parser

from django.core.management.base import BaseCommand, CommandError
from django.utils import timezone

from TTN.models import Mesure, EtatFWI, Alerte
from TTN import fwi
from TTN.views import declencher_alerte_si_necessaire


class Command(BaseCommand):
    help = "Simule plusieurs jours de mesures pour tester l'évolution du FWI"

    def add_arguments(self, parser):
        parser.add_argument('--device', type=str, default='forestttn-test',
                             help="ID de l'appareil simulé (par défaut : forestttn-test)")
        parser.add_argument('--jours', type=int, default=10,
                             help="Nombre de jours consécutifs à simuler")
        parser.add_argument('--temp', type=float, default=32.0,
                             help="Température moyenne à simuler (°C)")
        parser.add_argument('--temp-min', type=float, default=None,
                             help="Température minimale journalière (°C)")
        parser.add_argument('--temp-max', type=float, default=None,
                             help="Température maximale journalière (°C)")
        parser.add_argument('--humidite', type=float, default=25.0,
                             help="Humidité relative moyenne à simuler (%%)")
        parser.add_argument('--humidite-min', type=float, default=None,
                             help="Humidité minimale journalière (%%)")
        parser.add_argument('--humidite-max', type=float, default=None,
                             help="Humidité maximale journalière (%%)")
        parser.add_argument('--vent', type=float, default=fwi.DEFAUT_VENT_KMH,
                             help="Vitesse du vent moyenne (km/h)")
        parser.add_argument('--vent-min', type=float, default=None,
                             help="Vitesse minimale du vent journalière (km/h)")
        parser.add_argument('--vent-max', type=float, default=None,
                             help="Vitesse maximale du vent journalière (km/h)")
        parser.add_argument('--pluie', type=float, default=0.0,
                             help="Pluie moyenne journalière (mm)")
        parser.add_argument('--pluie-min', type=float, default=None,
                             help="Pluie minimale journalière (mm)")
        parser.add_argument('--pluie-max', type=float, default=None,
                             help="Pluie maximale journalière (mm)")
        parser.add_argument('--detecte', action='store_true',
                             help="Simule aussi une détection caméra positive sur le dernier jour")
        parser.add_argument('--reset', action='store_true',
                             help="Supprime toutes les données de test pour ce device_id")
        parser.add_argument('--end-date', type=str, default=None,
                     help="Date finale de la simulation (format YYYY-MM-DD ou DD/MM/YYYY). Par défaut : aujourd'hui")

    def handle(self, *args, **options):
        device_id = options['device']

        if options['reset']:
            n1, _ = Mesure.objects.filter(device_id=device_id).delete()
            n2, _ = EtatFWI.objects.filter(device_id=device_id).delete()
            self.stdout.write(self.style.WARNING(
                f"Suppression : {n1} mesures et {n2} états FWI pour '{device_id}'."
            ))
            return

        nb_jours = options['jours']
        temperature_base = options['temp']
        humidite_base = options['humidite']
        vent_base = options['vent']
        pluie_base = options['pluie']
        temp_min = options['temp_min']
        temp_max = options['temp_max']
        humidite_min = options['humidite_min']
        humidite_max = options['humidite_max']
        vent_min = options['vent_min']
        vent_max = options['vent_max']
        pluie_min = options['pluie_min']
        pluie_max = options['pluie_max']

        self.stdout.write(self.style.NOTICE(
            f"\nSimulation de {nb_jours} jours pour '{device_id}' "
            f"(T={temperature_base}°C, H={humidite_base}%, vent={vent_base}km/h, pluie={pluie_base}mm/j)\n"
        ))

        def clamp(val, low, high):
            return max(low, min(high, val))

        def sample_range(min_val, max_val, fixed_val):
            if min_val is None and max_val is None:
                return fixed_val
            low = min_val if min_val is not None else fixed_val
            high = max_val if max_val is not None else fixed_val
            if low > high:
                raise CommandError(f"La valeur minimale ({low}) doit être inférieure ou égale à la valeur maximale ({high}).")
            return low if low == high else random.uniform(low, high)

        def next_value(prev_val, min_val, max_val, fixed_val):
            if min_val is None and max_val is None:
                return fixed_val
            low = min_val if min_val is not None else fixed_val
            high = max_val if max_val is not None else fixed_val
            if low > high:
                raise CommandError(f"La valeur minimale ({low}) doit être inférieure ou égale à la valeur maximale ({high}).")
            if prev_val is None:
                return low if low == high else random.uniform(low, high)
            variation = max((high - low) * 0.22, 0.6)
            next_low = clamp(prev_val - variation, low, high)
            next_high = clamp(prev_val + variation, low, high)
            return next_low if next_low == next_high else random.uniform(next_low, next_high)

        # date finale de la simulation (par défaut : aujourd'hui)
        end_date_opt = options.get('end_date')
        if end_date_opt:
            end_date = None
            for fmt in ('%Y-%m-%d', '%d/%m/%Y'):
                try:
                    end_date = datetime.datetime.strptime(end_date_opt, fmt).date()
                    break
                except ValueError:
                    continue
            if not end_date:
                raise CommandError("Format de date invalide pour --end-date (utiliser YYYY-MM-DD ou DD/MM/YYYY)")
        else:
            end_date = timezone.now().date()

        prev_temperature = None
        prev_humidite = None
        prev_vent = None
        prev_pluie = None

        for i in range(nb_jours):
            # jour_simule parcourt la plage : end_date - (nb_jours-1) .. end_date
            jour_simule = end_date - datetime.timedelta(days=(nb_jours - i - 1))
            mois = jour_simule.month

            etat_veille = (
                EtatFWI.objects
                .filter(device_id=device_id, date__lt=jour_simule)
                .order_by('-date')
                .first()
            )
            if etat_veille:
                ffmc_prec, dmc_prec, dc_prec = etat_veille.ffmc, etat_veille.dmc, etat_veille.dc
            else:
                ffmc_prec, dmc_prec, dc_prec = fwi.FFMC_INITIAL, fwi.DMC_INITIAL, fwi.DC_INITIAL

            temperature = next_value(prev_temperature, temp_min, temp_max, temperature_base)
            humidite = next_value(prev_humidite, humidite_min, humidite_max, humidite_base)
            vent_jour = next_value(prev_vent, vent_min, vent_max, vent_base)
            pluie_jour = next_value(prev_pluie, pluie_min, pluie_max, pluie_base)

            prev_temperature = temperature
            prev_humidite = humidite
            prev_vent = vent_jour
            prev_pluie = pluie_jour

            resultat = fwi.calculer_fwi_complet(
                temperature=temperature, humidite=humidite, mois=mois,
                ffmc_precedent=ffmc_prec, dmc_precedent=dmc_prec, dc_precedent=dc_prec,
                vent=vent_jour, pluie=pluie_jour,
            )

            EtatFWI.objects.update_or_create(
                device_id=device_id, date=jour_simule,
                defaults={'ffmc': resultat['ffmc'], 'dmc': resultat['dmc'], 'dc': resultat['dc']},
            )

            est_dernier_jour = (i == nb_jours - 1)
            feu_detecte = options['detecte'] and est_dernier_jour

            # moment : date simulée à midi (aware)
            naive = datetime.datetime(jour_simule.year, jour_simule.month, jour_simule.day, 12, 0, 0)
            try:
                moment = timezone.make_aware(naive, timezone.get_current_timezone())
            except Exception:
                # fallback : use timezone-aware now then replace date
                moment = timezone.now().replace(year=jour_simule.year, month=jour_simule.month, day=jour_simule.day, hour=12, minute=0, second=0, microsecond=0)

            mesure = Mesure.objects.create(
                device_id=device_id,
                temperature=temperature,
                humidite=humidite,
                pression=1013,
                gaz=100,
                ffmc=resultat['ffmc'], dmc=resultat['dmc'], dc=resultat['dc'],
                isi=resultat['isi'], bui=resultat['bui'], fwi=resultat['fwi'],
                niveau_risque=resultat['niveau_risque'],
                feu_detecte=feu_detecte,
                recu_le=moment,
            )

            if feu_detecte:
                declencher_alerte_si_necessaire(mesure)

            couleur = {
                'BAS': self.style.SUCCESS,
                'MODERE': self.style.SUCCESS,
                'HAUT': self.style.WARNING,
                'TRES_HAUT': self.style.WARNING,
                'EXTREME': self.style.ERROR,
            }.get(resultat['niveau_risque'], self.style.NOTICE)

            ligne = (
                f"  Jour {i + 1:2} ({jour_simule}) : "
                f"T={temperature:5.1f}°C H={humidite:5.1f}% vent={vent_jour:4.1f}km/h pluie={pluie_jour:4.1f}mm "
                f"FWI={resultat['fwi']:6.2f}  [{resultat['niveau_risque']:9}]  "
                f"FFMC={resultat['ffmc']:6.2f} DMC={resultat['dmc']:7.2f} DC={resultat['dc']:7.2f}"
            )
            if feu_detecte:
                ligne += "   🔥 détection simulée"

            self.stdout.write(couleur(ligne))

        self.stdout.write(self.style.SUCCESS(
            f"\n✅ Simulation terminée. {nb_jours} mesures créées pour '{device_id}'."
        ))

        alertes = Alerte.objects.filter(mesure__device_id=device_id, resolue=False)
        if alertes.exists():
            self.stdout.write(self.style.WARNING(f"\n⚠️  {alertes.count()} alerte(s) créée(s) :"))
            for a in alertes:
                self.stdout.write(f"   [{a.niveau}] {a.titre}")

        self.stdout.write(
            "\nConsultez le détail dans l'admin Django : /admin/TTN/mesure/"
            f"  (filtrer par device_id = {device_id})\n"
        )