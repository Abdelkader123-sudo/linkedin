from flask import Flask, request, jsonify
import joblib
import pandas as pd
import firebase_admin
from firebase_admin import credentials, db, firestore
import os
from flask_cors import CORS
from datetime import datetime, timedelta
import traceback

app = Flask(__name__)
CORS(app)

# ==============================
# MODELE ML
# ==============================
base_dir = os.path.dirname(os.path.abspath(__file__))

model_path = os.path.join(base_dir, "ridge_model.pkl")
model = None

if not os.path.exists(model_path):
    print(f"⚠️ ATTENTION : Modèle introuvable : {model_path}")
    print("⚠️ Utilisation d'un mode dégradé avec prédictions simples")
else:
    try:
        model = joblib.load(model_path)
        print(f"✅ Modèle chargé — features : {list(model.feature_names_in_)}")
    except Exception as e:
        print(f"❌ Erreur chargement modèle : {e}")
        model = None

# ==============================
# FIREBASE
# ==============================
firebase_key_path = os.path.join(base_dir, "firebase-key.json")

if not os.path.exists(firebase_key_path):
    raise FileNotFoundError(f"ERREUR : Clé Firebase introuvable : {firebase_key_path}")

if not firebase_admin._apps:
    cred = credentials.Certificate(firebase_key_path)
    firebase_admin.initialize_app(cred, {
        'databaseURL': 'https://smartclassroomai-ae608-default-rtdb.firebaseio.com'
    })
    print("✅ Firebase initialisé")

rt_db = db.reference("smart_classroom")
compteur_ref = db.reference("compteur")
commandes_ref = db.reference("commandes")
config_ref = db.reference("config")
fs_db = firestore.client()

# ==============================
# FONCTION DE PRÉDICTION CORRIGÉE
# ==============================
def predict_future_temperature_simple(temperature, humidite, pir, rfid, current_hour_minutes):
    """
    Mode dégradé - prédiction simple basée sur la température actuelle
    """
    # Logique simple mais réaliste
    if temperature < 18:
        return round(temperature + 1.2, 1)  # Va monter
    elif temperature > 28:
        return round(temperature - 0.8, 1)  # Va baisser
    elif pir == 1 or rfid == 1:
        return round(temperature + 0.5, 1)  # Présence humaine = légère hausse
    else:
        return round(temperature + 0.2, 1)  # Tendance légère

def predict_future_temperature(temperature, humidite, pir, rfid, heure):
    """
    Prédit la température future.
    Retourne une valeur calculée même si le modèle est absent.
    """
    # Parser l'heure
    try:
        if ":" not in heure or heure == "00:00":
            now = datetime.now()
            minutes = now.hour * 60 + now.minute
            print(f"⚠️ Heure ESP32 invalide '{heure}' → heure serveur: {now.strftime('%H:%M')}")
        else:
            # L'heure peut être au format "HH:MM" ou "HH:MM:SS"
            if len(heure) > 5:
                heure = heure[:5]
            time_parsed = pd.to_datetime(heure, format="%H:%M")
            minutes = time_parsed.hour * 60 + time_parsed.minute
    except Exception as e:
        print(f"⚠️ Erreur parsing heure: {e}")
        minutes = datetime.now().hour * 60 + datetime.now().minute

    # Si le modèle existe, essayer de l'utiliser
    if model is not None:
        try:
            features = list(model.feature_names_in_)
            values = {}
            
            for f in features:
                fl = f.lower()
                if "temp" in fl:
                    values[f] = temperature
                elif "hum" in fl:
                    values[f] = humidite
                elif "pir" in fl or "motion" in fl:
                    values[f] = pir
                elif "rfid" in fl or "card" in fl:
                    values[f] = rfid
                elif "min" in fl or "heure" in fl or "time" in fl:
                    values[f] = minutes
                else:
                    values[f] = 0
                    print(f"⚠️ Feature inconnue '{f}' → 0")
            
            df = pd.DataFrame([values])
            prediction = float(model.predict(df)[0])
            print(f"✅ Prédiction modèle: {prediction:.1f}°C")
            return round(prediction, 1)
            
        except Exception as e:
            print(f"❌ Erreur prédiction modèle: {e}")
            print(traceback.format_exc())
            # Fallback au mode dégradé
            return predict_future_temperature_simple(temperature, humidite, pir, rfid, minutes)
    
    # Mode dégradé
    prediction = predict_future_temperature_simple(temperature, humidite, pir, rfid, minutes)
    print(f"📊 Prédiction simple: {prediction:.1f}°C (T={temperature}°C, H={humidite}%, PIR={pir}, RFID={rfid})")
    return prediction

# ==============================
# CONFIGURATION
# ==============================
def get_config():
    try:
        config = config_ref.get()
        if config is None:
            config = {
                "temp_seuil_haut": 28.0,
                "temp_seuil_bas": 18.0,
                "updated_at": datetime.now().isoformat()
            }
            config_ref.set(config)
        return config
    except Exception as e:
        print(f"Erreur lecture config: {e}")
        return {"temp_seuil_haut": 28.0, "temp_seuil_bas": 18.0}

def check_manual_timer():
    try:
        end_time = commandes_ref.child("manual_timer_end").get()
        if end_time and end_time > 0 and datetime.now().timestamp() * 1000 >= end_time:
            commandes_ref.child("mode_auto").set(True)
            commandes_ref.child("manual_timer_end").set(0)
            commandes_ref.child("retour_si_froid").set(False)
            print("✅ Fin du timer manuel - Retour mode auto")
            return True
        return False
    except Exception as e:
        print(f"Erreur check timer: {e}")
        return False

def update_ventilation_auto(temp_future):
    try:
        config = get_config()
        SEUIL_HAUT = config.get("temp_seuil_haut", 28.0)

        check_manual_timer()
        mode_auto = commandes_ref.child("mode_auto").get()

        if mode_auto is False:
            # Mode manuel actif
            retour_si_froid = commandes_ref.child("retour_si_froid").get()
            if retour_si_froid and temp_future is not None:
                if temp_future < SEUIL_HAUT:
                    commandes_ref.child("mode_auto").set(True)
                    commandes_ref.child("ventilation").set("OFF")
                    commandes_ref.child("retour_si_froid").set(False)
                    commandes_ref.child("manual_timer_end").set(0)
                    return "OFF"
            return commandes_ref.child("ventilation").get() or "OFF"

        if temp_future is None:
            return commandes_ref.child("ventilation").get() or "OFF"

        new_state = "ON" if temp_future >= SEUIL_HAUT else "OFF"
        print(f"🌀 Mode Auto - Ventilation {new_state} : future={temp_future}°C, seuil={SEUIL_HAUT}°C")

        current = commandes_ref.child("ventilation").get()
        if new_state != current:
            commandes_ref.child("ventilation").set(new_state)

        return new_state
    except Exception as e:
        print(f"Erreur ventilation auto: {e}")
        return "OFF"

# ==============================
# ROUTES API
# ==============================
@app.route("/data", methods=["POST"])
def receive_data():
    try:
        data = request.get_json()
        print(f"\n📥 Données reçues : {data}")

        # Lecture avec gestion des noms de champs différents
        temperature = float(data.get("temperature", data.get("temp", 22.0)))
        humidite = float(data.get("humidite", data.get("hum", 50.0)))
        
        # Gère les deux noms possibles (valeur_du_pir / pir)
        pir = int(data.get("valeur_du_pir", data.get("pir", 0)))
        rfid = int(data.get("valeur_du_rfid", data.get("rfid", 0)))
        heure = data.get("heure", datetime.now().strftime("%H:%M"))

        # Si l'heure est 00:00 (NTP non synchro), utiliser l'heure serveur
        if heure == "00:00" or not heure:
            heure = datetime.now().strftime("%H:%M")
            print(f"⚠️ Heure ESP32 invalide → heure serveur : {heure}")

        # Prédiction température future
        temp_future = predict_future_temperature(temperature, humidite, pir, rfid, heure)
        
        # Contrôle ventilation
        ventilation = update_ventilation_auto(temp_future)

        # Mise à jour compteur personnes
        personnes = compteur_ref.child("personnes").get() or 0
        if rfid == 1:
            personnes += 1
            compteur_ref.child("personnes").set(personnes)
            print(f"👥 Nouvelle personne détectée → total: {personnes}")

        # Sauvegarde dans Realtime Database
        rt_db.push({
            "temperature": round(temperature, 1),
            "humidite": round(humidite, 1),
            "valeur_du_pir": pir,
            "valeur_du_rfid": rfid,
            "heure": heure,
            "temp_future": temp_future,
            "ventilation": ventilation,
            "personnes": personnes,
            "timestamp": int(datetime.now().timestamp() * 1000)
        })

        # Sauvegarde dans Firestore (historique)
        date_aujourdhui = datetime.now().strftime("%Y-%m-%d")
        hist_ref = fs_db.collection("historique").document(date_aujourdhui)
        doc = hist_ref.get()
        
        if doc.exists:
            old = doc.to_dict()
            hist_ref.update({
                "tempMax": max(old.get("tempMax", temperature), temperature),
                "tempMin": min(old.get("tempMin", temperature), temperature),
                "humMax": max(old.get("humMax", humidite), humidite),
                "humMin": min(old.get("humMin", humidite), humidite),
                "peopleMax": max(old.get("peopleMax", personnes), personnes),
                "recordCount": old.get("recordCount", 0) + 1,
                "lastUpdate": firestore.SERVER_TIMESTAMP
            })
        else:
            hist_ref.set({
                "date": date_aujourdhui,
                "tempMax": temperature,
                "tempMin": temperature,
                "humMax": humidite,
                "humMin": humidite,
                "peopleMax": personnes,
                "recordCount": 1,
                "lastUpdate": firestore.SERVER_TIMESTAMP
            })

        response = {
            "temp_future": temp_future,
            "ventilation": ventilation,
            "personnes": personnes
        }
        
        print(f"📤 Réponse envoyée : T_future={temp_future}°C, Vent={ventilation}, Personnes={personnes}")
        print(f"🌡️ Température: {temperature}°C, Humidité: {humidite}%")
        return jsonify(response)

    except Exception as e:
        print(f"❌ ERREUR /data : {e}")
        traceback.print_exc()
        return jsonify({"error": str(e)}), 500

@app.route("/command", methods=["GET"])
def get_command():
    try:
        ventilation = commandes_ref.child("ventilation").get()
        mode_auto = commandes_ref.child("mode_auto").get()
        return jsonify({
            "ventilation": ventilation or "OFF",
            "mode_auto": mode_auto if mode_auto is not None else True
        })
    except Exception as e:
        return jsonify({"ventilation": "OFF", "mode_auto": True}), 500

@app.route("/ventilation", methods=["POST"])
def control_ventilation():
    try:
        data = request.get_json()
        state = data.get("state")
        mode_auto = data.get("mode_auto")
        duration = data.get("duration")
        retour_si_froid = data.get("retour_si_froid", False)

        if mode_auto is True:
            commandes_ref.child("mode_auto").set(True)
            commandes_ref.child("manual_timer_end").set(0)
            commandes_ref.child("retour_si_froid").set(False)
            return jsonify({"mode_auto": True, "ventilation": commandes_ref.child("ventilation").get() or "OFF"})

        if state in ["ON", "OFF"]:
            commandes_ref.child("ventilation").set(state)
            commandes_ref.child("mode_auto").set(False)
            commandes_ref.child("retour_si_froid").set(bool(retour_si_froid))

            if duration and duration > 0:
                end_time = int((datetime.now() + timedelta(minutes=duration)).timestamp() * 1000)
                commandes_ref.child("manual_timer_end").set(end_time)
                print(f"⏱️ Timer manuel: {duration} min, fin à {datetime.fromtimestamp(end_time/1000)}")
            else:
                commandes_ref.child("manual_timer_end").set(0)

            return jsonify({"ventilation": state, "mode_auto": False})

        return jsonify({"error": "Paramètre invalide"}), 400
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/config", methods=["GET"])
def get_config_api():
    try:
        config = get_config()
        return jsonify({
            "temp_seuil_haut": config.get("temp_seuil_haut", 28.0),
            "temp_seuil_bas": config.get("temp_seuil_bas", 18.0)
        })
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/config", methods=["POST"])
def update_config_api():
    try:
        data = request.get_json()
        updates = {}

        if "temp_seuil_haut" in data:
            value = float(data["temp_seuil_haut"])
            if 15 <= value <= 40:
                updates["temp_seuil_haut"] = value
            else:
                return jsonify({"error": "Le seuil haut doit être entre 15°C et 40°C"}), 400

        if "temp_seuil_bas" in data:
            value = float(data["temp_seuil_bas"])
            if 10 <= value <= 25:
                updates["temp_seuil_bas"] = value
            else:
                return jsonify({"error": "Le seuil bas doit être entre 10°C et 25°C"}), 400

        if updates:
            nouveau_haut = updates.get("temp_seuil_haut", get_config().get("temp_seuil_haut", 28))
            nouveau_bas = updates.get("temp_seuil_bas", get_config().get("temp_seuil_bas", 18))

            if nouveau_bas >= nouveau_haut:
                return jsonify({"error": "Le seuil bas doit être inférieur au seuil haut"}), 400

            updates["updated_at"] = datetime.now().isoformat()
            config_ref.update(updates)
            
            print(f"✅ Configuration mise à jour: seuil haut={nouveau_haut}°C, seuil bas={nouveau_bas}°C")
            return jsonify({"success": True, "config": get_config()})

        return jsonify({"error": "Aucune mise à jour"}), 400
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/config/reset", methods=["POST"])
def reset_config_api():
    try:
        default_config = {
            "temp_seuil_haut": 28.0,
            "temp_seuil_bas": 18.0,
            "updated_at": datetime.now().isoformat()
        }
        config_ref.set(default_config)
        print("✅ Configuration réinitialisée aux valeurs par défaut")
        return jsonify({"success": True, "config": default_config})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/debug/model", methods=["GET"])
def debug_model():
    """Route de diagnostic du modèle ML"""
    if model is None:
        return jsonify({
            "status": "fallback", 
            "message": "Modèle non chargé, utilisation du mode dégradé",
            "prediction_mode": "simple"
        })
    return jsonify({
        "status": "ok",
        "features": list(model.feature_names_in_),
        "type": str(type(model).__name__),
        "prediction_mode": "ML_model"
    })

@app.route("/debug/last", methods=["GET"])
def get_last_data():
    """Récupère la dernière donnée pour débogage"""
    try:
        last = rt_db.order_by_key().limit_to_last(1).get()
        if last:
            return jsonify(list(last.values())[0])
        return jsonify({"message": "Aucune donnée"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "ok",
        "model": "loaded" if model else "fallback_mode",
        "time": datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    })

if __name__ == "__main__":
    print("\n" + "="*50)
    print("🚀 SMART CLASSROOM SERVER STARTING")
    print(f"📁 Dossier: {base_dir}")
    print(f"🤖 Modèle ML: {'Chargé' if model else 'Mode dégradé'}")
    print(f"🔥 Firebase: Initialisé")
    print("="*50 + "\n")
    app.run(host="0.0.0.0", port=5000, debug=True)