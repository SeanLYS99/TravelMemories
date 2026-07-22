import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'onboarding_screen.dart';
import 'trip_list_screen.dart';

/// 01 — Sign in. Stays on paper; primary button is ink, never umber.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  void _continue(BuildContext context) {
    final state = AppScope.of(context);
    state.completeSignIn();
    final next = state.onboarded ? const TripListScreen() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SpineGlyph(),
                    const SizedBox(height: 22),
                    Text(
                      'Travel Life Book',
                      style: TlbType.serif(size: 30, height: 1.2, color: c.ink),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Plan the trip. Keep the memories.',
                      style: TlbType.sans(size: 15, color: c.muted),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
              child: Column(
                children: [
                  InkButton(label: 'Continue with Apple', onTap: () => _continue(context)),
                  const SizedBox(height: 12),
                  HairlineButton(label: 'Continue with Google', onTap: () => _continue(context)),
                  const SizedBox(height: 12),
                  Tappable(
                    onTap: () => _continue(context),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Use email instead',
                        style: TlbType.sans(size: 14, color: c.muted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 18),
              child: Text(
                'By continuing you agree to the Terms and Privacy Policy.',
                textAlign: TextAlign.center,
                style: TlbType.sans(size: 11, color: c.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
