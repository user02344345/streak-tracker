import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/goal.dart';
import '../../state/goals_provider.dart';

/// Used for both create (goalId == null) and edit (goalId provided).
class GoalFormScreen extends ConsumerStatefulWidget {
  const GoalFormScreen({super.key, this.goalId});
  final String? goalId;

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  final _name = TextEditingController();
  final _reward = TextEditingController();
  final _targetDurationDays = TextEditingController(text: '90');
  final _hoursH = TextEditingController(text: '1');
  final _hoursM = TextEditingController(text: '0');
  final _freqPerWeek = TextEditingController(text: '3');

  ScheduleType _type = ScheduleType.daily;
  final Set<int> _specificDays = {1, 3, 5};
  int _weekStartDay = DateTime.monday;

  bool _loaded = false;
  Goal? _existing;

  @override
  void initState() {
    super.initState();
    if (widget.goalId == null) _loaded = true;
  }

  void _loadExisting(Goal g) {
    if (_loaded) return;
    _loaded = true;
    _existing = g;
    _name.text = g.name;
    _reward.text = g.reward ?? '';
    _targetDurationDays.text = g.targetDurationDays.toString();
    _type = g.schedule.type;
    switch (g.schedule) {
      case SpecificDaysSchedule(:final days):
        _specificDays
          ..clear()
          ..addAll(days);
      case FrequencyPerWeekSchedule(:final timesPerWeek, :final weekStartDay):
        _freqPerWeek.text = timesPerWeek.toString();
        _weekStartDay = weekStartDay;
      case OnceAWeekSchedule(:final weekStartDay):
        _weekStartDay = weekStartDay;
      case HoursDailySchedule(:final targetMinutes):
        _hoursH.text = (targetMinutes ~/ 60).toString();
        _hoursM.text = (targetMinutes % 60).toString();
      case HoursWeeklySchedule(:final targetMinutes, :final weekStartDay):
        _hoursH.text = (targetMinutes ~/ 60).toString();
        _hoursM.text = (targetMinutes % 60).toString();
        _weekStartDay = weekStartDay;
      default:
        break;
    }
  }

  Schedule _buildSchedule() {
    final h = int.tryParse(_hoursH.text) ?? 0;
    final m = int.tryParse(_hoursM.text) ?? 0;
    final mins = h * 60 + m;
    switch (_type) {
      case ScheduleType.daily:
        return const DailySchedule();
      case ScheduleType.specificDays:
        return SpecificDaysSchedule(days: _specificDays);
      case ScheduleType.frequencyPerWeek:
        return FrequencyPerWeekSchedule(
          timesPerWeek: int.tryParse(_freqPerWeek.text) ?? 3,
          weekStartDay: _weekStartDay,
        );
      case ScheduleType.onceAWeek:
        return OnceAWeekSchedule(weekStartDay: _weekStartDay);
      case ScheduleType.onceAMonth:
        return const OnceAMonthSchedule();
      case ScheduleType.hoursDaily:
        return HoursDailySchedule(targetMinutes: mins);
      case ScheduleType.hoursWeekly:
        return HoursWeeklySchedule(
            targetMinutes: mins, weekStartDay: _weekStartDay);
    }
  }

  Future<void> _save() async {
    final repo = ref.read(goalRepositoryProvider);
    if (repo == null) return;
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final schedule = _buildSchedule();
    final reward = _reward.text.trim().isEmpty ? null : _reward.text.trim();
    final target = int.tryParse(_targetDurationDays.text) ?? 90;

    if (_existing == null) {
      await repo.createGoal(
        name: name,
        schedule: schedule,
        targetDurationDays: target,
        reward: reward,
      );
    } else {
      await repo.updateGoal(
        existing: _existing!,
        name: name,
        schedule: schedule,
        targetDurationDays: target,
        reward: reward,
      );
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.goalId != null && !_loaded) {
      final goalAsync = ref.watch(goalProvider(widget.goalId!));
      final g = goalAsync.asData?.value;
      if (g != null) _loadExisting(g);
    }

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(_existing == null ? 'New goal' : 'Edit goal'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _save,
          child: const Text('Save'),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _label('Name'),
            CupertinoTextField(
              controller: _name,
              placeholder: 'e.g. Go to the gym',
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 20),
            _label('Schedule'),
            _scheduleTypePicker(),
            const SizedBox(height: 12),
            _scheduleConfig(),
            const SizedBox(height: 20),
            _label('Target duration (days)'),
            CupertinoTextField(
              controller: _targetDurationDays,
              keyboardType: TextInputType.number,
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 20),
            _label('Reward (optional)'),
            CupertinoTextField(
              controller: _reward,
              placeholder: 'e.g. Buy a new laptop',
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 30),
            if (_existing != null)
              Column(
                children: [
                  CupertinoButton(
                    color: CupertinoColors.systemOrange,
                    onPressed: () async {
                      final repo = ref.read(goalRepositoryProvider);
                      await repo?.archiveGoal(_existing!.id);
                      if (mounted) context.go('/');
                    },
                    child: const Text('Archive'),
                  ),
                  const SizedBox(height: 8),
                  CupertinoButton(
                    color: CupertinoColors.systemRed,
                    onPressed: _confirmDelete,
                    child: const Text('Delete permanently'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s,
            style: const TextStyle(
                color: CupertinoColors.secondaryLabel,
                fontWeight: FontWeight.w500)),
      );

  Widget _scheduleTypePicker() {
    return CupertinoSlidingSegmentedControl<ScheduleType>(
      groupValue: _type,
      onValueChanged: (v) {
        if (v != null) setState(() => _type = v);
      },
      children: const {
        ScheduleType.daily: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Daily')),
        ScheduleType.specificDays: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Days')),
        ScheduleType.frequencyPerWeek: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('X/wk')),
        ScheduleType.onceAWeek: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Wkly')),
        ScheduleType.onceAMonth: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Mthly')),
        ScheduleType.hoursDaily: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Hrs/d')),
        ScheduleType.hoursWeekly: Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Hrs/w')),
      },
    );
  }

  Widget _scheduleConfig() {
    switch (_type) {
      case ScheduleType.specificDays:
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return Wrap(
          spacing: 6,
          children: List.generate(7, (i) {
            final wd = i + 1;
            final on = _specificDays.contains(wd);
            return GestureDetector(
              onTap: () => setState(() {
                if (on) {
                  _specificDays.remove(wd);
                } else {
                  _specificDays.add(wd);
                }
              }),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: on
                      ? CupertinoColors.activeBlue
                      : CupertinoColors.systemGrey5,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  names[i],
                  style: TextStyle(
                    color: on ? CupertinoColors.white : CupertinoColors.label,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }),
        );
      case ScheduleType.frequencyPerWeek:
        return Row(
          children: [
            SizedBox(
              width: 80,
              child: CupertinoTextField(
                controller: _freqPerWeek,
                keyboardType: TextInputType.number,
                padding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(width: 8),
            const Text('days / week'),
          ],
        );
      case ScheduleType.hoursDaily:
      case ScheduleType.hoursWeekly:
        return Row(
          children: [
            SizedBox(
              width: 60,
              child: CupertinoTextField(
                controller: _hoursH,
                keyboardType: TextInputType.number,
                padding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(width: 4),
            const Text('h'),
            const SizedBox(width: 12),
            SizedBox(
              width: 60,
              child: CupertinoTextField(
                controller: _hoursM,
                keyboardType: TextInputType.number,
                padding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(width: 4),
            const Text('min'),
            const SizedBox(width: 12),
            Text(_type == ScheduleType.hoursDaily ? '/ day' : '/ week'),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete this goal?'),
        content: const Text('All logs and history will be permanently removed.'),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    final repo = ref.read(goalRepositoryProvider);
    await repo?.deleteGoal(_existing!.id);
    if (mounted) context.go('/');
  }
}
