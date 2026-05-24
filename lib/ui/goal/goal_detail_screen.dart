import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../state/goals_provider.dart';
import 'celebration_screen.dart';
import 'goal_calendar.dart';
import 'goal_history_view.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalAsync = ref.watch(goalProvider(goalId));
    final streak = ref.watch(streakProvider(goalId));
    final phasesAsync = ref.watch(phasesProvider(goalId));

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(goalAsync.asData?.value?.name ?? 'Goal'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push('/goals/$goalId/edit'),
          child: const Text('Edit'),
        ),
      ),
      child: SafeArea(
        child: goalAsync.when(
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (g) {
            if (g == null) {
              return const Center(child: Text('Goal not found'));
            }

            // Trigger celebration when target reached.
            final completed = (streak?.unitsCompletedThisPhase ?? 0) >=
                g.targetDurationDays;

            return ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(g.name,
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.w700)),
                          ),
                          if ((streak?.streak ?? 0) > 0) ...[
                            const Icon(CupertinoIcons.flame_fill,
                                color: flameColor, size: 22),
                            const SizedBox(width: 4),
                            Text('${streak!.streak}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: flameColor,
                                    fontSize: 20)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(g.schedule.describe(),
                          style: const TextStyle(
                              color: CupertinoColors.secondaryLabel)),
                      const SizedBox(height: 4),
                      Text(
                        '${streak?.unitsCompletedThisPhase ?? 0} of ${g.targetDurationDays} days',
                        style: const TextStyle(
                            color: CupertinoColors.secondaryLabel),
                      ),
                      if (g.reward != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(CupertinoIcons.gift,
                                size: 14,
                                color: CupertinoColors.secondaryLabel),
                            const SizedBox(width: 4),
                            Text(g.reward!,
                                style: const TextStyle(
                                    color: CupertinoColors.secondaryLabel)),
                          ],
                        ),
                      ],
                      if (completed) ...[
                        const SizedBox(height: 16),
                        CupertinoButton.filled(
                          onPressed: () => Navigator.of(context).push(
                            CupertinoPageRoute(
                                builder: (_) => CelebrationScreen(goal: g)),
                          ),
                          child: const Text('Celebrate & continue'),
                        ),
                      ],
                    ],
                  ),
                ),
                if (streak != null) GoalCalendar(calendar: streak.calendar),
                phasesAsync.when(
                  loading: () =>
                      const Padding(padding: EdgeInsets.all(16), child: CupertinoActivityIndicator()),
                  error: (e, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Error loading history: $e')),
                  data: (phases) => GoalHistoryView(phases: phases),
                ),
                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    );
  }
}
