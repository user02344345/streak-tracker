import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:go_router/go_router.dart';

import '../../models/user_settings.dart';
import '../../state/auth_provider.dart';
import '../../state/goals_provider.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _newEmail = TextEditingController();
  final _newPw = TextEditingController();
  String? _tz;
  bool _busy = false;
  String? _msg;

  Future<void> _autoDetectTz() async {
    final t = await FlutterTimezone.getLocalTimezone();
    setState(() => _tz = t);
  }

  Future<void> _saveTz() async {
    if (_tz == null) return;
    final repo = ref.read(goalRepositoryProvider);
    final current = await repo?.loadSettings();
    final next = (current ?? UserSettings(timezone: _tz!)).copyWith(timezone: _tz);
    await repo?.saveSettings(next);
    setState(() => _msg = 'Timezone saved');
  }

  Future<void> _deleteAccount() async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
            'This permanently deletes your account, goals, and history.'),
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
    setState(() => _busy = true);
    try {
      final repo = ref.read(goalRepositoryProvider);
      await repo?.deleteAllUserData();
      await ref.read(authServiceProvider).deleteAccount();
      if (mounted) context.go('/login');
    } catch (e) {
      setState(() => _msg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authServiceProvider);
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Account')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Signed in as: ${auth.currentUser?.email ?? '—'}',
                style: const TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 24),
            const Text('Change email',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _newEmail,
              placeholder: 'New email',
              keyboardType: TextInputType.emailAddress,
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 8),
            CupertinoButton.filled(
              onPressed: _busy
                  ? null
                  : () async {
                      try {
                        await auth.updateEmail(_newEmail.text.trim());
                        setState(() => _msg = 'Verification email sent');
                      } catch (e) {
                        setState(() => _msg = 'Error: $e');
                      }
                    },
              child: const Text('Send verification'),
            ),
            const SizedBox(height: 24),
            const Text('Change password',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _newPw,
              placeholder: 'New password',
              obscureText: true,
              padding: const EdgeInsets.all(12),
            ),
            const SizedBox(height: 8),
            CupertinoButton.filled(
              onPressed: _busy
                  ? null
                  : () async {
                      try {
                        await auth.updatePassword(_newPw.text);
                        setState(() => _msg = 'Password updated');
                      } catch (e) {
                        setState(() => _msg = 'Error: $e');
                      }
                    },
              child: const Text('Update password'),
            ),
            const SizedBox(height: 24),
            const Text('Timezone',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text(_tz ?? '(not set)')),
                CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _autoDetectTz,
                    child: const Text('Auto-detect')),
                CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _saveTz,
                    child: const Text('Save')),
              ],
            ),
            const SizedBox(height: 24),
            if (_msg != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_msg!,
                    style: const TextStyle(color: CupertinoColors.systemBlue)),
              ),
            const SizedBox(height: 24),
            CupertinoButton(
              color: CupertinoColors.systemRed,
              onPressed: _busy ? null : _deleteAccount,
              child: const Text('Delete account'),
            ),
          ],
        ),
      ),
    );
  }
}
