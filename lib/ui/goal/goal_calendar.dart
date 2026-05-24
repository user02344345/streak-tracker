import 'package:flutter/cupertino.dart';

import '../../app/theme.dart';
import '../../services/streak_engine.dart';

class GoalCalendar extends StatefulWidget {
  const GoalCalendar({super.key, required this.calendar});
  final Map<DateTime, DayState> calendar;

  @override
  State<GoalCalendar> createState() => _GoalCalendarState();
}

class _GoalCalendarState extends State<GoalCalendar> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = _month.weekday; // Mon=1..Sun=7
    final leading = (firstWeekday - DateTime.monday) % 7;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month - 1, 1);
                }),
                child: const Icon(CupertinoIcons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_monthName(_month.month)} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => setState(() {
                  _month = DateTime(_month.year, _month.month + 1, 1);
                }),
                child: const Icon(CupertinoIcons.chevron_right),
              ),
            ],
          ),
          Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((c) => Expanded(
                      child: Center(
                        child: Text(c,
                            style: const TextStyle(
                                color: CupertinoColors.secondaryLabel,
                                fontSize: 12)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leading + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1,
            ),
            itemBuilder: (_, i) {
              if (i < leading) return const SizedBox.shrink();
              final day = i - leading + 1;
              final date = DateTime(_month.year, _month.month, day);
              final s = widget.calendar[date] ?? DayState.notRequired;
              return _DayCell(day: day, state: s);
            },
          ),
          const SizedBox(height: 12),
          const _Legend(),
        ],
      ),
    );
  }

  String _monthName(int m) =>
      const ['January','February','March','April','May','June','July',
             'August','September','October','November','December'][m - 1];
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.state});
  final int day;
  final DayState state;

  @override
  Widget build(BuildContext context) {
    final isLogged = state == DayState.logged;
    final isMissed = state == DayState.missed;
    return Container(
      decoration: BoxDecoration(
        color: isLogged ? loggedColor : CupertinoColors.systemBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isMissed
              ? missedColor
              : (isLogged ? loggedColor : notRequiredColor),
          width: isMissed ? 1.5 : 1,
        ),
      ),
      child: Center(
        child: Text(
          '$day',
          style: TextStyle(
            color: isLogged
                ? CupertinoColors.white
                : (isMissed ? missedColor : CupertinoColors.label),
            fontWeight: isLogged ? FontWeight.w600 : FontWeight.w400,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _LegendItem(color: loggedColor, label: 'Logged'),
        _LegendItem(color: missedColor, label: 'Missed', outlined: true),
        _LegendItem(color: notRequiredColor, label: 'Not required'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(
      {required this.color, required this.label, this.outlined = false});
  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: outlined ? CupertinoColors.systemBackground : color,
            border: Border.all(color: color, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
