class UserProfile {
  const UserProfile({
    required this.name,
    required this.birthDate,
  });

  final String name;
  final DateTime birthDate;

  int get age {
    final now = DateTime.now();
    var years = now.year - birthDate.year;
    final hasHadBirthday =
        now.month > birthDate.month ||
        (now.month == birthDate.month && now.day >= birthDate.day);
    if (!hasHadBirthday) {
      years -= 1;
    }
    return years;
  }

  String get formattedDob {
    final d = birthDate.day.toString().padLeft(2, '0');
    final m = birthDate.month.toString().padLeft(2, '0');
    final y = birthDate.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'birthDate': birthDate.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? '',
      birthDate:
          DateTime.tryParse(json['birthDate'] as String? ?? '') ??
          DateTime(2000, 1, 1),
    );
  }
}
