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
const char* ssid       = "Infinix HOT 60i 5G";
const char* password   = "123456789";
const char* serverUrl  = "http://172.19.175.109:5000/data";
const char* commandUrl = "http://172.19.175.109:5000/get_command";

const char* ntpServer      = "pool.ntp.org";
const long  gmtOffset_sec  = 3600;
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
DHT     dht(DHTPIN, DHTTYPE);
MFRC522 rfidReader(SS_PIN, RST_PIN);

// ==============================
// VARIABLES
// ==============================
unsigned long lastSendTime    = 0;
unsigned long lastCommandTime = 0;
const unsigned long SEND_INTERVAL    = 60000;
const unsigned long COMMAND_INTERVAL = 30000;

float  lastValidTemp    = 22.0;
float  lastValidHum     = 50.0;
String ventilationState = "OFF";
int    peopleCount      = 0;
float  tempFuture       = 0.0;

// ==============================
// SETUP
// ==============================
void setup() {
  Serial.begin(115200);
  delay(500);

  dht.begin();
  pinMode(PIR_PIN, INPUT_PULLDOWN);
  pinMode(VENTILATION_PIN, OUTPUT);
  digitalWrite(VENTILATION_PIN, LOW);

  SPI.begin();
  rfidReader.PCD_Init();

  connectWiFi();
  syncTime();

  Serial.println("--------------------------------------------------");
  Serial.println("  SMART CLASSROOM - pret, envoi toutes les 60s");
  Serial.println("--------------------------------------------------");
}

// ==============================
// CONNEXION WIFI
// ==============================
void connectWiFi() {
  Serial.print("WiFi : connexion");
  WiFi.begin(ssid, password);
  int i = 0;
  while (WiFi.status() != WL_CONNECTED && i < 30) {
    delay(500);
    Serial.print(".");
    i++;
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println(" OK  IP: " + WiFi.localIP().toString());
  } else {
    Serial.println(" ECHEC");
  }
}

// ==============================
// SYNCHRONISATION NTP
// ==============================
void syncTime() {
  configTime(gmtOffset_sec, daylightOffset, ntpServer);
  struct tm t;
  int i = 0;
  while (!getLocalTime(&t) && i < 15) { delay(1000); i++; }
  if (i < 15) {
    char buf[9];
    strftime(buf, sizeof(buf), "%H:%M:%S", &t);
    Serial.print("NTP  : OK  heure = ");
    Serial.println(buf);
  } else {
    Serial.println("NTP  : ECHEC");
  }
}

// ==============================
// HEURE ACTUELLE
// ==============================
String getHeure() {
  struct tm t;
  if (!getLocalTime(&t)) return "00:00";
  char buf[6];
  strftime(buf, sizeof(buf), "%H:%M", &t);
  return String(buf);
}

// ==============================
// LECTURE DHT11
// ==============================
void readDHT(float &temp, float &hum) {
  float t = dht.readTemperature();
  float h = dht.readHumidity();
  temp = (isnan(t) || t <= 0 || t > 60) ? lastValidTemp : (lastValidTemp = t);
  hum  = (isnan(h) || h <= 0 || h > 100) ? lastValidHum  : (lastValidHum  = h);
}

// ==============================
// LECTURE PIR  - une seule fois par cycle
// Retourne 1 si mouvement detecte, sinon 0
// ==============================
int readPIR() {
  return (digitalRead(PIR_PIN) == HIGH) ? 1 : 0;
}

// ==============================
// LECTURE RFID - une seule fois par cycle
// Retourne 1 si carte presente, sinon 0
// ==============================
int readRFID() {
  if (!rfidReader.PICC_IsNewCardPresent()) return 0;
  if (!rfidReader.PICC_ReadCardSerial())   return 0;
  rfidReader.PICC_HaltA();
  rfidReader.PCD_StopCrypto1();
  return 1;
}

// ==============================
// COMMANDE VENTILATION (Flask)
// ==============================
void checkVentilation() {
  if (WiFi.status() != WL_CONNECTED) return;
  HTTPClient http;
  http.begin(commandUrl);
  http.setTimeout(5000);
  if (http.GET() == 200) {
    StaticJsonDocument<128> doc;
    deserializeJson(doc, http.getString());
    String v = doc["ventilation"] | "OFF";
    ventilationState = v;
    digitalWrite(VENTILATION_PIN, v == "ON" ? HIGH : LOW);
  }
  http.end();
}

// ==============================
// ENVOI AU SERVEUR
// ==============================
void sendData(float temp, float hum, int pir, int rfid, String heure) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("ENVOI : WiFi deconnecte, abandon");
    return;
  }

  String json = "{";
  json += "\"temperature\":"    + String(temp, 1) + ",";
  json += "\"humidite\":"       + String(hum,  1) + ",";
  json += "\"valeur_du_pir\":"  + String(pir)     + ",";
  json += "\"valeur_du_rfid\":" + String(rfid)    + ",";
  json += "\"heure\":\""        + heure + "\"";
  json += "}";

  HTTPClient http;
  http.begin(serverUrl);
  http.addHeader("Content-Type", "application/json");
  http.setTimeout(10000);
  int code = http.POST(json);

  if (code == 200) {
    StaticJsonDocument<256> doc;
    deserializeJson(doc, http.getString());
    if (doc.containsKey("temp_future"))  tempFuture      = doc["temp_future"];
    if (doc.containsKey("ventilation"))  ventilationState = doc["ventilation"].as<String>();
    if (doc.containsKey("personnes"))    peopleCount     = doc["personnes"];
    digitalWrite(VENTILATION_PIN, ventilationState == "ON" ? HIGH : LOW);
  } else {
    Serial.println("ENVOI : erreur HTTP " + String(code));
  }

  http.end();
}

// ==============================
// AFFICHAGE MONITEUR SERIE
// ==============================
void printStatus(float temp, float hum, int pir, int rfid, String heure) {
  String tempStatus = (temp > 28.0) ? "ELEVEE" : (temp < 18.0) ? "BASSE" : "NORMALE";
  String humStatus  = (hum  > 70.0) ? "EXCESSIVE" : (hum < 30.0) ? "SECHE" : "NORMALE";

  Serial.println("==================================================");
  Serial.println("  Heure        : " + heure);
  Serial.println("  Temperature  : " + String(temp, 1) + " C  -> " + tempStatus);
  Serial.println("  Humidite     : " + String(hum,  1) + " %  -> " + humStatus);
  Serial.println("  PIR          : " + String(pir)  + (pir  ? "  (mouvement detecte)"  : "  (aucun mouvement)"));
  Serial.println("  RFID         : " + String(rfid) + (rfid ? "  (carte detectee)"     : "  (aucune carte)"));
  Serial.println("  Ventilation  : " + ventilationState);
  Serial.println("  Personnes    : " + String(peopleCount));
  Serial.println("  Temp. future : " + String(tempFuture, 1) + " C");
  Serial.println("==================================================");
}

// ==============================
// LOOP
// ==============================
void loop() {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("WiFi : deconnecte, reconnexion...");
    connectWiFi();
    delay(5000);
    return;
  }

  // Commande ventilation toutes les 30s
  if (millis() - lastCommandTime >= COMMAND_INTERVAL) {
    checkVentilation();
    lastCommandTime = millis();
  }

  // Cycle principal toutes les 60s
  if (millis() - lastSendTime >= SEND_INTERVAL) {

    float temp, hum;
    readDHT(temp, hum);

    int pir  = readPIR();   // lu une seule fois ici
    int rfid = readRFID();  // lu une seule fois ici

    String heure = getHeure();

    sendData(temp, hum, pir, rfid, heure);
    printStatus(temp, hum, pir, rfid, heure);

    lastSendTime = millis();
  }

  delay(100);
}
