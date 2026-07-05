/// Model untuk konfigurasi auto-dosing yang disimpan di Firebase /autoConfig
class AutoConfigModel {
  final bool enabled;

  // EC (Nutrisi)
  final double ecMin;
  final double ecMax;
  final int ecDoseSec;    // Durasi dosis nutrisi (detik)
  final int ecWaitMin;    // Jeda setelah dosis (menit)

  // pH (monitoring saja — belum ada pompa)
  final double phMin;
  final double phMax;

  // General
  final int maxRetries;

  const AutoConfigModel({
    this.enabled       = false,
    this.ecMin         = 1.2,
    this.ecMax         = 2.0,
    this.ecDoseSec     = 5,
    this.ecWaitMin     = 5,
    this.phMin         = 5.5,
    this.phMax         = 6.5,
    this.maxRetries    = 3,
  });

  factory AutoConfigModel.fromJson(Map<String, dynamic> json) {
    final ec = json['ec'] as Map<String, dynamic>? ?? {};
    final ph = json['ph'] as Map<String, dynamic>? ?? {};
    return AutoConfigModel(
      enabled:    (json['enabled']    as bool?)    ?? false,
      ecMin:      (ec['min']          as num?)?.toDouble() ?? 1.2,
      ecMax:      (ec['max']          as num?)?.toDouble() ?? 2.0,
      ecDoseSec:  (ec['doseSec']      as num?)?.toInt()    ?? 5,
      ecWaitMin:  (ec['waitMin']      as num?)?.toInt()    ?? 5,
      phMin:      (ph['min']          as num?)?.toDouble() ?? 5.5,
      phMax:      (ph['max']          as num?)?.toDouble() ?? 6.5,
      maxRetries: (json['maxRetries'] as num?)?.toInt()    ?? 3,
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'ec': {
      'min':     ecMin,
      'max':     ecMax,
      'doseSec': ecDoseSec,
      'waitMin': ecWaitMin,
    },
    'ph': {
      'min': phMin,
      'max': phMax,
    },
    'maxRetries': maxRetries,
  };

  AutoConfigModel copyWith({
    bool?   enabled,
    double? ecMin,
    double? ecMax,
    int?    ecDoseSec,
    int?    ecWaitMin,
    double? phMin,
    double? phMax,
    int?    maxRetries,
  }) {
    return AutoConfigModel(
      enabled:    enabled    ?? this.enabled,
      ecMin:      ecMin      ?? this.ecMin,
      ecMax:      ecMax      ?? this.ecMax,
      ecDoseSec:  ecDoseSec  ?? this.ecDoseSec,
      ecWaitMin:  ecWaitMin  ?? this.ecWaitMin,
      phMin:      phMin      ?? this.phMin,
      phMax:      phMax      ?? this.phMax,
      maxRetries: maxRetries ?? this.maxRetries,
    );
  }
}
