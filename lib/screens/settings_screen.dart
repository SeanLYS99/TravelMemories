import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'sign_in_screen.dart';

/// 15 — Settings. Plain hairline rows, no icons. Sign out is muted ink —
/// no red; the confirm dialog does that work.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your trips stay saved to your account.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      AppScope.of(context).signOut();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final state = AppScope.of(context);

    Widget row(String label, String? value, {bool hairline = true, VoidCallback? onTap, Color? labelColor}) {
      return Tappable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 17),
          decoration: hairline
              ? BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline)))
              : null,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TlbType.sans(size: 16, color: labelColor ?? c.ink),
                ),
              ),
              if (value != null)
                Text(value, style: TlbType.sans(size: 14, color: c.muted)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tappable(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text('‹ Trips', style: TlbType.sans(size: 13, color: c.muted)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Settings',
                    style: TlbType.sans(
                      size: 28,
                      weight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: c.ink,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  row('Account', state.accountEmail),
                  row('Backup & sync', 'Everything saved'),
                  row('Text size', 'System'),
                  row('Appearance', 'System'),
                  row('About', 'v1.0'),
                  row(
                    'Sign out',
                    null,
                    hairline: false,
                    labelColor: c.muted,
                    onTap: () => _confirmSignOut(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
