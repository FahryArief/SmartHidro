// ================================================================
// credentials.h — Konfigurasi Rahasia ESP32 PantauHidro
// ================================================================
// ⚠️  FILE INI TIDAK BOLEH DI-COMMIT KE GIT!
//     File ini sudah didaftarkan di .gitignore.
//
// Cara menggunakan:
//   1. Salin file ini:
//        cp esp32/pantauhidro_esp32/credentials.example.h \
//           esp32/pantauhidro_esp32/credentials.h
//   2. Isi nilai di bawah dengan kredensial Anda.
// ================================================================

#pragma once

// ─── WiFi Credentials ───
#define WIFI_SSID     "NAMA_WIFI_ANDA"
#define WIFI_PASSWORD "PASSWORD_WIFI_ANDA"

// ─── Firebase Realtime Database URL ───
// Ambil dari: Firebase Console → Project → Realtime Database → tab Data
// Format: "nama-proyek-default-rtdb.REGION.firebasedatabase.app"
// (tanpa "https://" dan tanpa trailing slash)
#define DATABASE_URL  "NAMA-PROYEK-default-rtdb.asia-southeast1.firebasedatabase.app"
