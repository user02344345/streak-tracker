import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../models/goal.dart';
import '../../models/log_entry.dart';
import '../../services/streak_engine.dart';
import '../../state/goals_provider.dart';
import '../goal/log_hours_sheet.dart';

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.goal, required this.onTapDetail});
  final Goal goal;
  final VoidCallback onTapDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider(goal.id));
    final logsAsync = ref.watch(logsProvider(goal.id));
    final logs = logsAsync.asData?.value ?? const <LogEntry>[];
    final loggedToday = _hasLogToday(logs);

    return GestureDetector(
      onLongPress: onTapDetail,
      onTap: () => _onTap(context, ref),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: loggedToday
              ? CupertinoColors.systemGrey3
              : CupertinoColors.systemBackground,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          goal.name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if ((streak?.streak ?? 0) > 0) ...[
                        const SizedBox(width: 8),
                        const Icon(CupertinoIcons.flame_fill,
                            color: flameColor, size: 18),
                        const SizedBox(width: 2),
                        Text('${streak!.streak}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: flameColor)),
                      ],
                    ],
                  ),
                ),
                Text(
                  _progressText(streak),
                  style: const TextStyle(
                      color: CupertinoColors.secondaryLabel,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              goal.schedule.describe(),
              style: const TextStyle(
                  color: CupertinoColors.secondaryLabel, fontSize: 14),
            ),
            if (goal.reward != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(CupertinoIcons.gift,
                      size: 14, color: CupertinoColors.secondaryLabel),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      goal.reward!,
                      style: const TextStyle(
                          fontSize: 13, color: CupertinoColors.secondaryLabel),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            _todayStatus(loggedToday),
          ],
        ),
      ),
    );
  }

  bool _hasLogToday(List<LogEntry> logs) {
    final today = DateTime.now();
    final today0 = DateTime(today.year, today.month, today.day);
    return logs.any((l) {
      final d = l.date;
      return DateTime(d.year, d.month, d.day) == today0;
    });
  }

  Widget _todayStatus(bool hasLog) {
    final txt = goal.schedule.isHoursBased
        ? (hasLog ? 'Tap to add more time' : 'Tap to log time')
        : (hasLog ? 'Logged today · tap to undo' : 'Tap to log today');
    return Text(txt,
        style: const TextStyle(
            fontSize: 12, color: CupertinoColors.tertiaryLabel));
  }

  String _progressText(StreakResult? r) {
    if (r == null) return '';
    final schedule = goal.schedule;
    if (schedule is HoursDailySchedule) {
      return '${_formatMin(r.minutesLoggedThisPeriod)} of ${_formatMin(schedule.targetMinutes)}';
    }
    if (schedule is HoursWeeklySchedule) {
      return '${_formatMin(r.minutesLoggedThisPeriod)} of ${_formatMin(schedule.targetMinutes)}';
    }
    return '${r.unitsCompletedThisPhase} of ${goal.targetDurationDays} days';
  }

  String _formatMin(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    if (m == 0) return '$h hrs';
    if (h == 0) return '$m min';
    return '${(min / 60).toStringAsFixed(1)} hrs';
  }

  Future<void> _onTap(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(goalRepositoryProvider);
    if (repo == null) return;
    if (goal.schedule.isHoursBased) {
      await showCupertinoModalPopup<void>(
        context: context,
        builder: (_) => LogHoursSheet(goalId: goal.id),
      );
    } else {
      await repo.toggleTapLog(goalId: goal.id, date: DateTime.now());
    }
  }
}
