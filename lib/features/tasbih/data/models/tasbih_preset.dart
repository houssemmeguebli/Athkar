class TasbihPreset {
  const TasbihPreset({
    required this.id,
    required this.phrase,
    required this.target,
    this.count = 0,
    this.cycles = 0,
    this.subtitle,
    this.isCustom = false,
  });

  final String id;
  final String phrase;
  final int target; // 0 means open / unlimited
  final int count;
  final int cycles;
  final String? subtitle;
  final bool isCustom;

  bool get hasTarget => target > 0;
  bool get isCompleted => hasTarget && count >= target;
  double get progress =>
      hasTarget ? (count / target).clamp(0.0, 1.0) : (count % 100) / 100.0;

  TasbihPreset copyWith({
    String? id,
    String? phrase,
    int? target,
    int? count,
    int? cycles,
    String? subtitle,
    bool? isCustom,
  }) {
    return TasbihPreset(
      id: id ?? this.id,
      phrase: phrase ?? this.phrase,
      target: target ?? this.target,
      count: count ?? this.count,
      cycles: cycles ?? this.cycles,
      subtitle: subtitle ?? this.subtitle,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phrase': phrase,
        'target': target,
        'count': count,
        'cycles': cycles,
        'subtitle': subtitle,
        'isCustom': isCustom,
      };

  factory TasbihPreset.fromJson(Map<String, dynamic> json) => TasbihPreset(
        id: json['id'] as String,
        phrase: json['phrase'] as String,
        target: json['target'] as int? ?? 100,
        count: json['count'] as int? ?? 0,
        cycles: json['cycles'] as int? ?? 0,
        subtitle: json['subtitle'] as String?,
        isCustom: json['isCustom'] as bool? ?? false,
      );
}
