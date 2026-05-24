import 'package:cloud_firestore/cloud_firestore.dart';

/// All schedule types from spec §3.
enum ScheduleType {
  daily,
  specificDays,
  frequencyPerWeek,
  onceAWeek,
  onceAMonth,
  hoursDaily,
  hoursWeekly,
}

/// Weekday encoding matches Dart's `DateTime.weekday`: Mon=1 … Sun=7.
sealed class Schedule {
  const Schedule();

  ScheduleType get type;

  Map<String, dynamic> toJson();

  static Schedule fromJson(Map<String, dynamic> j) {
    final t = ScheduleType.values.byName(j['type'] as String);
    switch (t) {
      case ScheduleType.daily:
        return const DailySchedule();
      case ScheduleType.specificDays:
        return SpecificDaysSchedule(
          days: (j['days'] as List).cast<int>().toSet(),
        );
      case ScheduleType.frequencyPerWeek:
        return FrequencyPerWeekSchedule(
          timesPerWeek: j['timesPerWeek'] as int,
          weekStartDay: j['weekStartDay'] as int? ?? DateTime.monday,
        );
      case ScheduleType.onceAWeek:
        return OnceAWeekSchedule(
          weekStartDay: j['weekStartDay'] as int? ?? DateTime.monday,
        );
      case ScheduleType.onceAMonth:
        return const OnceAMonthSchedule();
      case ScheduleType.hoursDaily:
        return HoursDailySchedule(
          targetMinutes: j['targetMinutes'] as int,
        );
      case ScheduleType.hoursWeekly:
        return HoursWeeklySchedule(
          targetMinutes: j['targetMinutes'] as int,
          weekStartDay: j['weekStartDay'] as int? ?? DateTime.monday,
        );
    }
  }

  /// Display string matching spec §9 subtitles.
  String describe();

  /// True if this goal type uses hours logging instead of tap logging.
  bool get isHoursBased =>
      type == ScheduleType.hoursDaily || type == ScheduleType.hoursWeekly;
}

class DailySchedule extends Schedule {
  const DailySchedule();
  @override
  ScheduleType get type => ScheduleType.daily;
  @override
  Map<String, dynamic> toJson() => {'type': type.name};
  @override
  String describe() => 'Daily';
}

class SpecificDaysSchedule extends Schedule {
  /// Mon=1 … Sun=7.
  final Set<int> days;
  const SpecificDaysSchedule({required this.days});
  @override
  ScheduleType get type => ScheduleType.specificDays;
  @override
  Map<String, dynamic> toJson() => {'type': type.name, 'days': days.toList()..sort()};
  @override
  String describe() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sorted = days.toList()..sort();
    return '${sorted.map((d) => names[d - 1]).join(', ')} / week';
  }
}

class FrequencyPerWeekSchedule extends Schedule {
  final int timesPerWeek;
  final int weekStartDay;
  const FrequencyPerWeekSchedule({
    required this.timesPerWeek,
    this.weekStartDay = DateTime.monday,
  });
  @override
  ScheduleType get type => ScheduleType.frequencyPerWeek;
  @override
  Map<String, dynamic> toJson() => {
        'type': type.name,
        'timesPerWeek': timesPerWeek,
        'weekStartDay': weekStartDay,
      };
  @override
  String describe() => '$timesPerWeek days / week';
}

class OnceAWeekSchedule extends Schedule {
  final int weekStartDay;
  const OnceAWeekSchedule({this.weekStartDay = DateTime.monday});
  @override
  ScheduleType get type => ScheduleType.onceAWeek;
  @override
  Map<String, dynamic> toJson() => {'type': type.name, 'weekStartDay': weekStartDay};
  @override
  String describe() => 'Once a week';
}

class OnceAMonthSchedule extends Schedule {
  const OnceAMonthSchedule();
  @override
  ScheduleType get type => ScheduleType.onceAMonth;
  @override
  Map<String, dynamic> toJson() => {'type': type.name};
  @override
  String describe() => 'Once a month';
}

class HoursDailySchedule extends Schedule {
  final int targetMinutes;
  const HoursDailySchedule({required this.targetMinutes});
  @override
  ScheduleType get type => ScheduleType.hoursDaily;
  @override
  Map<String, dynamic> toJson() => {'type': type.name, 'targetMinutes': targetMinutes};
  @override
  String describe() {
    final h = targetMinutes ~/ 60;
    final m = targetMinutes % 60;
    final parts = <String>[];
    if (h > 0) parts.add('$h hr${h == 1 ? '' : 's'}');
    if (m > 0) parts.add('$m min');
    return '${parts.join(' ')} / day';
  }
}

class HoursWeeklySchedule extends Schedule {
  final int targetMinutes;
  final int weekStartDay;
  const HoursWeeklySchedule({
    required this.targetMinutes,
    this.weekStartDay = DateTime.monday,
  });
  @override
  ScheduleType get type => ScheduleType.hoursWeekly;
  @override
  Map<String, dynamic> toJson() => {
        'type': type.name,
        'targetMinutes': targetMinutes,
        'weekStartDay': weekStartDay,
      };
  @override
  String describe() {
    final h = targetMinutes ~/ 60;
    final m = targetMinutes % 60;
    final parts = <String>[];
    if (h > 0) parts.add('$h hr${h == 1 ? '' : 's'}');
    if (m > 0) parts.add('$m min');
    return '${parts.join(' ')} / week';
  }
}

/// Optional per-goal notification override (spec §8).
class ReminderOverride {
  final bool enabled;

  /// Minutes since midnight (e.g. 8*60 = 8:00 AM). Null = use default time.
  final int? minutesOfDay;
  final String? message;

  const ReminderOverride({
    required this.enabled,
    this.minutesOfDay,
    this.message,
  });

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        if (minutesOfDay != null) 'minutesOfDay': minutesOfDay,
        if (message != null) 'message': message,
      };

  factory ReminderOverride.fromJson(Map<String, dynamic> j) => ReminderOverride(
        enabled: j['enabled'] as bool? ?? false,
        minutesOfDay: j['minutesOfDay'] as int?,
        message: j['message'] as String?,
      );
}

/// A goal "phase" — a target-duration cycle. New phases are appended when a
/// completed goal is continued (spec §5).
class GoalPhase {
  final String id;
  final String name;
  final int targetDurationDays;
  final String? reward;
  final DateTime startedAt;
  final DateTime? completedAt;

  /// Mid-goal edits recorded for history (spec §5 + §6).
  final List<Map<String, dynamic>> edits;

  const GoalPhase({
    required this.id,
    required this.name,
    required this.targetDurationDays,
    required this.startedAt,
    this.reward,
    this.completedAt,
    this.edits = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'targetDurationDays': targetDurationDays,
        if (reward != null) 'reward': reward,
        'startedAt': Timestamp.fromDate(startedAt),
        if (completedAt != null) 'completedAt': Timestamp.fromDate(completedAt!),
        'edits': edits,
      };

  factory GoalPhase.fromJson(Map<String, dynamic> j) => GoalPhase(
        id: j['id'] as String,
        name: j['name'] as String,
        targetDurationDays: j['targetDurationDays'] as int,
        reward: j['reward'] as String?,
        startedAt: (j['startedAt'] as Timestamp).toDate(),
        completedAt: (j['completedAt'] as Timestamp?)?.toDate(),
        edits: (j['edits'] as List? ?? const [])
            .cast<Map<String, dynamic>>(),
      );

  GoalPhase copyWith({
    String? name,
    int? targetDurationDays,
    String? reward,
    DateTime? completedAt,
    List<Map<String, dynamic>>? edits,
  }) =>
      GoalPhase(
        id: id,
        name: name ?? this.name,
        targetDurationDays: targetDurationDays ?? this.targetDurationDays,
        reward: reward ?? this.reward,
        startedAt: startedAt,
        completedAt: completedAt ?? this.completedAt,
        edits: edits ?? this.edits,
      );
}

class Goal {
  final String id;
  final String name;
  final Schedule schedule;
  final int targetDurationDays;
  final String? reward;
  final DateTime createdAt;
  final DateTime? archivedAt;
  final String currentPhaseId;
  final ReminderOverride? reminderOverride;

  const Goal({
    required this.id,
    required this.name,
    required this.schedule,
    required this.targetDurationDays,
    required this.createdAt,
    required this.currentPhaseId,
    this.reward,
    this.archivedAt,
    this.reminderOverride,
  });

  bool get isArchived => archivedAt != null;

  Map<String, dynamic> toJson() => {
        'name': name,
        'schedule': schedule.toJson(),
        'targetDurationDays': targetDurationDays,
        if (reward != null) 'reward': reward,
        'createdAt': Timestamp.fromDate(createdAt),
        if (archivedAt != null) 'archivedAt': Timestamp.fromDate(archivedAt!),
        'currentPhaseId': currentPhaseId,
        if (reminderOverride != null)
          'reminderOverride': reminderOverride!.toJson(),
      };

  factory Goal.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    final j = snap.data()!;
    return Goal(
      id: snap.id,
      name: j['name'] as String,
      schedule: Schedule.fromJson(Map<String, dynamic>.from(j['schedule'])),
      targetDurationDays: j['targetDurationDays'] as int,
      reward: j['reward'] as String?,
      createdAt: (j['createdAt'] as Timestamp).toDate(),
      archivedAt: (j['archivedAt'] as Timestamp?)?.toDate(),
      currentPhaseId: j['currentPhaseId'] as String,
      reminderOverride: j['reminderOverride'] == null
          ? null
          : ReminderOverride.fromJson(
              Map<String, dynamic>.from(j['reminderOverride'])),
    );
  }

  Goal copyWith({
    String? name,
    Schedule? schedule,
    int? targetDurationDays,
    String? reward,
    DateTime? archivedAt,
    String? currentPhaseId,
    ReminderOverride? reminderOverride,
    bool clearArchived = false,
    bool clearReminderOverride = false,
  }) =>
      Goal(
        id: id,
        name: name ?? this.name,
        schedule: schedule ?? this.schedule,
        targetDurationDays: targetDurationDays ?? this.targetDurationDays,
        reward: reward ?? this.reward,
        createdAt: createdAt,
        archivedAt: clearArchived ? null : (archivedAt ?? this.archivedAt),
        currentPhaseId: currentPhaseId ?? this.currentPhaseId,
        reminderOverride: clearReminderOverride
            ? null
            : (reminderOverride ?? this.reminderOverride),
      );
}
