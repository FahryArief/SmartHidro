# Panduan Setup ESP32 PantauHidro

Berikut adalah langkah-langkah untuk memasukkan kode program (flash) ke dalam modul ESP32 Anda.

## 1. Persiapan Software
1. Pastikan Anda sudah menginstal **Arduino IDE**.
2. Buka Arduino IDE, masuk ke **File > Preferences**, tambahkan URL berikut ke "Additional Boards Manager URLs":
   `https://dl.espressif.com/dl/package_esp32_index.json`
3. Masuk ke **Tools > Board > Boards Manager**, cari `esp32` by Espressif Systems dan klik **Install**.

## 2. Instalasi Library
Kode ini menggunakan satu library tambahan untuk memproses data JSON.
1. Di Arduino IDE, masuk ke **Sketch > Include Library > Manage Libraries...**
2. Cari `ArduinoJson` (oleh Benoit Blanchon).
3. Klik **Install** (Pilih versi 6.x atau terbaru).

## 3. Upload Kode ke ESP32
1. Sambungkan ESP32 ke laptop menggunakan kabel USB (pastikan kabelnya mendukung transfer data, bukan hanya kabel charger).
2. Di Arduino IDE, masuk ke **Tools > Board**, pilih board ESP32 Anda (misalnya: `DOIT ESP32 DEVKIT V1` atau `ESP32 Dev Module`).
3. Masuk ke **Tools > Port**, pilih port COM yang sesuai (misal: COM3, COM4).
4. Buka file `pantauhidro_esp32.ino`.
5. Klik tombol **Upload** (tanda panah ke kanan).
6. *(Penting!)* Pada beberapa tipe ESP32, saat muncul tulisan `Connecting...` di terminal bawah, Anda mungkin perlu menekan dan menahan tombol **BOOT** di papan ESP32 sampai proses upload berjalan.

## 4. Mendapatkan IP Address ESP32
1. Setelah tulisan "Done uploading" muncul, klik tombol **Serial Monitor** (ikon kaca pembesar di kanan atas Arduino IDE).
2. Ubah baud rate di pojok kanan bawah Serial Monitor menjadi **115200 baud**.
3. Tekan tombol **EN** atau **RST** pada papan ESP32 untuk merestartnya.
4. Perhatikan teks di Serial Monitor. ESP32 akan mencoba terhubung ke WiFi `y` dengan password `111111111`.
5. Setelah berhasil, ia akan menampilkan **IP Address** (contoh: `192.168.1.10`).
6. Masukkan IP Address tersebut ke menu Pengaturan (ikon gir) di Web Dashboard atau Aplikasi Android PantauHidro Anda.

## 5. Konfigurasi Hardware Lanjutan
Di dalam kode `pantauhidro_esp32.ino`, ada baris ini:
```cpp
// Asumsi: 1 ml membutuhkan 100 ms (GANTI sesuai spesifikasi pompa Anda!)
nutrientPumpDuration = dose_ml * 100; 
```
Saat pompa peristaltik Anda datang, Anda perlu mengukur berapa detik yang dibutuhkan untuk mengeluarkan cairan sebanyak 1 ml. Jika butuh waktu 1 detik (1000 ms) per ml, maka ubah pengalinya menjadi `1000`. Saat aplikasi mengirim dosis 100ml, ESP32 akan menyalakan pompa lalu otomatis mematikannya setelah waktunya habis.
