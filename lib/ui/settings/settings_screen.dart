import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Settings')),
      child: SafeArea(
        child: ListView(
          children: [
            _SettingsRow(
              label: 'Account',
              icon: CupertinoIcons.person,
              onTap: () => context.push('/settings/account'),
            ),
            _SettingsRow(
              label: 'Notifications',
              icon: CupertinoIcons.bell,
              onTap: () => context.push('/settings/notifications'),
            ),
            const SizedBox(height: 24),
            CupertinoButton(
              onPressed: () => ref.read(authServiceProvider).signOut(),
              child: const Text('Sign out',
                  style: TextStyle(color: CupertinoColors.systemRed)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow(
      {required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: CupertinoColors.systemBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: CupertinoColors.activeBlue),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        color: CupertinoColors.label,
                        fontSize: 16,
                        fontWeight: FontWeight.w500))),
            const Icon(CupertinoIcons.chevron_right,
                color: CupertinoColors.tertiaryLabel, size: 18),
          ],
        ),
      ),
    );
  }
}
