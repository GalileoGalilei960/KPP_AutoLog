enum ReminderUrgency { overdue, warning, normal, completed }

class ServiceReminder {
  final String id;
  final String vehicleId;
  final String title;
  final String? description;
  final int? targetMileage;
  final DateTime? targetDate;
  final int? intervalKm;
  final int? intervalMonths;
  final bool isCompleted;
  final DateTime createdAt;

  const ServiceReminder({
    required this.id,
    required this.vehicleId,
    required this.title,
    this.description,
    this.targetMileage,
    this.targetDate,
    this.intervalKm,
    this.intervalMonths,
    this.isCompleted = false,
    required this.createdAt,
  });

  /// Залишок км до порогу (може бути від'ємним, якщо прострочено)
  int? remainingKm(int currentMileage) {
    if (targetMileage == null) return null;
    return targetMileage! - currentMileage;
  }

  /// Залишок днів до цільової дати (може бути від'ємним, якщо прострочено)
  int? remainingDays([DateTime? now]) {
    if (targetDate == null) return null;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final target = DateTime(targetDate!.year, targetDate!.month, targetDate!.day);
    return target.difference(todayDate).inDays;
  }

  /// Статус терміновості відносно поточного пробігу та дати
  ReminderUrgency urgency(int currentMileage, [DateTime? now]) {
    if (isCompleted) return ReminderUrgency.completed;

    final remKm = remainingKm(currentMileage);
    final remDays = remainingDays(now);

    if ((remKm != null && remKm <= 0) || (remDays != null && remDays < 0)) {
      return ReminderUrgency.overdue;
    }
    if ((remKm != null && remKm <= 1000) || (remDays != null && remDays <= 14)) {
      return ReminderUrgency.warning;
    }
    return ReminderUrgency.normal;
  }

  /// Прогрес від 0.0 до 1.0 до планового ТО
  double progress(int currentMileage, [DateTime? now]) {
    if (isCompleted) return 1.0;
    if (targetMileage != null && intervalKm != null && intervalKm! > 0) {
      final startMileage = targetMileage! - intervalKm!;
      final ratio = (currentMileage - startMileage) / intervalKm!;
      return ratio.clamp(0.0, 1.0);
    }
    if (targetDate != null) {
      final today = now ?? DateTime.now();
      final totalDays = targetDate!.difference(createdAt).inDays;
      if (totalDays > 0) {
        final passed = today.difference(createdAt).inDays;
        return (passed / totalDays).clamp(0.0, 1.0);
      }
      return 1.0;
    }
    return 0.5;
  }

  ServiceReminder copyWith({
    String? id,
    String? vehicleId,
    String? title,
    String? description,
    int? targetMileage,
    DateTime? targetDate,
    int? intervalKm,
    int? intervalMonths,
    bool? isCompleted,
    DateTime? createdAt,
  }) {
    return ServiceReminder(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      title: title ?? this.title,
      description: description ?? this.description,
      targetMileage: targetMileage ?? this.targetMileage,
      targetDate: targetDate ?? this.targetDate,
      intervalKm: intervalKm ?? this.intervalKm,
      intervalMonths: intervalMonths ?? this.intervalMonths,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'title': title,
      'description': description,
      'targetMileage': targetMileage,
      'targetDate': targetDate?.toIso8601String(),
      'intervalKm': intervalKm,
      'intervalMonths': intervalMonths,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ServiceReminder.fromJson(Map<String, dynamic> json) {
    return ServiceReminder(
      id: json['id'] as String? ?? '',
      vehicleId: json['vehicleId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      targetMileage: (json['targetMileage'] as num?)?.toInt(),
      targetDate: json['targetDate'] != null
          ? DateTime.tryParse(json['targetDate'] as String)
          : null,
      intervalKm: (json['intervalKm'] as num?)?.toInt(),
      intervalMonths: (json['intervalMonths'] as num?)?.toInt(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
