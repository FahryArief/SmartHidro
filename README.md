# 🌿 SmartHidro — IoT Monitoring & Auto-Dosing Hidroponik


[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev)
[![ESP32](https://img.shields.io/badge/ESP32-Arduino-red.svg)](https://espressif.com)
[![Firebase](https://img.shields.io/badge/Firebase-RTDB-orange.svg)](https://firebase.google.com)
[![Demo](https://img.shields.io/badge/Demo-Live%20App-brightgreen.svg)](https://pantauhidro.web.app)

> 🌐 **Live Demo Web Dashboard**: [https://pantauhidro.web.app](https://pantauhidro.web.app)

**SmartHidro** adalah sistem monitoring dan kontrol hidroponik berbasis IoT yang terdiri dari:

| Komponen | Teknologi | Fungsi |
|----------|-----------|--------|
| **ESP32** | Arduino / C++ | Baca sensor, kirim data, kontrol pompa via relay |
| **Flutter App** | Dart / Flutter | Dashboard mobile monitoring & kontrol pompa |
| **Web Dashboard** | HTML + Vanilla JS | Dashboard browser real-time via Firebase RTDB |
| **Firebase RTDB** | Google Firebase | Cloud database & message broker antara semua komponen |

---

## 📋 Daftar Isi

- [Fitur](#-fitur)
- [Arsitektur Sistem](#️-arsitektur-sistem)
- [Prasyarat](#-prasyarat)
- [Langkah 1 — Clone & Struktur Proyek](#-langkah-1--clone--struktur-proyek)
- [Langkah 2 — Setup Firebase](#-langkah-2--setup-firebase)
- [Langkah 3 — Konfigurasi ESP32 (IoT)](#-langkah-3--konfigurasi-esp32-iot)
- [Langkah 4 — Konfigurasi Flutter App](#-langkah-4--konfigurasi-flutter-app)
- [Langkah 5 — Konfigurasi Web Dashboard](#-langkah-5--konfigurasi-web-dashboard)
- [Langkah 6 — Deploy Web ke Firebase Hosting](#-langkah-6--deploy-web-ke-firebase-hosting)
- [Langkah 7 — Build Flutter App (APK)](#-langkah-7--build-flutter-app-apk)
- [Hardware & Wiring](#️-hardware--wiring)
- [Kalibrasi Sensor](#-kalibrasi-sensor)
- [Struktur Database Firebase](#-struktur-database-firebase)
- [Troubleshooting](#-troubleshooting)

---

## ✨ Fitur

- 📊 **Real-time monitoring** — pH, EC/Nutrisi, Suhu, Level Air
- 💧 **Kontrol pompa manual** — Sirkulasi & peristaltik dari app/web
- 🤖 **Auto-dosing EC** — State machine otomatis dosis nutrisi berdasarkan nilai EC sensor
- 📋 **Log aktivitas** — Riwayat aksi auto-dosing tersimpan di Firebase
- 🌐 **Multi-platform** — Mobile (Flutter) + Web Browser
- 📡 **Real-time stream** — ESP32 mendengarkan perubahan config/pompa via Firebase stream

---

## 🏗️ Arsitektur Sistem

```
┌─────────────────────────────────────────────┐
│              Firebase RTDB (Cloud)           │
│  /sensors  /pumps  /autoConfig  /autoState   │
│  /autoLog                                    │
└──────┬──────────────┬──────────────┬─────────┘
       │              │              │
       ▼              ▼              ▼
  ┌─────────┐   ┌──────────┐  ┌──────────────┐
  │  ESP32  │   │ Flutter  │  │ Web Dashboard │
  │ (IoT)   │   │  App     │  │ (Browser)     │
  └─────────┘   └──────────┘  └──────────────┘
  Baca sensor   Monitor &     Monitor &
  Kontrol relay  Kontrol       Kontrol
```

**Alur data:**
1. ESP32 membaca sensor setiap 5 detik → push ke `/sensors`
2. App/Web mendengarkan `/sensors` → update UI real-time
3. App/Web menulis ke `/pumps` atau `/autoConfig`
4. ESP32 mendengarkan stream `/pumps` & `/autoConfig` → aksi relay

---

## 📦 Prasyarat

### Tools Wajib
| Tool | Versi | Link |
|------|-------|------|
| Flutter SDK | ≥ 3.x | https://flutter.dev/docs/get-started/install |
| Android Studio | ≥ 2023 | https://developer.android.com/studio |
| Arduino IDE | ≥ 2.x | https://arduino.cc/en/software |
| Firebase CLI | ≥ 13.x | `npm install -g firebase-tools` |
| Git | ≥ 2.x | https://git-scm.com |

### Library Arduino (ESP32)
Instal via **Arduino IDE → Library Manager**:
- `Firebase ESP Client` by Mobizt — v4.x atau lebih baru
- *(Library bawaan Arduino)*: `WiFi.h` sudah termasuk dalam ESP32 board package

### Board ESP32 di Arduino IDE
1. **File → Preferences → Additional Board URLs**, tambahkan:
   ```
   https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_index.json
   ```
2. **Tools → Board Manager** → cari "esp32" → Install **esp32 by Espressif**

---

## 📁 Langkah 1 — Clone & Struktur Proyek

```bash
git clone https://github.com/FahryArief/SmartHidro.git
cd SmartHidro
```

Struktur direktori:
```
SmartHidro/
├── app/                          # Flutter mobile app
│   ├── lib/
│   │   ├── config/
│   │   │   ├── api_config.example.dart   # ← Template, salin ke api_config.dart
│   │   │   └── theme.dart
│   │   ├── models/               # Data models
│   │   ├── providers/            # State management
│   │   ├── screens/              # UI screens
│   │   ├── services/             # HTTP service ke Firebase
│   │   └── widgets/              # Reusable widgets
│   ├── android/                  # Android build config
│   └── pubspec.yaml              # Dependencies Flutter
│
├── esp32/
│   └── pantauhidro_esp32/
│       ├── pantauhidro_esp32.ino         # Sketch utama
│       └── credentials.example.h        # ← Template, salin ke credentials.h
│
├── web/                          # Web dashboard
│   ├── index.html
│   ├── script.js                 # ← Isi databaseURL di sini
│   ├── style.css
│   └── firebase_config.example.js
│
├── database.rules.json           # Aturan keamanan Firebase RTDB
├── firebase.json                 # Konfigurasi Firebase Hosting
└── README.md
```

---

## 🔥 Langkah 2 — Setup Firebase

### 2.1 Buat Project Firebase

1. Buka [Firebase Console](https://console.firebase.google.com/)
2. Klik **"Add project"** → beri nama (misal: `SmartHidro`)
3. Nonaktifkan Google Analytics (opsional) → **Create project**

### 2.2 Aktifkan Realtime Database

1. Di sidebar → **Build → Realtime Database**
2. Klik **"Create Database"**
3. Pilih lokasi server: **asia-southeast1 (Singapore)** *(disarankan untuk Indonesia)*
4. Pilih mode: **Start in test mode** *(untuk development; nanti diatur ulang)*
5. Klik **Enable**
6. **Catat URL database** yang muncul (format: `https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app/`)

### 2.3 Deploy Aturan Database

Aturan database sudah ada di `database.rules.json`. Deploy dengan Firebase CLI:

```bash
# Login Firebase
firebase login

# Set project aktif
firebase use --add
# → pilih project SmartHidro Anda

# Deploy rules
firebase deploy --only database
```

> **⚠️ Catatan Keamanan**: Aturan default di file ini menggunakan `".read": true, ".write": true` untuk kemudahan development. Untuk **production**, tambahkan autentikasi Firebase Auth dan perketat rules.

### 2.4 Struktur Awal Database

Node-node berikut akan dibuat **otomatis** oleh ESP32 saat pertama kali menyala. Jika ingin membuat secara manual:

```json
{
  "autoConfig": {
    "enabled": false,
    "ec": { "min": 1.2, "max": 2.0, "doseSec": 5, "waitMin": 5 },
    "ph": { "min": 5.5, "max": 6.5 },
    "maxRetries": 3
  },
  "sensors": { "ph": 5.9, "ec": 1.6, "temp": 24.5, "waterLevel": 78 },
  "pumps": { "circulation": false, "nutrient": false, "phUp": false, "phDown": false }
}
```

---

## 🔌 Langkah 3 — Konfigurasi ESP32 (IoT)

### 3.1 Buat File Kredensial

```bash
cd esp32/pantauhidro_esp32

# Windows
copy credentials.example.h credentials.h

# Linux/Mac
cp credentials.example.h credentials.h
```

Edit `credentials.h` dan isi:

```cpp
#define WIFI_SSID     "NamaWiFiAnda"
#define WIFI_PASSWORD "PasswordWiFiAnda"
#define DATABASE_URL  "nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app"
```

> **📌 Penting**: `DATABASE_URL` **tanpa** `https://` dan **tanpa** trailing slash `/`

### 3.2 Upload ke ESP32

1. Buka **Arduino IDE**
2. **File → Open** → pilih `esp32/pantauhidro_esp32/pantauhidro_esp32.ino`
3. **Tools → Board** → pilih **"ESP32 Dev Module"** (atau board ESP32 Anda)
4. **Tools → Port** → pilih port COM ESP32 Anda
5. Klik tombol **Upload** (→)

### 3.3 Verifikasi di Serial Monitor

1. **Tools → Serial Monitor** → set baud rate **115200**
2. Tekan tombol **Reset** di ESP32
3. Anda harus melihat:
   ```
   Menghubungkan ke WiFi: NamaWiFiAnda
   ....
   WiFi Terhubung! IP: 192.168.x.x
   [STREAM] Mendengarkan /pumps...
   [STREAM] Mendengarkan /autoConfig...
   [INIT] Default autoConfig ditulis ke Firebase.
   [SISTEM] Siap. Auto-dosing: NONAKTIF
   [SENSOR] EC=1.60 mS/cm  pH=5.89  Temp=24.5°C  WL=78%
   [SENSOR] Upload OK
   ```

### 3.4 Pin Mapping

| Pin ESP32 | Fungsi | Keterangan |
|-----------|--------|------------|
| GPIO 27 | Relay Channel 1 | Pompa Sirkulasi (AC 220V via relay) |
| GPIO 26 | Relay Channel 2 | Pompa Peristaltik Nutrisi (EC) |
| GPIO 34 | Analog Input | Sensor TDS/EC |

> **🔴 Active Low**: Relay modul kebanyakan menggunakan logika Active Low — `LOW` = relay ON, `HIGH` = relay OFF. Sudah dikonfigurasi di sketch (`#define RELAY_ON LOW`).

---

## 📱 Langkah 4 — Konfigurasi Flutter App

### 4.1 Buat File Konfigurasi API

```bash
cd app/lib/config

# Windows
copy api_config.example.dart api_config.dart

# Linux/Mac
cp api_config.example.dart api_config.dart
```

Edit `api_config.dart`:

```dart
class ApiConfig {
  static const String firebaseDbUrl =
      "https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app/";

  static const int timeoutSeconds = 5;
}
```

> **📌 Penting**: URL harus diakhiri dengan `/` (trailing slash)

### 4.2 Install Dependencies Flutter

```bash
cd app
flutter pub get
```

### 4.3 Jalankan di Emulator / Device

```bash
# Pastikan device/emulator terhubung
flutter devices

# Jalankan
flutter run
```

### 4.4 Konfigurasi Android (Opsional)

Jika perlu mengubah nama package:
1. Edit `app/android/app/build.gradle.kts` → ubah `applicationId`
2. Edit `app/android/app/src/main/AndroidManifest.xml` → sesuaikan `package`

---

## 🌐 Langkah 5 — Konfigurasi Web Dashboard

### 5.1 Isi Firebase URL di script.js

Buka `web/script.js` dan temukan bagian:

```javascript
const firebaseConfig = {
    databaseURL: "MASUKKAN_DATABASE_URL_DI_SINI"
};
```

Ganti dengan URL Firebase Anda:

```javascript
const firebaseConfig = {
    databaseURL: "https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app/"
};
```

### 5.2 Test Lokal (Opsional)

```bash
# Install live-server atau gunakan VS Code Live Server extension
npx live-server web/
```

Buka browser ke `http://localhost:8080` — indikator koneksi di pojok kanan atas harus berubah **hijau** setelah data sensor masuk dari ESP32.

---

## 🚀 Langkah 6 — Deploy Web ke Firebase Hosting

```bash
# Login (jika belum)
firebase login

# Set project
firebase use --add   # pilih project SmartHidro

# Deploy web + database rules
firebase deploy

# Atau deploy hanya hosting
firebase deploy --only hosting
```

Setelah deploy, dashboard web dapat diakses di:
```
https://nama-proyek.web.app
https://nama-proyek.firebaseapp.com
```

---

## 📦 Langkah 7 — Build Flutter App (APK)

### 7.1 Build APK Debug

```bash
cd app
flutter build apk --debug
```

Output: `app/build/outputs/apk/debug/app-debug.apk`

### 7.2 Build APK Release (untuk distribusi)

```bash
# Buat keystore untuk signing (sekali saja)
keytool -genkey -v -keystore android/app/smarthidro-release.jks \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -alias smarthidro

# Buat file android/key.properties (tidak di-commit ke Git)
# Isi:
# storePassword=PASSWORD_ANDA
# keyPassword=PASSWORD_ANDA
# keyAlias=smarthidro
# storeFile=smarthidro-release.jks
```

Edit `app/android/app/build.gradle.kts` untuk membaca `key.properties`, lalu:

```bash
flutter build apk --release
```

Output: `app/build/outputs/apk/release/app-release.apk`

### 7.3 Build App Bundle (untuk Google Play)

```bash
flutter build appbundle --release
```

---

## 🔧 Hardware & Wiring

### Komponen yang Dibutuhkan

| Komponen | Spesifikasi | Jumlah |
|----------|-------------|--------|
| ESP32 Dev Board | 38-pin / 30-pin | 1 |
| Relay Module | 2-channel, 5V, Active Low | 1 |
| Sensor TDS/EC | Analog output (0-3V), 3.3V-5V | 1 |
| Pompa Sirkulasi | AC 220V, celup akuarium | 1 |
| Pompa Peristaltik | 12V DC, untuk nutrisi | 1 |
| Power Supply | 5V (ESP32 + relay) + 12V (pompa) | - |

### Diagram Wiring

```
ESP32 GPIO27 ──→ Relay IN1 ──→ [Pompa Sirkulasi AC 220V]
ESP32 GPIO26 ──→ Relay IN2 ──→ [Pompa Peristaltik Nutrisi]
ESP32 GPIO34 ──→ Sensor TDS (signal)
ESP32 3.3V   ──→ Sensor TDS (VCC)
ESP32 GND    ──→ Sensor TDS (GND) + Relay GND
ESP32 VIN    ──→ Relay VCC (5V)
```

> **⚡ Perhatian**: Pompa sirkulasi AC 220V **harus** dikontrol via relay dengan isolasi galvanis. Jangan hubungkan langsung ke ESP32!

---

## 🧪 Kalibrasi Sensor

### Sensor TDS/EC
Kalibrasi dilakukan di sketch ESP32 (`readAndSendSensors()`):

```cpp
float ecValue = (rawTDS / 4095.0) * 3.0;  // Linear mapping ADC → EC (mS/cm)
```

Untuk kalibrasi akurat dengan larutan referensi:
1. Siapkan larutan standar EC yang diketahui (misal: 1.413 mS/cm)
2. Ukur nilai `rawTDS` dari Serial Monitor
3. Hitung faktor koreksi: `faktor = nilaiReferensi / nilaiHitung`
4. Update formula di sketch

### Sensor pH & Suhu
Saat ini menggunakan **simulasi** (nilai random kecil di sekitar nilai tengah). Untuk implementasi nyata:
- **pH Sensor**: Gunakan modul analog pH dengan probe gel, kalibrasi 2-titik (pH 4.0 dan pH 7.0)
- **Sensor Suhu**: Gunakan DS18B20 (OneWire) — tambahkan library `OneWire` dan `DallasTemperature`

---

## 📊 Struktur Database Firebase

```
/
├── sensors/
│   ├── ph          : Number (0-14)       — dibaca dari sensor, ditulis ESP32
│   ├── ec          : Number (0-10 mS/cm) — dibaca dari sensor TDS
│   ├── temp        : Number (-10~60 °C)  — dari sensor suhu
│   └── waterLevel  : Number (0-100 %)    — dari sensor ultrasonik/pelampung
│
├── pumps/
│   ├── circulation : Boolean             — ditulis app/web, dibaca ESP32
│   ├── nutrient    : Boolean             — ditulis app/web, dibaca ESP32
│   ├── phUp        : Boolean             — reserved (belum ada hardware)
│   └── phDown      : Boolean             — reserved (belum ada hardware)
│
├── autoConfig/                           — ditulis app/web, dibaca ESP32
│   ├── enabled     : Boolean
│   ├── maxRetries  : Number
│   ├── ec/
│   │   ├── min     : Number (mS/cm)
│   │   ├── max     : Number (mS/cm)
│   │   ├── doseSec : Number (detik)
│   │   └── waitMin : Number (menit)
│   └── ph/
│       ├── min     : Number
│       └── max     : Number
│
├── autoState/                            — ditulis ESP32, dibaca app/web
│   ├── status      : String (IDLE/DOSING/WAITING/RECHECK)
│   ├── lastAction  : String
│   ├── lastActionTime : Number (uptime detik)
│   ├── retryCount  : Number
│   ├── sensorEc    : Number
│   └── sensorPh    : Number
│
└── autoLog/
    └── {pushKey}/                        — ditulis ESP32 (push), dibaca app/web
        ├── msg     : String
        ├── time    : Number (uptime detik)
        ├── ec      : Number
        └── ph      : Number
```

---

## 🤖 Auto-Dosing State Machine

```
          ┌─────────────────────────┐
          │         AUTO_IDLE        │
          │   Cek EC setiap siklus   │
          └────┬──────────┬──────────┘
    EC < ecMin │          │ EC > ecMax
               ▼          ▼
     ┌──────────────┐   Alert ke log
     │ AUTO_DOSING  │   (tambah air manual)
     │ Nyalakan     │
     │ pompa nutrisi│
     └──────┬───────┘
            │ nutrientDoseSec selesai
            ▼
     ┌──────────────┐
     │ AUTO_WAITING │
     │ Tunggu larut │
     │ nutrientWaitMin menit│
     └──────┬───────┘
            │ Waktu habis
            ▼
     ┌──────────────┐
     │ AUTO_RECHECK │◄─── EC masih rendah & retry < maxRetries
     │ Cek EC lagi  │
     └──────┬───────┘
            │ EC optimal
            ▼
          IDLE (reset retryCount)
```

---

## 🔍 Troubleshooting

### ESP32 gagal connect WiFi
- Periksa `credentials.h` — SSID & password tepat?
- Coba mode **WIFI_STA** + restart router
- Pastikan frekuensi WiFi **2.4 GHz** (ESP32 tidak support 5 GHz)

### ESP32 gagal connect Firebase
- Pastikan `DATABASE_URL` di `credentials.h` **tanpa** `https://` dan tanpa `/`
- Periksa database rules — sudah di-deploy?
- Coba matikan/nyalakan ESP32 setelah WiFi stabil

### App Flutter "Firebase URL belum dikonfigurasi"
- Pastikan `app/lib/config/api_config.dart` sudah dibuat (bukan hanya `.example.dart`)
- URL harus diakhiri `/`

### Web Dashboard tidak connect (status merah)
- Periksa `databaseURL` di `web/script.js` — sudah diisi?
- Buka **Developer Tools → Console** untuk melihat error Firebase
- Pastikan domain diizinkan di Firebase Console → Authentication → Authorized domains

### Sensor EC selalu 1.6 mS/cm
- Sensor TDS belum terpasang → fallback value aktif (lihat kode di `readAndSendSensors()`)
- Pasang sensor atau ubah logika fallback

### Data tidak sinkron antara App dan ESP32
- Cek koneksi internet kedua perangkat
- Buka Firebase Console → RTDB → pantau data secara manual
- Periksa Serial Monitor ESP32 untuk error upload

---

## 📄 Lisensi

Proyek ini menggunakan lisensi **MIT**. Bebas digunakan untuk keperluan akademik maupun komersial dengan tetap mencantumkan atribusi.

---

## 👤 Kontributor

- **Fahry Arief** — Developer utama
- Program Studi Teknologi Rekayasa Perangkat Lunak

---

*Made with 💚 for smart hydroponics*
