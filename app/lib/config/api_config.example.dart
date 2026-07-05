class ApiConfig {
  // ⚠️  PENTING: Salin file ini menjadi api_config.dart dan isi URL Firebase Anda.
  //     Jangan pernah commit api_config.dart ke Git!
  //
  // Langkah:
  //   1. cp app/lib/config/api_config.example.dart app/lib/config/api_config.dart
  //   2. Isi firebaseDbUrl dengan URL dari Firebase Console → RTDB → Rules → URL
  //   Contoh: "https://NAMA-PROYEK-default-rtdb.asia-southeast1.firebasedatabase.app/"

  static const String firebaseDbUrl = "MASUKKAN_URL_FIREBASE_RTDB_ANDA_DI_SINI";

  // Timeout request HTTP (detik)
  static const int timeoutSeconds = 5;
}
