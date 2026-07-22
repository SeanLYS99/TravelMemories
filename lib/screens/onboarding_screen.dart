import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'trip_list_screen.dart';

/// 02–03 — Onboarding, two screens, skippable. Screens swap with no motion;
/// the page-turn drag is the only animation in the app.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;

  void _finish() {
    AppScope.of(context).completeOnboarding();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const TripListScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final first = step == 0;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 18, 32, 0),
                      child: Text(
                        first ? '1 OF 2' : '2 OF 2',
                        style: TlbType.mono(size: 11, lsEm: 0.12, color: c.muted),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 18, 32, 0),
                      child: Text(
                        first ? 'Plan it in plain lists.' : 'Then turn the pages.',
                        style: TlbType.serif(size: 32, height: 1.25, color: c.ink),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text(
                          first
                              ? 'Itinerary, places, things to eat. One line per item, '
                                  'added with a single tap. No forms, no fuss.'
                              : 'When the trip is over, your notes and photos bind '
                                  'themselves into a book you can open anytime.',
                          style: TlbType.sans(size: 15, height: 1.6, color: c.muted),
                        ),
                      ),
                    ),
                    if (first) _listMock(c) else _bookMock(c),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 18),
              child: Column(
                children: [
                  InkButton(
                    label: first ? 'Next' : 'Start',
                    onTap: () => first ? setState(() => step = 1) : _finish(),
                  ),
                  const SizedBox(height: 10),
                  Tappable(
                    onTap: _finish,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text('Skip', style: TlbType.sans(size: 14, color: c.muted)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mini itinerary list mock — surface panel, hairline rows, mono times.
  Widget _listMock(TlbColors c) {
    Widget row(String time, String text, {bool last = false}) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: last
            ? null
            : BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(time, style: TlbType.mono(size: 11, lsEm: 0, weight: FontWeight.w400, color: c.muted)),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: TlbType.sans(size: 15, color: c.ink))),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(32, 36, 32, 0),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        children: [
          row('06:30', 'Fushimi Inari at dawn'),
          row('12:00', 'Nishiki Market lunch'),
          row('16:30', 'Kiyomizu-dera at dusk', last: true),
        ],
      ),
    );
  }

  /// Stacked-page book mock with umber cover.
  Widget _bookMock(TlbColors c) {
    Widget sheet() => Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.hairline),
          ),
        );
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 44),
        width: 200,
        height: 260,
        child: Stack(
          children: [
            Positioned(left: 10, top: 10, width: 190, height: 250, child: sheet()),
            Positioned(left: 5, top: 5, width: 190, height: 250, child: sheet()),
            Positioned(
              left: 0,
              top: 0,
              width: 190,
              height: 250,
              child: Container(
                color: c.accent,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(width: 5, color: Colors.black.withValues(alpha: 0.16)),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Kyoto',
                            style: TlbType.serif(size: 24, height: 1.2, color: BookColors.coverTitle),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'APRIL 6 – 11',
                            style: TlbType.sans(
                              size: 9,
                              letterSpacing: 9 * 0.24,
                              color: BookColors.paperAlpha(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
