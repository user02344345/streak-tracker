import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import '../../models/goal.dart';

class GoalHistoryView extends StatelessWidget {
  const GoalHistoryView({super.key, required this.phases});
  final List<GoalPhase> phases;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat.yMMMd();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('History',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          for (var i = 0; i < phases.length; i++) ...[
            _phaseSection(phases[i], i + 1, fmt),
            if (i < phases.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(),
              ),
          ],
          if (phases.isEmpty)
            const Text('No history yet.',
                style: TextStyle(color: CupertinoColors.secondaryLabel)),
        ],
      ),
    );
  }

  Widget _phaseSection(GoalPhase p, int n, DateFormat fmt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Phase $n · ${p.name}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(
          'Started ${fmt.format(p.startedAt)}'
          '${p.completedAt != null ? ' · Completed ${fmt.format(p.completedAt!)}' : ' · In progress'}',
          style: const TextStyle(
              color: CupertinoColors.secondaryLabel, fontSize: 13),
        ),
        Text('Target: ${p.targetDurationDays} days',
            style: const TextStyle(
                color: CupertinoColors.secondaryLabel, fontSize: 13)),
        if (p.reward != null)
          Text('Reward: ${p.reward}',
              style: const TextStyle(
                  color: CupertinoColors.secondaryLabel, fontSize: 13)),
        if (p.edits.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text('Edits:', style: TextStyle(fontWeight: FontWeight.w500)),
          for (final e in p.edits)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 2),
              child: Text(
                '• ${e['field']}: ${e['from']} → ${e['to']}',
                style: const TextStyle(fontSize: 13),
              ),
            ),
        ],
      ],
    );
  }
}
