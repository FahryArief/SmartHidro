class PumpState {
  final bool circulation;
  final bool nutrient;
  final bool phUp;
  final bool phDown;

  PumpState({
    this.circulation = false,
    this.nutrient = false,
    this.phUp = false,
    this.phDown = false,
  });

  factory PumpState.fromJson(Map<String, dynamic> json) {
    return PumpState(
      circulation: json['circulation'] as bool? ?? false,
      nutrient: json['nutrient'] as bool? ?? false,
      phUp: json['phUp'] as bool? ?? false,
      phDown: json['phDown'] as bool? ?? false,
    );
  }

  PumpState copyWith({
    bool? circulation,
    bool? nutrient,
    bool? phUp,
    bool? phDown,
  }) {
    return PumpState(
      circulation: circulation ?? this.circulation,
      nutrient: nutrient ?? this.nutrient,
      phUp: phUp ?? this.phUp,
      phDown: phDown ?? this.phDown,
    );
  }

  bool getByKey(String key) {
    switch (key) {
      case 'circulation':
        return circulation;
      case 'nutrient':
        return nutrient;
      case 'phUp':
        return phUp;
      case 'phDown':
        return phDown;
      default:
        return false;
    }
  }
}
