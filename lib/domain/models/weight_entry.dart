class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.weightKg,
    required this.recordedAt,
    this.note,
  });

  final String id;
  final double weightKg;
  final DateTime recordedAt;
  final String? note;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'weightKg': weightKg,
      'recordedAt': recordedAt.toIso8601String(),
      'note': note,
    };
  }

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    return WeightEntry(
      id: json['id'] as String? ?? '',
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
      recordedAt: DateTime.tryParse(json['recordedAt'] as String? ?? '') ??
          DateTime.now(),
      note: json['note'] as String?,
    );
  }
}
