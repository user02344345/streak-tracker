import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/goals_provider.dart';

/// Modal sheet for hours-based logging. Allows retroactive logging up to 7 days
/// back per spec §3.
class LogHoursSheet extends ConsumerStatefulWidget {
  const LogHoursSheet({super.key, required this.goalId});
  final String goalId;

  @override
  ConsumerState<LogHoursSheet> createState() => _LogHoursSheetState();
}

class _LogHoursSheetState extends ConsumerState<LogHoursSheet> {
  final _h = TextEditingController(text: '0');
  final _m = TextEditingController(text: '30');
  DateTime _date = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final mins =
        (int.tryParse(_h.text) ?? 0) * 60 + (int.tryParse(_m.text) ?? 0);
    final earliest = DateTime.now().subtract(const Duration(days: 7));
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      color: CupertinoColors.systemBackground,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    child: const Text('Cancel'),
                  ),
                  const Text('Log time',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  CupertinoButton(
                    onPressed: mins > 0
                        ? () async {
                            final repo = ref.read(goalRepositoryProvider);
                            await repo?.addHoursLog(
                                goalId: widget.goalId,
                                date: _date,
                                minutes: mins);
                            if (mounted) Navigator.of(context).pop();
                          }
                        : null,
                    padding: EdgeInsets.zero,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 70,
                    child: CupertinoTextField(
                      controller: _h,
                      keyboardType: TextInputType.number,
                      padding: const EdgeInsets.all(12),
                      onChanged: (_) => setState(() {}),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('h', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 70,
                    child: CupertinoTextField(
                      controller: _m,
                      keyboardType: TextInputType.number,
                      padding: const EdgeInsets.all(12),
                      onChanged: (_) => setState(() {}),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('min', style: TextStyle(fontSize: 18)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CupertinoButton(
              onPressed: () => showCupertinoModalPopup<void>(
                context: context,
                builder: (_) => Container(
                  height: 260,
                  color: CupertinoColors.systemBackground,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: _date,
                    minimumDate: earliest,
                    maximumDate: DateTime.now(),
                    onDateTimeChanged: (d) => setState(() => _date = d),
                  ),
                ),
              ),
              child: Text(_isToday(_date)
                  ? 'Today'
                  : '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}'),
            ),
            const SizedBox(height: 8),
            const Text('You can log up to 7 days back.',
                style: TextStyle(
                    color: CupertinoColors.secondaryLabel, fontSize: 12)),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }
}
