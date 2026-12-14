#include <WiFi.h>
#include <HTTPClient.h>
#include <DHT.h>
#include <SPI.h>
#include <MFRC522.h>
#include <time.h>
#include <ArduinoJson.h>

// ==============================
// CONFIGURATION
// ==============================
const char* ssid       = "MERCUSYS_112E";
const char* password   = "44288006";

// Assurez-vous que cette IP est correcte (vérifiez avec ipconfig)
const char* serverUrl  = "http://192.168.0.129:5000/data";

const char* ntpServer      = "pool.ntp.org";
const long  gmtOffset_sec  = 3600;   // UTC+1 (France)
const int   daylightOffset = 0;

// ==============================
// BROCHES
// ==============================
#define DHTPIN          27
#define DHTTYPE         DHT11
#define PIR_PIN         13
#define SS_PIN           5
#define RST_PIN         22
#define VENTILATION_PIN 26

// ==============================
// CAPTEURS
// ==============================
DHT dht(DHTPIN, DHTTYPE);
MFRC522 rfidReader(SS_PIN, RST_PIN);

// ==============================
// VARIABLES GLOBALES
// ==============================
float lastValidTemp = 22.0;
float lastValidHum  = 50.0;

String ventilationState = "OFF";
int peopleCount = 0;
float tempFuture = 0.0;

// ==============================
// SETUP
// ==============================
void setup() {
  Serial.begin(115200);
  delay(1000);

  Serial.println("\n\n=================================");
  Serial.println("🟢 SMART CLASSROOM ESP32 DEMARRAGE");
  Serial.println("=================================");

  // Initialisation DHT
  dht.begin();
  
  // Initialisation PIR et Ventilation
  pinMode(PIR_PIN, INPUT_PULLDOWN);
  pinMode(VENTILATION_PIN, OUTPUT);
  digitalWrite(VENTILATION_PIN, LOW);
  
  // Connexion WiFi
  connectWiFi();
  
  // Synchronisation NTP
  syncTime();
  
  // Initialisation RFID
  SPI.begin(18, 19, 23, SS_PIN);
  rfidReader.PCD_Init();
  
  Serial.println("\n✅ Tous les capteurs initialisés !\n");
}

// ==============================
// CONNEXION WIFI
// ==============================
void connectWiFi() {
  WiFi.begin(ssid, password);
  Serial.print("📡 Connexion WiFi");

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 30) {
    delay(500);
    Serial.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\n✅ WiFi connecté !");
    Serial.print("📡 IP: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("\n❌ Échec connexion WiFi !");
  }
}

// ==============================
// SYNCHRONISATION NTP
// ==============================
void syncTime() {
  configTime(gmtOffset_sec, daylightOffset, ntpServer);
  Serial.print("🕐 Synchronisation NTP");
  
  struct tm timeinfo;
  int attempts = 0;
  while (!getLocalTime(&timeinfo) && attempts < 10) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  
  if (attempts < 10) {
    char buf[20];
    strftime(buf, sizeof(buf), "%H:%M:%S", &timeinfo);
    Serial.print(" ✅ Heure synchro: ");
    Serial.println(buf);
  } else {
    Serial.println(" ⚠️ NTP non disponible, heure serveur utilisée");
  }
}

// ==============================
// OBTENIR L'HEURE FORMAT HH:MM
// ==============================
String getHeure() {
  struct tm timeinfo;
  if (!getLocalTime(&timeinfo)) {
    Serial.println("⚠️ NTP non synchro - retour 00:00");
    return "00:00";
  }
  char buf[6];
  strftime(buf, sizeof(buf), "%H:%M", &timeinfo);
  return String(buf);
}

// ==============================
// LECTURE DHT AVEC VALIDATION
// ==============================
void readDHT(float &temp, float &hum) {
  float t = dht.readTemperature();
  float h = dht.readHumidity();

  if (!isnan(t) && t > -10 && t < 60) {
    lastValidTemp = t;
    temp = t;
  } else {
    temp = lastValidTemp;
    Serial.println("⚠️ DHT Température invalide, dernière valeur valide utilisée");
  }
  
  if (!isnan(h) && h >= 0 && h <= 100) {
    lastValidHum = h;
    hum = h;
  } else {
    hum = lastValidHum;
    Serial.println("⚠️ DHT Humidité invalide, dernière valeur valide utilisée");
  }
  
  Serial.printf("🌡️ Lecture DHT: Temp=%.1f°C, Hum=%.1f%%\n", temp, hum);
}

// ==============================
// ENVOI AU SERVEUR
// ==============================
void sendData(float temp, float hum, int pirState, int rfidState) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("⚠️ WiFi déconnecté - tentative de reconnexion...");
    connectWiFi();
    if (WiFi.status() != WL_CONNECTED) return;
  }

  HTTPClient http;
  http.begin(serverUrl);
  http.addHeader("Content-Type", "application/json");

  String heure = getHeure();
  
  // Construction du JSON
  StaticJsonDocument<256> doc;
  doc["temperature"] = temp;
  doc["humidite"] = hum;
  doc["valeur_du_pir"] = pirState;
  doc["valeur_du_rfid"] = rfidState;
  doc["heure"] = heure;
  
  String jsonString;
  serializeJson(doc, jsonString);

  Serial.println("\n📤 ENVOI AU SERVEUR:");
  Serial.println(jsonString);

  int code = http.POST(jsonString);
  
  Serial.print("🌐 HTTP Code: ");
  Serial.println(code);

  if (code == 200) {
    String response = http.getString();
    Serial.print("📨 Réponse serveur: ");
    Serial.println(response);
    
    StaticJsonDocument<256> resDoc;
    deserializeJson(resDoc, response);
    
    if (resDoc.containsKey("temp_future")) {
      tempFuture = resDoc["temp_future"] | 0.0;
      Serial.printf("🔮 Température future: %.1f°C\n", tempFuture);
    }
    
    if (resDoc.containsKey("ventilation")) {
      ventilationState = resDoc["ventilation"].as<String>();
      Serial.printf("🌀 Ventilation: %s\n", ventilationState.c_str());
      digitalWrite(VENTILATION_PIN, ventilationState == "ON" ? HIGH : LOW);
    }
    
    if (resDoc.containsKey("personnes")) {
      peopleCount = resDoc["personnes"] | 0;
      Serial.printf("👥 Personnes présentes: %d\n", peopleCount);
    }
  } else {
    Serial.printf("❌ Erreur HTTP: %d\n", code);
    Serial.println(http.getString());
  }

  http.end();
}

// ==============================
// DÉTECTION RFID (10 secondes)
// ==============================
bool detectRFID() {
  Serial.println("\n🔍 PHASE RFID (10 secondes)");
  unsigned long start = millis();
  
  while (millis() - start < 10000) {
    int remaining = 10 - ((millis() - start) / 1000);
    Serial.printf("⏱️ RFID - temps restant: %d s\n", remaining);
    
    if (rfidReader.PICC_IsNewCardPresent() && rfidReader.PICC_ReadCardSerial()) {
      Serial.println("✅ Carte RFID détectée !");
      
      // Afficher l'UID de la carte
      Serial.print("🆔 UID: ");
      for (byte i = 0; i < rfidReader.uid.size; i++) {
        Serial.print(rfidReader.uid.uidByte[i] < 0x10 ? " 0" : " ");
        Serial.print(rfidReader.uid.uidByte[i], HEX);
      }
      Serial.println();
      
      rfidReader.PICC_HaltA();
      rfidReader.PCD_StopCrypto1();
      return true;
    }
    delay(1000);
  }
  
  Serial.println("❌ Aucune RFID détectée");
  return false;
}

// ==============================
// DÉTECTION PIR (10 secondes)
// ==============================
bool detectPIR() {
  Serial.println("\n🔍 PHASE PIR (10 secondes)");
  unsigned long start = millis();
  
  while (millis() - start < 10000) {
    int remaining = 10 - ((millis() - start) / 1000);
    Serial.printf("⏱️ PIR - temps restant: %d s\n", remaining);
    
    if (digitalRead(PIR_PIN)) {
      Serial.println("✅ Mouvement détecté par PIR !");
      return true;
    }
    delay(1000);
  }
  
  Serial.println("❌ Aucun mouvement détecté");
  return false;
}

// ==============================
// FONCTION POUR AFFICHER UNE LIGNE DE SÉPARATION
// ==============================
void printSeparator() {
  for (int i = 0; i < 50; i++) {
    Serial.print("=");
  }
  Serial.println();
}

// ==============================
// LOOP PRINCIPAL
// ==============================
void loop() {
  Serial.println("\n");
  printSeparator();
  Serial.println("🔄 NOUVEAU CYCLE DE MESURE");
  printSeparator();

  // 1. Détection RFID
  bool rfidFound = detectRFID();

  // 2. Détection PIR
  bool pirFound = detectPIR();

  // 3. Lecture DHT
  float temp, hum;
  readDHT(temp, hum);

  // 4. Envoi au serveur
  sendData(temp, hum, pirFound ? 1 : 0, rfidFound ? 1 : 0);

  // 5. Affichage résumé
  Serial.println("\n📊 RÉSUMÉ DU CYCLE:");
  Serial.printf("   🌡️ Température: %.1f°C\n", temp);
  Serial.printf("   💧 Humidité: %.1f%%\n", hum);
  Serial.printf("   🔮 Température future: %.1f°C\n", tempFuture);
  Serial.printf("   🌀 Ventilation: %s\n", ventilationState.c_str());
  Serial.printf("   👥 Personnes: %d\n", peopleCount);
  Serial.printf("   🆔 RFID détecté: %s\n", rfidFound ? "OUI" : "NON");
  Serial.printf("   🚶 PIR détecté: %s\n", pirFound ? "OUI" : "NON");

  // 6. Attente avant prochain cycle
  Serial.println("\n⏳ Attente 40 secondes...\n");
  delay(40000);
}