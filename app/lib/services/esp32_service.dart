import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/sensor_data.dart';
import '../models/pump_state.dart';
import '../models/auto_config_model.dart';
import '../models/auto_state_model.dart';

class Esp32Service {
  // ─── Sensor ───

  Future<SensorData> getSensorData() async {
    _checkUrl();
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.firebaseDbUrl}sensors.json'))
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      if (response.statusCode == 200) {
        if (response.body == 'null') throw Exception('Data sensor kosong');
        return SensorData.fromJson(json.decode(response.body));
      }
      throw Exception('HTTP ${response.statusCode}');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  // ─── Pump ───

  Future<PumpState> getPumpStatus() async {
    _checkUrl();
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.firebaseDbUrl}pumps.json'))
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      if (response.statusCode == 200) {
        if (response.body == 'null') return PumpState();
        return PumpState.fromJson(json.decode(response.body));
      }
      throw Exception('HTTP ${response.statusCode}');
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<bool> togglePump(String pumpType, bool state, {int? doseMl}) async {
    if (ApiConfig.firebaseDbUrl.contains('MASUKKAN')) return false;
    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.firebaseDbUrl}pumps/$pumpType.json'),
            body: json.encode(state),
          )
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ─── Auto Config ───

  Future<AutoConfigModel> getAutoConfig() async {
    _checkUrl();
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.firebaseDbUrl}autoConfig.json'))
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      if (response.statusCode == 200 && response.body != 'null') {
        return AutoConfigModel.fromJson(json.decode(response.body));
      }
      return const AutoConfigModel(); // default jika belum ada
    } catch (_) {
      return const AutoConfigModel();
    }
  }

  Future<bool> setAutoConfig(AutoConfigModel config) async {
    if (ApiConfig.firebaseDbUrl.contains('MASUKKAN')) return false;
    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.firebaseDbUrl}autoConfig.json'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(config.toJson()),
          )
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ─── Auto State (read-only — ditulis oleh ESP32) ───

  Future<AutoStateModel> getAutoState() async {
    _checkUrl();
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.firebaseDbUrl}autoState.json'))
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      if (response.statusCode == 200 && response.body != 'null') {
        return AutoStateModel.fromJson(json.decode(response.body));
      }
      return const AutoStateModel();
    } catch (_) {
      return const AutoStateModel();
    }
  }

  // ─── Auto Log ───

  Future<List<AutoLogEntry>> getAutoLog({int limit = 20}) async {
    _checkUrl();
    try {
      // Ambil entri terakhir N dengan orderByKey + limitToLast
      final url =
          '${ApiConfig.firebaseDbUrl}autoLog.json?orderBy="\$key"&limitToLast=$limit';
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: ApiConfig.timeoutSeconds));
      if (response.statusCode == 200 && response.body != 'null') {
        final Map<String, dynamic> data = json.decode(response.body);
        final entries = data.entries
            .map((e) => AutoLogEntry.fromJson(e.key, e.value as Map<String, dynamic>))
            .toList();
        // Urutkan dari terbaru ke terlama
        entries.sort((a, b) => b.key.compareTo(a.key));
        return entries;
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ─── Helper ───

  void _checkUrl() {
    if (ApiConfig.firebaseDbUrl.contains('MASUKKAN')) {
      throw Exception('Firebase URL belum dikonfigurasi di api_config.dart');
    }
  }
}
