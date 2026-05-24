import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../models/goal.dart';
import '../../state/goals_provider.dart';

class CelebrationScreen extends ConsumerStatefulWidget {
  const CelebrationScreen({super.key, required this.goal});
  final Goal goal;

  @override
  ConsumerState<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends ConsumerState<CelebrationScreen> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _reward = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = widget.goal.name;
    _target.text = widget.goal.targetDurationDays.toString();
    _reward.text = widget.goal.reward ?? '';
  }

  Future<void> _continueGoal() async {
    final repo = ref.read(goalRepositoryProvider);
    if (repo == null) return;
    await repo.continueGoal(
      goal: widget.goal,
      newName: _name.text.trim(),
      newSchedule: widget.goal.schedule,
      newTargetDurationDays: int.tryParse(_target.text) ?? widget.goal.targetDurationDays,
      newReward: _reward.text.trim().isEmpty ? null : _reward.text.trim(),
    );
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 40),
            const Icon(CupertinoIcons.flame_fill, size: 96, color: flameColor),
            const SizedBox(height: 16),
            const Text('You did it!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'You completed "${widget.goal.name}".',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: CupertinoColors.secondaryLabel, fontSize: 16),
            ),
            const SizedBox(height: 32),
            const Text('Continue this goal',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text(
              'Start a new phase. Your streak stats carry over.',
              style: TextStyle(
                  color: CupertinoColors.secondaryLabel, fontSize: 13),
            ),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _name,
              placeholder: 'Habit name',
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _target,
              keyboardType: TextInputType.number,
              placeholder: 'Target days',
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _reward,
              placeholder: 'Reward (optional)',
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              onPressed: _continueGoal,
              child: const Text('Continue goal'),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              onPressed: () async {
                final repo = ref.read(goalRepositoryProvider);
                await repo?.archiveGoal(widget.goal.id);
                if (mounted) context.go('/');
              },
              child: const Text("I'm done — archive it"),
            ),
          ],
        ),
      ),
    );
  }
}
