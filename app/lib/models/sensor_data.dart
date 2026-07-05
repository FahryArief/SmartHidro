class SensorData {
  final double ph;
  final double ec;
  final double temp;
  final int waterLevel;
  final DateTime timestamp;

  SensorData({
    required this.ph,
    required this.ec,
    required this.temp,
    required this.waterLevel,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      ph: (json['ph'] as num?)?.toDouble() ?? 0.0,
      ec: (json['ec'] as num?)?.toDouble() ?? 0.0,
      temp: (json['temp'] as num?)?.toDouble() ?? 0.0,
      waterLevel: (json['waterLevel'] as num?)?.toInt() ?? 0,
    );
  }

  factory SensorData.empty() {
    return SensorData(ph: 0.0, ec: 0.0, temp: 0.0, waterLevel: 0);
  }

  // Status helpers
  String get phStatus {
    if (ph >= 5.5 && ph <= 6.5) return 'Optimal';
    if (ph < 5.5) return 'Low';
    return 'High';
  }

  String get ecStatus {
    if (ec >= 1.2 && ec <= 2.0) return 'Balanced';
    if (ec < 1.2) return 'Low';
    return 'High';
  }

  String get tempStatus {
    if (temp >= 20 && temp <= 28) return 'Normal';
    if (temp < 20) return 'Low';
    return 'High';
  }

  String get waterStatus {
    if (waterLevel >= 60) return 'Adequate';
    if (waterLevel >= 30) return 'Low';
    return 'Critical';
  }

  bool get isPhOptimal => ph >= 5.5 && ph <= 6.5;
  bool get isEcBalanced => ec >= 1.2 && ec <= 2.0;
  bool get isTempNormal => temp >= 20 && temp <= 28;
  bool get isWaterAdequate => waterLevel >= 60;
}
