import '../models/goal.dart';
import '../models/log_entry.dart';

enum DayState { logged, missed, notRequired }

class StreakResult {
  final int streak;
  final Map<DateTime, DayState> calendar;

  /// Days completed (or units completed for period goals) within the current
  /// phase — drives the home-card progress counter for non-hours goals.
  final int unitsCompletedThisPhase;

  /// Minutes logged today (hours-daily) or this week (hours-weekly).
  /// Zero for non-hours goals.
  final int minutesLoggedThisPeriod;

  const StreakResult({
    required this.streak,
    required this.calendar,
    required this.unitsCompletedThisPhase,
    this.minutesLoggedThisPeriod = 0,
  });
}

/// Pure-Dart streak engine. No Firebase, no Flutter — fully unit-testable.
class StreakEngine {
  /// Compute streak + per-day state across [from] (inclusive) to [today] (inclusive).
  /// Caller passes [today] in the user's local timezone (date-only, time=00:00:00).
  static StreakResult compute({
    required Goal goal,
    required List<LogEntry> logs,
    required DateTime today,
    required DateTime phaseStart,
    DateTime? calendarStart,
  }) {
    final cal = <DateTime, DayState>{};
    final from = _dateOnly(calendarStart ?? phaseStart);
    final tToday = _dateOnly(today);

    // Bucket logs by date and sum minutes per day.
    final loggedDates = <DateTime>{};
    final minutesByDate = <DateTime, int>{};
    for (final l in logs) {
      final d = _dateOnly(l.date);
      loggedDates.add(d);
      if (l.type == LogType.hours && l.durationMinutes != null) {
        minutesByDate[d] = (minutesByDate[d] ?? 0) + l.durationMinutes!;
      }
    }

    // Build calendar map and unit counter.
    int unitsCompleted = 0;
    for (var d = from; !d.isAfter(tToday); d = d.add(const Duration(days: 1))) {
      final s = _stateFor(
        goal: goal,
        date: d,
        today: tToday,
        loggedDates: loggedDates,
        minutesByDate: minutesByDate,
        phaseStart: _dateOnly(phaseStart),
      );
      cal[d] = s;
      if (s == DayState.logged && !d.isBefore(_dateOnly(phaseStart))) {
        unitsCompleted++;
      }
    }

    // Compute current streak by walking backwards from today.
    final streak = _computeStreak(
      goal: goal,
      today: tToday,
      loggedDates: loggedDates,
      minutesByDate: minutesByDate,
    );

    // Minutes-this-period for hours goals.
    int minutesThisPeriod = 0;
    if (goal.schedule is HoursDailySchedule) {
      minutesThisPeriod = minutesByDate[tToday] ?? 0;
    } else if (goal.schedule is HoursWeeklySchedule) {
      final s = goal.schedule as HoursWeeklySchedule;
      final ws = _weekStart(tToday, s.weekStartDay);
      for (var d = ws;
          !d.isAfter(tToday);
          d = d.add(const Duration(days: 1))) {
        minutesThisPeriod += minutesByDate[d] ?? 0;
      }
    }

    return StreakResult(
      streak: streak,
      calendar: cal,
      unitsCompletedThisPhase: unitsCompleted,
      minutesLoggedThisPeriod: minutesThisPeriod,
    );
  }

  // ---- Per-day state ----

  static DayState _stateFor({
    required Goal goal,
    required DateTime date,
    required DateTime today,
    required Set<DateTime> loggedDates,
    required Map<DateTime, int> minutesByDate,
    required DateTime phaseStart,
  }) {
    // Before the phase started → not required.
    if (date.isBefore(phaseStart)) return DayState.notRequired;

    final isFuture = date.isAfter(today);
    if (isFuture) return DayState.notRequired;

    final isToday = date.isAtSameMomentAs(today);
    final schedule = goal.schedule;

    switch (schedule) {
      case DailySchedule():
        if (loggedDates.contains(date)) return DayState.logged;
        return isToday ? DayState.notRequired : DayState.missed;

      case SpecificDaysSchedule(:final days):
        if (!days.contains(date.weekday)) return DayState.notRequired;
        if (loggedDates.contains(date)) return DayState.logged;
        return isToday ? DayState.notRequired : DayState.missed;

      case FrequencyPerWeekSchedule():
        // Any day can count. If logged → Logged. If past and the week's target
        // is already unreachable, mark as Missed; otherwise Not required.
        if (loggedDates.contains(date)) return DayState.logged;
        return isToday ? DayState.notRequired : DayState.missed;

      case OnceAWeekSchedule(:final weekStartDay):
        final ws = _weekStart(date, weekStartDay);
        final we = ws.add(const Duration(days: 6));
        final weekDone = _anyLoggedInRange(loggedDates, ws, we);
        if (loggedDates.contains(date)) return DayState.logged;
        if (weekDone) return DayState.notRequired;
        // Week is unfinished. If the *entire week* is in the past, mark missed.
        if (we.isBefore(today)) return DayState.missed;
        return DayState.notRequired;

      case OnceAMonthSchedule():
        final ms = DateTime(date.year, date.month, 1);
        final me = DateTime(date.year, date.month + 1, 0);
        final monthDone = _anyLoggedInRange(loggedDates, ms, me);
        if (loggedDates.contains(date)) return DayState.logged;
        if (monthDone) return DayState.notRequired;
        if (me.isBefore(today)) return DayState.missed;
        return DayState.notRequired;

      case HoursDailySchedule(:final targetMinutes):
        final m = minutesByDate[date] ?? 0;
        if (m >= targetMinutes) return DayState.logged;
        return isToday ? DayState.notRequired : DayState.missed;

      case HoursWeeklySchedule(:final targetMinutes, :final weekStartDay):
        final ws = _weekStart(date, weekStartDay);
        final we = ws.add(const Duration(days: 6));
        final weekMinutes = _sumMinutesInRange(minutesByDate, ws, we);
        final weekDone = weekMinutes >= targetMinutes;
        if (weekDone) return DayState.logged;
        if (we.isBefore(today)) return DayState.missed;
        return DayState.notRequired;
    }
  }

  // ---- Streak computation ----

  static int _computeStreak({
    required Goal goal,
    required DateTime today,
    required Set<DateTime> loggedDates,
    required Map<DateTime, int> minutesByDate,
  }) {
    final schedule = goal.schedule;

    switch (schedule) {
      case DailySchedule():
        return _streakByDay(
          today: today,
          isUnitMet: (d) => loggedDates.contains(d),
          isUnitExpected: (d) => true,
          todayIsOptional: true,
        );

      case SpecificDaysSchedule(:final days):
        return _streakByDay(
          today: today,
          isUnitMet: (d) => loggedDates.contains(d),
          isUnitExpected: (d) => days.contains(d.weekday),
          todayIsOptional: true,
        );

      case FrequencyPerWeekSchedule():
        return _streakByDay(
          today: today,
          isUnitMet: (d) => loggedDates.contains(d),
          isUnitExpected: (d) => true,
          todayIsOptional: true,
        );

      case OnceAWeekSchedule(:final weekStartDay):
        return _streakByWeek(
          today: today,
          weekStartDay: weekStartDay,
          isUnitMet: (ws, we) => _anyLoggedInRange(loggedDates, ws, we),
        );

      case OnceAMonthSchedule():
        return _streakByMonth(
          today: today,
          isUnitMet: (ms, me) => _anyLoggedInRange(loggedDates, ms, me),
        );

      case HoursDailySchedule(:final targetMinutes):
        return _streakByDay(
          today: today,
          isUnitMet: (d) => (minutesByDate[d] ?? 0) >= targetMinutes,
          isUnitExpected: (d) => true,
          todayIsOptional: true,
        );

      case HoursWeeklySchedule(:final targetMinutes, :final weekStartDay):
        return _streakByWeek(
          today: today,
          weekStartDay: weekStartDay,
          isUnitMet: (ws, we) =>
              _sumMinutesInRange(minutesByDate, ws, we) >= targetMinutes,
        );
    }
  }

  /// Walks scheduled days backward from today.
  /// `todayIsOptional`: today doesn't count as a "miss" if unmet — it's in progress.
  /// Streak = number of "met" days since the last 2-consecutive-misses.
  static int _streakByDay({
    required DateTime today,
    required bool Function(DateTime) isUnitMet,
    required bool Function(DateTime) isUnitExpected,
    required bool todayIsOptional,
  }) {
    int count = 0;
    int consecutiveMisses = 0;
    var d = today;

    // Today special handling.
    if (isUnitExpected(d)) {
      if (isUnitMet(d)) {
        count++;
      } else if (!todayIsOptional) {
        consecutiveMisses = 1;
      }
      // If today is unmet but optional, ignore it (no count, no miss).
    }
    d = d.subtract(const Duration(days: 1));

    // Walk backwards. Hard stop at 5 years to avoid pathological scans.
    final stopAt = today.subtract(const Duration(days: 365 * 5));
    while (d.isAfter(stopAt)) {
      if (isUnitExpected(d)) {
        if (isUnitMet(d)) {
          count++;
          consecutiveMisses = 0;
        } else {
          consecutiveMisses++;
          if (consecutiveMisses >= 2) break;
        }
      }
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  static int _streakByWeek({
    required DateTime today,
    required int weekStartDay,
    required bool Function(DateTime ws, DateTime we) isUnitMet,
  }) {
    int count = 0;
    int misses = 0;
    var ws = _weekStart(today, weekStartDay);
    var we = ws.add(const Duration(days: 6));

    // This week — optional (in progress).
    if (isUnitMet(ws, we)) count++;
    // step to previous week
    ws = ws.subtract(const Duration(days: 7));
    we = ws.add(const Duration(days: 6));

    for (var i = 0; i < 520; i++) {
      // up to ~10 years
      if (isUnitMet(ws, we)) {
        count++;
        misses = 0;
      } else {
        misses++;
        if (misses >= 2) break;
      }
      ws = ws.subtract(const Duration(days: 7));
      we = ws.add(const Duration(days: 6));
    }
    return count;
  }

  static int _streakByMonth({
    required DateTime today,
    required bool Function(DateTime ms, DateTime me) isUnitMet,
  }) {
    int count = 0;
    int misses = 0;
    var ms = DateTime(today.year, today.month, 1);
    var me = DateTime(today.year, today.month + 1, 0);

    if (isUnitMet(ms, me)) count++;
    ms = DateTime(ms.year, ms.month - 1, 1);
    me = DateTime(ms.year, ms.month + 1, 0);

    for (var i = 0; i < 240; i++) {
      // ~20 years
      if (isUnitMet(ms, me)) {
        count++;
        misses = 0;
      } else {
        misses++;
        if (misses >= 2) break;
      }
      ms = DateTime(ms.year, ms.month - 1, 1);
      me = DateTime(ms.year, ms.month + 1, 0);
    }
    return count;
  }

  // ---- Helpers ----

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _weekStart(DateTime d, int weekStartDay) {
    final today = _dateOnly(d);
    final delta = (today.weekday - weekStartDay) % 7;
    return today.subtract(Duration(days: delta));
  }

  static bool _anyLoggedInRange(
    Set<DateTime> loggedDates,
    DateTime from,
    DateTime to,
  ) {
    for (var d = from;
        !d.isAfter(to);
        d = d.add(const Duration(days: 1))) {
      if (loggedDates.contains(d)) return true;
    }
    return false;
  }

  static int _sumMinutesInRange(
    Map<DateTime, int> minutesByDate,
    DateTime from,
    DateTime to,
  ) {
    var s = 0;
    for (var d = from;
        !d.isAfter(to);
        d = d.add(const Duration(days: 1))) {
      s += minutesByDate[d] ?? 0;
    }
    return s;
  }
}
