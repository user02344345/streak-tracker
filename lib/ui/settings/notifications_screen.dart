import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user_settings.dart';
import '../../state/goals_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  UserSettings? _settings;
  final _msg = TextEditingController();
  bool _loaded = false;

  Future<void> _load() async {
    final repo = ref.read(goalRepositoryProvider);
    final s = await repo?.loadSettings();
    setState(() {
      _settings = s ?? const UserSettings(timezone: 'UTC');
      _msg.text = _settings!.defaultReminderMessage;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final repo = ref.read(goalRepositoryProvider);
    final notif = ref.read(notificationServiceProvider);
    if (_settings == null || repo == null) return;
    final next = _settings!.copyWith(defaultReminderMessage: _msg.text);
    await repo.saveSettings(next);
    setState(() => _settings = next);
    // Reschedule for all active goals.
    final goals = ref.read(activeGoalsProvider).asData?.value ?? [];
    await notif.rescheduleAll(goals: goals, settings: next);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      _load();
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Notifications')),
        child: SafeArea(child: Center(child: CupertinoActivityIndicator())),
      );
    }
    final s = _settings!;
    final h = s.defaultReminderMinutesOfDay ~/ 60;
    final m = s.defaultReminderMinutesOfDay % 60;
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Notifications')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(child: Text('Daily reminder')),
                CupertinoSwitch(
                  value: s.defaultReminderEnabled,
                  onChanged: (v) {
                    setState(() => _settings =
                        _settings!.copyWith(defaultReminderEnabled: v));
                    _save();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Default reminder time',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: false,
                initialDateTime: DateTime(2020, 1, 1, h, m),
                onDateTimeChanged: (d) {
                  setState(() => _settings = _settings!.copyWith(
                      defaultReminderMinutesOfDay: d.hour * 60 + d.minute));
                  _save();
                },
              ),
            ),
            const SizedBox(height: 16),
            const Text('Default reminder message',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _msg,
              placeholder: 'e.g. Go to the gym',
              padding: const EdgeInsets.all(12),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            CupertinoButton.filled(
                onPressed: _save, child: const Text('Save')),
            const SizedBox(height: 12),
            const Text(
              'You can override the reminder time and message on a per-goal basis from the goal edit screen.',
              style: TextStyle(
                  color: CupertinoColors.secondaryLabel, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
