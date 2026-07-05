#include <WiFi.h>
#include <Firebase_ESP_Client.h>
#include "addons/TokenHelper.h"
#include "addons/RTDBHelper.h"
#include "credentials.h"  // ⚠️ Buat file ini dari credentials.example.h (tidak di-commit)

// ==========================================
// KONFIGURASI WIFI & FIREBASE
// ==========================================
// WiFi SSID, WiFi Password, dan DATABASE_URL dibaca dari credentials.h
// Salin credentials.example.h → credentials.h dan isi nilai Anda.
// Lihat README.md untuk panduan lengkap.

// Define Firebase Data object
FirebaseData fbdo;
FirebaseData fbdoStream;    // Stream untuk /pumps (manual control)
FirebaseData fbdoConfig;    // Stream untuk /autoConfig (sistem cerdas)
FirebaseAuth auth;
FirebaseConfig config;

// ==========================================
// PIN MAPPING & HARDWARE
// ==========================================
#define RELAY_ON  LOW
#define RELAY_OFF HIGH

const int PIN_PUMP_CIRCULATION = 27; // Channel 1: Pompa Sirkulasi AC 220V
const int PIN_PUMP_NUTRIENT    = 26; // Channel 2: Pompa Peristaltik Nutrisi (EC)
const int PIN_SENSOR_TDS       = 34; // Sensor TDS/EC (Analog Input)

// ==========================================
// STATE MANUAL CONTROL
// ==========================================
bool stateCirculation = false;
bool stateNutrient    = false;

// Timer upload sensor berkala
unsigned long sendDataPrevMillis = 0;
const long    sendDataInterval   = 5000; // 5 detik

// Timer pompa nutrisi manual
unsigned long nutrientPumpTimer    = 0;
bool          isNutrientPumping    = false;
unsigned long nutrientPumpDuration = 0;

// ==========================================
// AUTO-DOSING STATE MACHINE
// Hanya untuk EC/Nutrisi — pH masih simulasi, belum ada pompa pH
// ==========================================
enum AutoDosingState {
  AUTO_IDLE,
  AUTO_DOSING_NUTRIENT,
  AUTO_WAITING,
  AUTO_RECHECK
};

AutoDosingState autoState = AUTO_IDLE;

// ─── Konfigurasi (dibaca dari Firebase /autoConfig) ───
bool  autoEnabled       = false;
float ecMin             = 1.2;   // EC minimum optimal (mS/cm)
float ecMax             = 2.0;   // EC maksimum optimal (mS/cm)
float phMin             = 5.5;   // pH minimum (monitor saja, belum ada aksi)
float phMax             = 6.5;   // pH maksimum (monitor saja)
int   nutrientDoseSec   = 5;     // Durasi pompa nutrisi per dosis (detik)
int   nutrientWaitMin   = 5;     // Jeda setelah dosis (menit pengadukan)
int   maxRetries        = 3;     // Batas coba ulang berturut-turut
int   retryCount        = 0;     // Counter retry saat ini

// Timer state machine
unsigned long autoTimer        = 0;
unsigned long autoWaitDuration = 0; // ms

// Cache nilai sensor terakhir
float lastPh         = 5.9;
float lastEc         = 1.6;
float lastTemp       = 24.5;
int   lastWaterLevel = 78;

// ==========================================
// SETUP
// ==========================================
void setup() {
  Serial.begin(115200);
  delay(100);

  // Setup Pin
  pinMode(PIN_PUMP_CIRCULATION, OUTPUT);
  pinMode(PIN_PUMP_NUTRIENT,    OUTPUT);
  pinMode(PIN_SENSOR_TDS,       INPUT);

  // Matikan semua relay saat start (Active Low)
  digitalWrite(PIN_PUMP_CIRCULATION, RELAY_OFF);
  digitalWrite(PIN_PUMP_NUTRIENT,    RELAY_OFF);

  // Koneksi WiFi
  Serial.println();
  Serial.print("Menghubungkan ke WiFi: ");
  Serial.println(WIFI_SSID);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi Terhubung! IP: " + WiFi.localIP().toString());

  // Konfigurasi Firebase
  config.database_url          = DATABASE_URL;
  config.signer.test_mode      = true;
  config.token_status_callback = tokenStatusCallback;
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // Stream 1: /pumps (kontrol manual dari app/web)
  if (Firebase.RTDB.beginStream(&fbdoStream, "/pumps")) {
    Serial.println("[STREAM] Mendengarkan /pumps...");
    Firebase.RTDB.setStreamCallback(&fbdoStream, streamPumpsCallback, streamTimeoutCallback);
  } else {
    Serial.println("[STREAM ERR] /pumps: " + fbdoStream.errorReason());
  }

  // Stream 2: /autoConfig (parameter sistem cerdas dari app/web)
  if (Firebase.RTDB.beginStream(&fbdoConfig, "/autoConfig")) {
    Serial.println("[STREAM] Mendengarkan /autoConfig...");
    Firebase.RTDB.setStreamCallback(&fbdoConfig, streamAutoConfigCallback, streamTimeoutCallback);
  } else {
    Serial.println("[STREAM ERR] /autoConfig: " + fbdoConfig.errorReason());
  }

  // Inisialisasi node Firebase jika belum ada
  initFirebaseNodes();
  Serial.println("[SISTEM] Siap. Auto-dosing: " + String(autoEnabled ? "AKTIF" : "NONAKTIF"));
}

// ==========================================
// MAIN LOOP
// ==========================================
void loop() {
  // ─── Upload Sensor Berkala ───
  if (Firebase.ready() &&
      (millis() - sendDataPrevMillis > sendDataInterval || sendDataPrevMillis == 0)) {
    sendDataPrevMillis = millis();
    readAndSendSensors();
  }

  // ─── Timer Pompa Nutrisi Manual ───
  if (isNutrientPumping) {
    if (millis() - nutrientPumpTimer >= nutrientPumpDuration) {
      isNutrientPumping = false;
      stateNutrient     = false;
      digitalWrite(PIN_PUMP_NUTRIENT, RELAY_OFF);
      Serial.println("[MANUAL] Pompa Nutrisi MATI (dosis manual selesai)");
      if (Firebase.ready()) {
        Firebase.RTDB.setBool(&fbdo, "/pumps/nutrient", false);
      }
    }
  }

  // ─── Auto-Dosing State Machine ───
  if (Firebase.ready() && autoEnabled) {
    runAutoDosingLogic();
  }
}

// ==========================================
// AUTO-DOSING STATE MACHINE
// ==========================================
void runAutoDosingLogic() {
  switch (autoState) {

    // ─── IDLE: cek apakah perlu dosis ───
    case AUTO_IDLE: {
      if (lastEc < ecMin) {
        // EC terlalu rendah → dosis nutrisi
        String msg = "EC rendah (" + String(lastEc, 2) + " < " + String(ecMin, 2) +
                     " mS/cm), dosis nutrisi " + String(nutrientDoseSec) + " detik";
        Serial.println("[AUTO] " + msg);
        writeAutoLog(msg);
        writeAutoState("DOSING", msg, retryCount);

        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_ON);
        stateNutrient    = true;
        autoTimer        = millis();
        autoWaitDuration = (unsigned long)nutrientDoseSec * 1000UL;
        autoState        = AUTO_DOSING_NUTRIENT;

      } else if (lastEc > ecMax) {
        // EC terlalu tinggi → tidak ada pompa pengencer, hanya alert
        String msg = "EC tinggi (" + String(lastEc, 2) + " > " + String(ecMax, 2) +
                     " mS/cm) — tambahkan air ke reservoir secara manual";
        Serial.println("[AUTO] " + msg);
        writeAutoLog(msg);
        writeAutoState("IDLE", msg, 0);

      } else {
        // EC OK — cek pH (monitoring saja, belum ada aksi)
        if (lastPh < phMin || lastPh > phMax) {
          String phStatus = lastPh < phMin ? "rendah" : "tinggi";
          String msg = "pH " + phStatus + " (" + String(lastPh, 2) + ") — monitoring saja (belum ada pompa pH)";
          // Hanya log jika state sebelumnya belum di-log (hindari spam)
          // Tulis ke autoState saja
          writeAutoState("IDLE", msg, 0);
        }
      }
      break;
    }

    // ─── DOSING: tunggu pompa selesai ───
    case AUTO_DOSING_NUTRIENT: {
      if (millis() - autoTimer >= autoWaitDuration) {
        // Pompa selesai, matikan
        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_OFF);
        stateNutrient = false;

        String msg = "Dosis nutrisi selesai (" + String(nutrientDoseSec) + " detik). " +
                     "Menunggu " + String(nutrientWaitMin) + " menit untuk pengadukan...";
        Serial.println("[AUTO] " + msg);
        writeAutoState("WAITING", msg, retryCount);

        autoTimer        = millis();
        autoWaitDuration = (unsigned long)nutrientWaitMin * 60UL * 1000UL;
        autoState        = AUTO_WAITING;
      }
      break;
    }

    // ─── WAITING: jeda pengadukan ───
    case AUTO_WAITING: {
      if (millis() - autoTimer >= autoWaitDuration) {
        Serial.println("[AUTO] Jeda selesai, memeriksa ulang sensor...");
        writeAutoState("RECHECK", "Memeriksa ulang nilai EC...", retryCount);
        autoState = AUTO_RECHECK;
      }
      break;
    }

    // ─── RECHECK: evaluasi apakah perlu dosis lagi ───
    case AUTO_RECHECK: {
      if (lastEc >= ecMin && lastEc <= ecMax) {
        // EC sudah dalam range
        String msg = "EC kembali optimal (" + String(lastEc, 2) + " mS/cm). Sistem kembali ke standby.";
        Serial.println("[AUTO] " + msg);
        writeAutoLog(msg);
        writeAutoState("IDLE", msg, 0);
        retryCount = 0;
        autoState  = AUTO_IDLE;
      } else {
        retryCount++;
        if (retryCount >= maxRetries) {
          String msg = "Batas retry (" + String(maxRetries) + "x) tercapai! EC=" +
                       String(lastEc, 2) + " mS/cm. Periksa nutrisi secara manual!";
          Serial.println("[AUTO] " + msg);
          writeAutoLog(msg);
          writeAutoState("IDLE", msg, retryCount);
          retryCount = 0;
          autoState  = AUTO_IDLE;
        } else {
          String msg = "EC masih " + String(lastEc, 2) + " mS/cm (retry " +
                       String(retryCount) + "/" + String(maxRetries) + "), dosis ulang...";
          Serial.println("[AUTO] " + msg);
          writeAutoLog(msg);
          autoState = AUTO_IDLE; // Kembali ke IDLE → langsung masuk DOSING lagi
        }
      }
      break;
    }
  }
}

// ==========================================
// BACA SENSOR & UPLOAD KE FIREBASE
// ==========================================
void readAndSendSensors() {
  // Baca sensor TDS nyata
  int   rawTDS  = analogRead(PIN_SENSOR_TDS);
  float ecValue = (rawTDS / 4095.0) * 3.0;
  if (ecValue < 0.1) ecValue = 1.6; // fallback jika sensor tidak terpasang

  // Simulasi sensor yang belum ada hardware-nya
  float phValue   = 5.9 + ((float)random(-15, 15) / 100.0);
  float tempValue = 24.5 + ((float)random(-10, 10) / 100.0);
  int   waterLvl  = 78 + random(-2, 2);

  // Update cache
  lastEc         = ecValue;
  lastPh         = phValue;
  lastTemp       = tempValue;
  lastWaterLevel = waterLvl;

  // Kirim ke Firebase /sensors
  FirebaseJson json;
  json.set("ec",         ecValue);
  json.set("ph",         phValue);
  json.set("temp",       tempValue);
  json.set("waterLevel", waterLvl);

  Serial.printf("[SENSOR] EC=%.2f mS/cm  pH=%.2f  Temp=%.1f°C  WL=%d%%\n",
                ecValue, phValue, tempValue, waterLvl);

  if (Firebase.RTDB.setJSON(&fbdo, "/sensors", &json)) {
    Serial.println("[SENSOR] Upload OK");
  } else {
    Serial.println("[SENSOR] Upload GAGAL: " + fbdo.errorReason());
  }
}

// ==========================================
// TULIS STATUS MESIN KE /autoState
// ==========================================
void writeAutoState(String status, String lastAction, int retry) {
  if (!Firebase.ready()) return;
  FirebaseJson sj;
  sj.set("status",         status);
  sj.set("lastAction",     lastAction);
  sj.set("lastActionTime", (int)(millis() / 1000));
  sj.set("retryCount",     retry);
  sj.set("sensorEc",       lastEc);
  sj.set("sensorPh",       lastPh);
  Firebase.RTDB.setJSON(&fbdo, "/autoState", &sj);
}

// ==========================================
// TULIS LOG AKTIVITAS KE /autoLog (push)
// ==========================================
void writeAutoLog(String message) {
  if (!Firebase.ready()) return;
  FirebaseJson lj;
  lj.set("msg",  message);
  lj.set("time", (int)(millis() / 1000));
  lj.set("ec",   lastEc);
  lj.set("ph",   lastPh);
  Firebase.RTDB.pushJSON(&fbdo, "/autoLog", &lj);
  Serial.println("[LOG] " + message);
}

// ==========================================
// INISIALISASI NODE FIREBASE (jika belum ada)
// ==========================================
void initFirebaseNodes() {
  if (!Firebase.ready()) return;

  // Cek apakah autoConfig sudah ada
  bool configExists = Firebase.RTDB.get(&fbdo, "/autoConfig/enabled");

  if (!configExists || fbdo.dataType() == "null") {
    // Tulis default autoConfig
    FirebaseJson cfg;
    cfg.set("enabled",        false);
    cfg.set("ec/min",         1.2);
    cfg.set("ec/max",         2.0);
    cfg.set("ec/doseSec",     5);
    cfg.set("ec/waitMin",     5);
    cfg.set("ph/min",         5.5);
    cfg.set("ph/max",         6.5);
    cfg.set("maxRetries",     3);
    Firebase.RTDB.setJSON(&fbdo, "/autoConfig", &cfg);
    Serial.println("[INIT] Default autoConfig ditulis ke Firebase.");
  } else {
    // Baca config yang sudah ada
    loadAutoConfig();
  }

  // Inisialisasi autoState
  writeAutoState("IDLE", "ESP32 menyala, sistem siap", 0);
}

// ==========================================
// BACA CONFIG DARI FIREBASE (satu kali)
// ==========================================
void loadAutoConfig() {
  if (!Firebase.RTDB.get(&fbdo, "/autoConfig")) return;
  FirebaseJson     *json = fbdo.jsonObjectPtr();
  FirebaseJsonData  d;

  json->get(d, "enabled");     if (d.success) autoEnabled     = d.boolValue;
  json->get(d, "ec/min");      if (d.success) ecMin           = d.to<float>();
  json->get(d, "ec/max");      if (d.success) ecMax           = d.to<float>();
  json->get(d, "ec/doseSec");  if (d.success) nutrientDoseSec = d.to<int>();
  json->get(d, "ec/waitMin");  if (d.success) nutrientWaitMin = d.to<int>();
  json->get(d, "ph/min");      if (d.success) phMin           = d.to<float>();
  json->get(d, "ph/max");      if (d.success) phMax           = d.to<float>();
  json->get(d, "maxRetries");  if (d.success) maxRetries      = d.to<int>();

  Serial.printf("[CONFIG] Loaded: enabled=%d EC[%.1f-%.1f] doseSec=%d waitMin=%d maxRetry=%d\n",
                autoEnabled, ecMin, ecMax, nutrientDoseSec, nutrientWaitMin, maxRetries);
}

// ==========================================
// CALLBACK: STREAM /pumps
// ==========================================
void streamPumpsCallback(FirebaseStream data) {
  String path = data.dataPath();
  Serial.printf("[STREAM] /pumps path=%s type=%s\n", path.c_str(), data.dataType().c_str());

  if (data.dataType() == "json") {
    FirebaseJson     *json = data.jsonObjectPtr();
    FirebaseJsonData  d;

    json->get(d, "circulation");
    if (d.success) {
      stateCirculation = d.boolValue;
      digitalWrite(PIN_PUMP_CIRCULATION, stateCirculation ? RELAY_ON : RELAY_OFF);
      Serial.printf("[MANUAL] Sirkulasi: %s\n", stateCirculation ? "ON" : "OFF");
    }

    json->get(d, "nutrient");
    if (d.success && !autoEnabled) { // Hanya aktifkan manual jika auto sedang mati
      bool val = d.boolValue;
      if (val && !stateNutrient) {
        stateNutrient        = true;
        isNutrientPumping    = true;
        nutrientPumpDuration = 10000; // 10 detik default manual
        nutrientPumpTimer    = millis();
        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_ON);
        Serial.println("[MANUAL] Nutrisi ON (10 detik)");
      } else if (!val) {
        stateNutrient     = false;
        isNutrientPumping = false;
        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_OFF);
        Serial.println("[MANUAL] Nutrisi OFF");
      }
    }

  } else if (data.dataType() == "boolean") {
    bool val = data.boolData();
    if (path == "/circulation") {
      stateCirculation = val;
      digitalWrite(PIN_PUMP_CIRCULATION, val ? RELAY_ON : RELAY_OFF);
      Serial.printf("[MANUAL] Sirkulasi: %s\n", val ? "ON" : "OFF");
    } else if (path == "/nutrient" && !autoEnabled) {
      if (val && !stateNutrient) {
        stateNutrient        = true;
        isNutrientPumping    = true;
        nutrientPumpDuration = 10000;
        nutrientPumpTimer    = millis();
        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_ON);
      } else if (!val) {
        stateNutrient     = false;
        isNutrientPumping = false;
        digitalWrite(PIN_PUMP_NUTRIENT, RELAY_OFF);
      }
    }
  }
}

// ==========================================
// CALLBACK: STREAM /autoConfig
// ==========================================
void streamAutoConfigCallback(FirebaseStream data) {
  Serial.printf("[STREAM] /autoConfig berubah, path=%s\n", data.dataPath().c_str());

  if (data.dataType() == "json") {
    FirebaseJson     *json = data.jsonObjectPtr();
    FirebaseJsonData  d;

    bool prevEnabled = autoEnabled;

    json->get(d, "enabled");     if (d.success) autoEnabled     = d.boolValue;
    json->get(d, "ec/min");      if (d.success) ecMin           = d.to<float>();
    json->get(d, "ec/max");      if (d.success) ecMax           = d.to<float>();
    json->get(d, "ec/doseSec");  if (d.success) nutrientDoseSec = d.to<int>();
    json->get(d, "ec/waitMin");  if (d.success) nutrientWaitMin = d.to<int>();
    json->get(d, "ph/min");      if (d.success) phMin           = d.to<float>();
    json->get(d, "ph/max");      if (d.success) phMax           = d.to<float>();
    json->get(d, "maxRetries");  if (d.success) maxRetries      = d.to<int>();

    Serial.printf("[CONFIG] Updated: enabled=%d EC[%.1f-%.1f] doseSec=%d waitMin=%d\n",
                  autoEnabled, ecMin, ecMax, nutrientDoseSec, nutrientWaitMin);

    handleAutoEnableChange(prevEnabled, autoEnabled);

  } else if (data.dataType() == "boolean" && data.dataPath() == "/enabled") {
    bool prevEnabled = autoEnabled;
    autoEnabled = data.boolData();
    handleAutoEnableChange(prevEnabled, autoEnabled);
  }
}

void handleAutoEnableChange(bool prev, bool curr) {
  if (prev && !curr) {
    // Dimatikan — reset state, matikan pompa
    autoState  = AUTO_IDLE;
    retryCount = 0;
    digitalWrite(PIN_PUMP_NUTRIENT, RELAY_OFF);
    stateNutrient     = false;
    isNutrientPumping = false;
    writeAutoState("IDLE", "Auto-dosing dinonaktifkan oleh pengguna", 0);
    writeAutoLog("Auto-dosing dimatikan");
    Serial.println("[AUTO] Dinonaktifkan, pompa aman.");
  } else if (!prev && curr) {
    // Baru diaktifkan
    autoState  = AUTO_IDLE;
    retryCount = 0;
    String msg = "Auto-dosing diaktifkan. EC target: " + String(ecMin, 1) + " - " + String(ecMax, 1) + " mS/cm";
    writeAutoState("IDLE", msg, 0);
    writeAutoLog(msg);
    Serial.println("[AUTO] Diaktifkan: " + msg);
  }
}

// ==========================================
// CALLBACK: STREAM TIMEOUT
// ==========================================
void streamTimeoutCallback(bool timeout) {
  if (timeout) {
    Serial.println("[STREAM] Timeout, reconecting...");
  }
}
