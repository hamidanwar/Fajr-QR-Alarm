class AlarmHistoryEntry {
  const AlarmHistoryEntry({
    required this.id,
    required this.scheduledAt,
    required this.success,
    required this.difficulty,
    this.completedAt,
    this.wakeDelayMinutes = 0,
    this.usedBackupAlarm = false,
  });

  final String id;
  final DateTime scheduledAt;
  final DateTime? completedAt;
  final bool success;
  final String difficulty;
  final int wakeDelayMinutes;
  final bool usedBackupAlarm;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'scheduledAt': scheduledAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'success': success,
      'difficulty': difficulty,
      'wakeDelayMinutes': wakeDelayMinutes,
      'usedBackupAlarm': usedBackupAlarm,
    };
  }

  factory AlarmHistoryEntry.fromJson(
      Map<String, dynamic> json,
      ) {
    return AlarmHistoryEntry(
      id: json['id'] as String,
      scheduledAt: DateTime.parse(
        json['scheduledAt'] as String,
      ),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(
        json['completedAt'] as String,
      ),
      success: json['success'] as bool? ?? false,
      difficulty:
      json['difficulty'] as String? ?? 'easy',
      wakeDelayMinutes:
      json['wakeDelayMinutes'] as int? ?? 0,
      usedBackupAlarm:
      json['usedBackupAlarm'] as bool? ?? false,
    );
  }
}