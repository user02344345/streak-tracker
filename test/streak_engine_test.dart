import 'package:flutter_test/flutter_test.dart';
import 'package:streak_tracker/models/goal.dart';
import 'package:streak_tracker/models/log_entry.dart';
import 'package:streak_tracker/services/streak_engine.dart';

DateTime d(int y, int m, int day) => DateTime(y, m, day);

LogEntry tap(DateTime date) => LogEntry(
      id: date.toIso8601String(),
      date: date,
      createdAt: date,
      type: LogType.tap,
    );

LogEntry hours(DateTime date, int minutes) => LogEntry(
      id: '${date.toIso8601String()}-$minutes',
      date: date,
      createdAt: date,
      type: LogType.hours,
      durationMinutes: minutes,
    );

Goal goalFor(Schedule s, {int target = 90, DateTime? start}) => Goal(
      id: 'g1',
      name: 't',
      schedule: s,
      targetDurationDays: target,
      createdAt: start ?? DateTime(2026, 1, 1),
      currentPhaseId: 'p1',
    );

void main() {
  group('Daily streaks', () {
    final today = d(2026, 5, 23);
    final g = goalFor(const DailySchedule());
    final phaseStart = d(2026, 1, 1);

    test('3 consecutive days = streak 3', () {
      final logs = [tap(d(2026, 5, 21)), tap(d(2026, 5, 22)), tap(today)];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('one missed day in middle is forgiven', () {
      // Logged 20, 22, 23. Missed 21 — single miss forgiven.
      final logs = [tap(d(2026, 5, 20)), tap(d(2026, 5, 22)), tap(today)];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('two consecutive misses resets streak', () {
      // Logged 19, 22, 23. Missed 20 + 21 — two in a row, breaks back to 22.
      final logs = [
        tap(d(2026, 5, 19)),
        tap(d(2026, 5, 22)),
        tap(today),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 2);
    });

    test('today unlogged does not break the streak (in progress)', () {
      // 21, 22 logged. 23 (today) not yet logged.
      final logs = [tap(d(2026, 5, 21)), tap(d(2026, 5, 22))];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 2);
    });
  });

  group('Specific-day streaks (Mon/Wed/Fri)', () {
    // 2026-05-23 is a Saturday. So scheduled prev days: Fri 22, Wed 20, Mon 18.
    final today = d(2026, 5, 23);
    final mwf = SpecificDaysSchedule(days: {1, 3, 5});
    final g = goalFor(mwf);
    final phaseStart = d(2026, 1, 1);

    test('Mon+Wed+Fri all logged → streak 3', () {
      final logs = [
        tap(d(2026, 5, 18)),
        tap(d(2026, 5, 20)),
        tap(d(2026, 5, 22)),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('non-scheduled days do not affect streak', () {
      // No log on Sun/Tue/Thu — but those aren't scheduled, no effect.
      final logs = [
        tap(d(2026, 5, 18)),
        tap(d(2026, 5, 20)),
        tap(d(2026, 5, 22)),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('missing two scheduled days in a row resets', () {
      // Logged Mon 11. Missed Wed 13 + Fri 15. Logged Mon 18, Wed 20, Fri 22.
      final logs = [
        tap(d(2026, 5, 11)),
        tap(d(2026, 5, 18)),
        tap(d(2026, 5, 20)),
        tap(d(2026, 5, 22)),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('one missed scheduled day is forgiven', () {
      // Logged Mon 11, Wed 13. Missed Fri 15. Logged Mon 18, Wed 20, Fri 22.
      final logs = [
        tap(d(2026, 5, 11)),
        tap(d(2026, 5, 13)),
        tap(d(2026, 5, 18)),
        tap(d(2026, 5, 20)),
        tap(d(2026, 5, 22)),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 5);
    });
  });

  group('Hours daily', () {
    final today = d(2026, 5, 23);
    final g = goalFor(const HoursDailySchedule(targetMinutes: 120));
    final phaseStart = d(2026, 1, 1);

    test('hit target three days in a row → streak 3', () {
      final logs = [
        hours(d(2026, 5, 21), 130),
        hours(d(2026, 5, 22), 60),
        hours(d(2026, 5, 22), 70),
        hours(today, 120),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
      expect(r.minutesLoggedThisPeriod, 120);
    });

    test('short day under target counts as miss; single miss forgiven', () {
      final logs = [
        hours(d(2026, 5, 21), 120),
        hours(d(2026, 5, 22), 30), // miss
        hours(today, 120),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 2);
    });

    test('two short days in a row resets', () {
      final logs = [
        hours(d(2026, 5, 19), 120),
        hours(d(2026, 5, 20), 30),
        hours(d(2026, 5, 21), 30),
        hours(d(2026, 5, 22), 120),
        hours(today, 120),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 2);
    });
  });

  group('Hours weekly', () {
    // 2026-05-23 = Saturday. Week starts Mon.
    final today = d(2026, 5, 23);
    final g = goalFor(
        const HoursWeeklySchedule(targetMinutes: 300, weekStartDay: 1));
    final phaseStart = d(2026, 1, 1);

    test('three weeks of target → streak 3', () {
      final logs = [
        hours(d(2026, 5, 4), 300), // wk of May 4
        hours(d(2026, 5, 11), 300), // wk of May 11
        hours(d(2026, 5, 18), 300), // current wk
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
      expect(r.minutesLoggedThisPeriod, 300);
    });

    test('two consecutive failed weeks resets', () {
      final logs = [
        hours(d(2026, 4, 13), 300), // ok
        hours(d(2026, 4, 20), 100), // fail
        hours(d(2026, 4, 27), 100), // fail
        hours(d(2026, 5, 4), 300), // ok
        hours(d(2026, 5, 11), 300), // ok
        hours(d(2026, 5, 18), 300), // ok
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });

    test('one failed week forgiven', () {
      final logs = [
        hours(d(2026, 4, 27), 300),
        hours(d(2026, 5, 4), 100), // fail single
        hours(d(2026, 5, 11), 300),
        hours(d(2026, 5, 18), 300),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });
  });

  group('Once a week', () {
    final today = d(2026, 5, 23);
    final g = goalFor(const OnceAWeekSchedule(weekStartDay: 1));
    final phaseStart = d(2026, 1, 1);

    test('three logged weeks → streak 3', () {
      final logs = [
        tap(d(2026, 5, 6)),
        tap(d(2026, 5, 14)),
        tap(d(2026, 5, 22)),
      ];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.streak, 3);
    });
  });

  group('Calendar states', () {
    final today = d(2026, 5, 23);
    final g = goalFor(SpecificDaysSchedule(days: {1, 3, 5})); // MWF
    final phaseStart = d(2026, 5, 18);

    test('logged scheduled day → Logged; missed scheduled day → Missed; '
        'non-scheduled → NotRequired', () {
      final logs = [tap(d(2026, 5, 18)), tap(d(2026, 5, 22))];
      final r = StreakEngine.compute(
        goal: g, logs: logs, today: today, phaseStart: phaseStart);
      expect(r.calendar[d(2026, 5, 18)], DayState.logged); // Mon
      expect(r.calendar[d(2026, 5, 19)], DayState.notRequired); // Tue
      expect(r.calendar[d(2026, 5, 20)], DayState.missed); // Wed
      expect(r.calendar[d(2026, 5, 21)], DayState.notRequired); // Thu
      expect(r.calendar[d(2026, 5, 22)], DayState.logged); // Fri
      expect(r.calendar[d(2026, 5, 23)], DayState.notRequired); // Sat
    });
  });
}
