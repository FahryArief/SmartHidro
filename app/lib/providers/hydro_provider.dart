import 'dart:async';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/sensor_data.dart';
import '../models/pump_state.dart';
import '../models/auto_config_model.dart';
import '../models/auto_state_model.dart';
import '../services/esp32_service.dart';

class HydroProvider extends ChangeNotifier {
  final Esp32Service _service = Esp32Service();
  Timer? _refreshTimer;

  // ─── State Sensor & Pump ───
  SensorData _sensorData =
      SensorData(ph: 5.9, ec: 1.6, temp: 24.5, waterLevel: 78);
  PumpState _pumpState = PumpState();
  bool _isConnected = false;
  String? _message;
  List<SensorData> _history = [];

  // ─── State Auto-Dosing ───
  AutoConfigModel _autoConfig = const AutoConfigModel();
  AutoStateModel  _autoState  = const AutoStateModel();
  List<AutoLogEntry> _autoLog = [];
  bool _isSavingConfig = false;

  // ─── Getters ───
  SensorData         get sensorData    => _sensorData;
  PumpState          get pumpState     => _pumpState;
  bool               get isConnected   => _isConnected;
  String?            get message       => _message;
  List<SensorData>   get history       => _history;
  AutoConfigModel    get autoConfig    => _autoConfig;
  AutoStateModel     get autoMachineState  => _autoState;
  List<AutoLogEntry> get autoLog       => _autoLog;
  bool               get isSavingConfig => _isSavingConfig;

  // ==========================================
  // INIT
  // ==========================================
  Future<void> init() async {
    _startRefresh();
    await _fetchData();
    notifyListeners();
  }

  void _startRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchData();
    });
  }

  Future<void> _fetchData() async {
    try {
      final results = await Future.wait([
        _service.getSensorData(),
        _service.getPumpStatus(),
        _service.getAutoState(),
        _service.getAutoLog(limit: 15),
        _service.getAutoConfig(),
      ]);

      _sensorData = results[0] as SensorData;
      _pumpState  = results[1] as PumpState;
      _autoState  = results[2] as AutoStateModel;
      _autoLog    = results[3] as List<AutoLogEntry>;
      _autoConfig = results[4] as AutoConfigModel;

      if (!_isConnected) {
        _isConnected = true;
        _message = 'Terhubung ke Cloud';
      }
      _addToHistory(_sensorData);
      notifyListeners();
    } catch (e) {
      if (_isConnected) {
        _isConnected = false;
        _message = 'Koneksi Cloud terputus';
        notifyListeners();
      }
    }
  }

  void _addToHistory(SensorData data) {
    _history.add(data);
    if (_history.length > 48) {
      _history = _history.sublist(_history.length - 48);
    }
  }

  // ==========================================
  // PUMP CONTROLS (Manual)
  // ==========================================
  Future<void> togglePump(String pumpKey, bool value) async {
    // Update UI segera
    _pumpState = _patchPumpState(pumpKey, value);
    notifyListeners();

    final success = await _service.togglePump(pumpKey, value);
    if (success) {
      final names = {
        'circulation': 'Pompa Sirkulasi',
        'nutrient':    'Nutrisi EC',
        'phUp':        'pH Up',
        'phDown':      'pH Down',
      };
      _message = '${names[pumpKey]} ${value ? "ON" : "OFF"}';
    } else {
      _message = 'Gagal mengirim perintah ke Cloud';
      _pumpState = _patchPumpState(pumpKey, !value); // revert
    }
    notifyListeners();
  }

  PumpState _patchPumpState(String key, bool value) {
    switch (key) {
      case 'circulation': return _pumpState.copyWith(circulation: value);
      case 'nutrient':    return _pumpState.copyWith(nutrient: value);
      case 'phUp':        return _pumpState.copyWith(phUp: value);
      case 'phDown':      return _pumpState.copyWith(phDown: value);
      default:            return _pumpState;
    }
  }

  // ==========================================
  // AUTO CONFIG
  // ==========================================

  /// Muat config dari Firebase (sekali pakai saat screen dibuka)
  Future<void> loadAutoConfig() async {
    try {
      _autoConfig = await _service.getAutoConfig();
      notifyListeners();
    } catch (_) {}
  }

  /// Update config lokal (belum disimpan ke Firebase)
  void updateAutoConfigLocal(AutoConfigModel newConfig) {
    _autoConfig = newConfig;
    notifyListeners();
  }

  /// Simpan config ke Firebase (dikirim ke ESP32 via stream)
  Future<bool> saveAutoConfig(AutoConfigModel config) async {
    _isSavingConfig = true;
    notifyListeners();

    final success = await _service.setAutoConfig(config);
    _autoConfig     = config;
    _isSavingConfig = false;
    _message = success
        ? 'Konfigurasi auto-dosing tersimpan ✅'
        : 'Gagal menyimpan konfigurasi ❌';
    notifyListeners();
    return success;
  }

  /// Toggle auto-dosing enable/disable dengan cepat
  Future<void> toggleAutoEnabled(bool value) async {
    final updated = _autoConfig.copyWith(enabled: value);
    await saveAutoConfig(updated);
  }

  // ==========================================
  // MISC
  // ==========================================
  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
