import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// 06b — long-press a shelf book → the delete sheet. A mini cover, plain
/// words about what is lost, and two ink-and-hairline actions. No
/// destructive red anywhere.
Future<void> showDeleteTripSheet(BuildContext context, Trip trip) {
  final c = TlbColors.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<void>(
    context: context,
    // Scrim tones from the spec: warm ink at 32% (light), black at 45% (dark).
    barrierColor: dark ? const Color(0x73000000) : const Color(0x522B2A27),
    backgroundColor: dark ? c.surface : c.bg,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    builder: (sheetContext) => _DeleteTripSheet(trip: trip),
  );
}

class _DeleteTripSheet extends StatelessWidget {
  const _DeleteTripSheet({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
      padding: EdgeInsets.fromLTRB(24, 10, 24, bottomInset > 0 ? bottomInset : 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grabber.
          Container(width: 36, height: 4, color: c.hairline),
          const SizedBox(height: 18),
          // Mini book cover in the trip's cloth color.
          Container(
            width: 44,
            height: 58,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: ShelfPalette.clothGradient(trip.coverSeed),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(1),
                right: Radius.circular(3),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              trip.name.isEmpty ? '?' : trip.name.substring(0, 1),
              style: TlbType.serif(size: 20, color: const Color(0xFFF7F2E7)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Delete “${trip.name.isEmpty ? 'this trip' : trip.name}”?',
            style: TlbType.sans(size: 18, weight: FontWeight.w600, color: c.ink),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              'This deletes the trip and its book — the plan, every diary '
              'page, and all photos — from all your devices. There is no undo.',
              textAlign: TextAlign.center,
              style: TlbType.sans(size: 14, height: 1.6, color: c.muted),
            ),
          ),
          const SizedBox(height: 20),
          InkButton(
            label: 'Delete trip and book',
            onTap: () {
              AppScope.of(context).deleteTrip(trip);
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 10),
          HairlineButton(
            label: 'Keep it',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
