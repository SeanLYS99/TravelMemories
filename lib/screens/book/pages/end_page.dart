import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../theme/tokens.dart';
import '../page_chrome.dart';

/// The closing page.
class EndPage extends StatelessWidget {
  const EndPage({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BookColors.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '— and then home again.',
                  style: TlbType.serif(
                    size: 22,
                    height: 1.3,
                    style: FontStyle.italic,
                    color: BookColors.text,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${trip.name.toUpperCase()} · TRAVEL LIFE BOOK',
                  style: TlbType.mono(
                    size: 9,
                    lsEm: 0.18,
                    weight: FontWeight.w400,
                    color: BookColors.mutedOnPaper,
                  ),
                ),
              ],
            ),
          ),
          const SpineShade(),
        ],
      ),
    );
  }
}
