/// Model untuk status mesin auto-dosing yang ditulis oleh ESP32 ke /autoState
class AutoStateModel {
  final String status;       // "IDLE" | "DOSING" | "WAITING" | "RECHECK"
  final String lastAction;   // Deskripsi aksi terakhir
  final int    lastActionTime; // Unix seconds (dari millis ESP32)
  final int    retryCount;
  final double sensorEc;
  final double sensorPh;

  const AutoStateModel({
    this.status         = 'IDLE',
    this.lastAction     = '-',
    this.lastActionTime = 0,
    this.retryCount     = 0,
    this.sensorEc       = 0.0,
    this.sensorPh       = 0.0,
  });

  factory AutoStateModel.fromJson(Map<String, dynamic> json) {
    return AutoStateModel(
      status:         (json['status']         as String?) ?? 'IDLE',
      lastAction:     (json['lastAction']     as String?) ?? '-',
      lastActionTime: (json['lastActionTime'] as num?)?.toInt() ?? 0,
      retryCount:     (json['retryCount']     as num?)?.toInt() ?? 0,
      sensorEc:       (json['sensorEc']       as num?)?.toDouble() ?? 0.0,
      sensorPh:       (json['sensorPh']       as num?)?.toDouble() ?? 0.0,
    );
  }

  bool get isActive => status != 'IDLE';

  String get statusLabel {
    switch (status) {
      case 'DOSING':   return 'Sedang Dosis';
      case 'WAITING':  return 'Menunggu Larutan';
      case 'RECHECK':  return 'Cek Ulang Sensor';
      default:         return 'Standby';
    }
  }

  String get statusEmoji {
    switch (status) {
      case 'DOSING':   return '💧';
      case 'WAITING':  return '⏳';
      case 'RECHECK':  return '🔍';
      default:         return '✅';
    }
  }
}

/// Model untuk satu entri log aktivitas dari /autoLog
class AutoLogEntry {
  final String key;
  final String msg;
  final int    time;
  final double ec;
  final double ph;

  const AutoLogEntry({
    required this.key,
    required this.msg,
    required this.time,
    required this.ec,
    required this.ph,
  });

  factory AutoLogEntry.fromJson(String key, Map<String, dynamic> json) {
    return AutoLogEntry(
      key:  key,
      msg:  (json['msg']  as String?) ?? '',
      time: (json['time'] as num?)?.toInt() ?? 0,
      ec:   (json['ec']   as num?)?.toDouble() ?? 0.0,
      ph:   (json['ph']   as num?)?.toDouble() ?? 0.0,
    );
  }
}
