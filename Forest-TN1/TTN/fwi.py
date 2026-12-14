"""
Module de calcul du FWI (Fire Weather Index) — Méthode Canadienne.

Implémente les équations du système canadien de calcul du risque
d'incendie (FFMC, DMC, DC, ISI, BUI, FWI), telles que décrites dans le
rapport (équations 3.1 à 3.31, méthode de Van Wagner, Service Canadien des
Forêts, 1961 — révisée depuis).

⚠️ LIMITATION CONNUE :
Le nœud capteur actuel (LoRa-E5 + DHT22) ne mesure que la température et
l'humidité relative. Le FWI standard nécessite aussi la vitesse du vent et
la pluie. En l'absence de ces capteurs, on utilise des valeurs par défaut
(voir DEFAUT_VENT_KMH et DEFAUT_PLUIE_MM ci-dessous). Cela rend le FWI une
ESTIMATION, à affiner si un anémomètre / pluviomètre est ajouté au nœud.
"""

import math

# --- Valeurs par défaut (à ajuster selon le climat local de la zone surveillée) ---
DEFAUT_VENT_KMH = 10.0   # vitesse du vent U12, en l'absence de capteur
DEFAUT_PLUIE_MM = 0.0    # pluie journalière P, en l'absence de capteur

# --- Valeurs de démarrage recommandées en début de saison (Van Wagner) ---
FFMC_INITIAL = 85.0
DMC_INITIAL = 6.0
DC_INITIAL = 15.0

# --- Table standard des facteurs de longueur du jour (latitudes ~45-55°N) ---
# NB : approximation également utilisée dans de nombreuses adaptations du
# système FWI hors Canada, faute de table spécifique pour chaque latitude.
LE_PAR_MOIS = {
    1: 6.5, 2: 7.5, 3: 9.0, 4: 12.8, 5: 13.9, 6: 13.9,
    7: 12.4, 8: 10.9, 9: 9.4, 10: 8.0, 11: 7.0, 12: 6.0,
}
LF_PAR_MOIS = {
    1: -1.6, 2: -1.6, 3: -1.6, 4: 0.9, 5: 3.8, 6: 5.8,
    7: 6.4, 8: 5.0, 9: 2.4, 10: 0.4, 11: -1.6, 12: -1.6,
}

# --- Classification du risque (Figure 3.2 du rapport) ---
NIVEAUX_RISQUE = [
    ('BAS', 0, 7),
    ('MODERE', 8, 16),
    ('HAUT', 17, 25),
    ('TRES_HAUT', 26, 31),
    ('EXTREME', 32, float('inf')),
]


def classifier_risque(fwi_valeur: float) -> str:
    """Retourne le niveau de risque (BAS/MODERE/HAUT/TRES_HAUT/EXTREME)."""
    for nom, mini, maxi in NIVEAUX_RISQUE:
        if mini <= fwi_valeur <= maxi:
            return nom
    return 'EXTREME'


def calculer_ffmc(ffmc_precedent: float, temperature: float, humidite: float,
                   vent: float = DEFAUT_VENT_KMH, pluie: float = DEFAUT_PLUIE_MM) -> float:
    """Calcule le FFMC du jour (équations 3.1 à 3.9)."""
    mt_1 = 147.2 * (101 - ffmc_precedent) / (59.5 + ffmc_precedent)

    if pluie > 0.5:
        pf = pluie - 0.5
        if mt_1 <= 150:
            mrt = mt_1 + 42.5 * pf * (
                math.exp(-1000 / (251 - mt_1)) - math.exp(-6.93 * pf)
            )
        else:
            mrt = (
                mt_1 + 42.5 * pf * (
                    math.exp(-1000 / (251 - mt_1)) - math.exp(-6.93 * pf)
                )
                + 0.0015 * (mt_1 - 150) ** 2 * pf ** 0.5
            )
        mt_1 = min(mrt, 250)

    ed = (
        0.942 * humidite ** 0.679
        + 11 * math.exp((humidite - 100) / 10)
        + 0.18 * (21.1 - temperature) * (1 - math.exp(-0.115 * humidite))
    )

    ew = (
        0.618 * humidite ** 0.753
        + 10 * math.exp((humidite - 100) / 10)
        + 0.18 * (21.1 - temperature) * (1 - math.exp(-0.115 * humidite))
    )

    if mt_1 > ed:
        kd = (
            0.424 * (1 - (humidite / 100) ** 1.7)
            + 0.0694 * math.sqrt(vent) * (1 - (humidite / 100) ** 8)
        )
        kd = kd * 0.581 * math.exp(0.0365 * temperature)
        m = ed + (mt_1 - ed) * 10 ** (-kd)
    elif mt_1 < ew:
        kw = (
            0.424 * (1 - ((100 - humidite) / 100) ** 1.7)
            + 0.0694 * math.sqrt(vent) * (1 - ((100 - humidite) / 100) ** 8)
        )
        kw = kw * 0.581 * math.exp(0.0365 * temperature)
        m = ew - (ew - mt_1) * 10 ** (-kw)
    else:
        m = mt_1

    ffmc = 59.5 * (250 - m) / (147.2 + m)
    return max(0.0, min(ffmc, 101.0))


def calculer_dmc(dmc_precedent: float, temperature: float, humidite: float,
                  mois: int, pluie: float = DEFAUT_PLUIE_MM) -> float:
    """Calcule le DMC du jour (équations 3.10 à 3.16)."""
    dmc_t1 = dmc_precedent

    if pluie > 1.5:
        pe = 0.92 * pluie - 1.27
        mt_1 = 20 + math.exp(5.6348 - dmc_t1 / 43.43)

        if dmc_t1 <= 33:
            b = 100 / (0.5 + 0.3 * dmc_t1)
        elif dmc_t1 <= 65:
            b = 14 - 1.3 * math.log(dmc_t1)
        else:
            b = 6.2 * math.log(dmc_t1) - 17.2

        mrt = mt_1 + (1000 * pe) / (48.77 + b * pe)
        dmc_rt = 244.72 - 43.43 * math.log(mrt - 20)
        dmc_t1 = max(0.0, dmc_rt)

    if temperature < -1.1:
        k = 0.0
    else:
        le = LE_PAR_MOIS.get(mois, 9.0)
        k = 1.894 * (temperature + 1.1) * (100 - humidite) * le * 1e-6

    return dmc_t1 + 100 * k


def calculer_dc(dc_precedent: float, temperature: float, mois: int,
                 pluie: float = DEFAUT_PLUIE_MM) -> float:
    """Calcule le DC du jour (équations 3.17 à 3.22)."""
    dc_t1 = dc_precedent

    if pluie > 2.8:
        pd = 0.83 * pluie - 1.27
        q_t1 = 800 * math.exp(-dc_t1 / 400)
        q_rt = q_t1 + 3.937 * pd
        dc_rt = 400 * math.log(800 / q_rt)
        dc_t1 = max(0.0, dc_rt)

    lf = LF_PAR_MOIS.get(mois, 0.0)
    if temperature < -2.8:
        v = 0.0
    else:
        v = 0.36 * (temperature + 2.8) + lf
    v = max(0.0, v)

    return dc_t1 + 0.5 * v


def calculer_isi(ffmc: float, vent: float = DEFAUT_VENT_KMH) -> float:
    """Calcule l'ISI (équations 3.23 à 3.26)."""
    f_u = math.exp(0.05039 * vent)
    m = 147.2 * (101 - ffmc) / (59.5 + ffmc)
    f_f = (91.9 * math.exp(-0.1386 * m)) * (1 + (m ** 5.31) / (4.93 * 10 ** 7))
    return 0.208 * f_u * f_f


def calculer_bui(dmc: float, dc: float) -> float:
    """Calcule le BUI (équations 3.27 et 3.28)."""
    if dmc == 0:
        return 0.0

    if dmc <= 0.4 * dc:
        bui = 0.8 * dmc * dc / (dmc + 0.4 * dc)
    else:
        bui = dmc - (1 - 0.8 * dc / (dmc + 0.4 * dc)) * (0.92 + (0.0114 * dmc) ** 1.7)

    return max(0.0, bui)


def calculer_fwi(isi: float, bui: float) -> float:
    """Calcule le FWI final (équations 3.29 à 3.31)."""
    if bui <= 80:
        f_d = 0.626 * bui ** 0.809 + 2
    else:
        f_d = 1000 / (25 + 108.64 * math.exp(-0.023 * bui))

    b = 0.1 * isi * f_d

    if b > 1:
        fwi = math.exp(2.72 * (0.434 * math.log(b)) ** 0.647)
    else:
        fwi = b

    return fwi


def calculer_fwi_complet(temperature: float, humidite: float, mois: int,
                          ffmc_precedent: float = FFMC_INITIAL,
                          dmc_precedent: float = DMC_INITIAL,
                          dc_precedent: float = DC_INITIAL,
                          vent: float = DEFAUT_VENT_KMH,
                          pluie: float = DEFAUT_PLUIE_MM) -> dict:
    """
    Calcule tous les composants du FWI à partir des mesures du jour et de
    l'état de la veille. Retourne un dictionnaire prêt à être sauvegardé.
    """
    ffmc = calculer_ffmc(ffmc_precedent, temperature, humidite, vent, pluie)
    dmc = calculer_dmc(dmc_precedent, temperature, humidite, mois, pluie)
    dc = calculer_dc(dc_precedent, temperature, mois, pluie)
    isi = calculer_isi(ffmc, vent)
    bui = calculer_bui(dmc, dc)
    fwi = calculer_fwi(isi, bui)
    niveau = classifier_risque(fwi)

    return {
        'ffmc': round(ffmc, 2),
        'dmc': round(dmc, 2),
        'dc': round(dc, 2),
        'isi': round(isi, 2),
        'bui': round(bui, 2),
        'fwi': round(fwi, 2),
        'niveau_risque': niveau,
    }