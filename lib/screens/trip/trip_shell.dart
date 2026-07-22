import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'diary_tab.dart';
import 'photos_tab.dart';
import 'plan_tab.dart';

enum TripTab { plan, diary, photos }

/// The trip workspace: bottom bar with three labeled text tabs and an ink
/// "Done" that returns to the shelf. The Book is reached only from the
/// shelf, never from here.
class TripShell extends StatefulWidget {
  const TripShell({super.key, required this.trip});
  final Trip trip;

  @override
  State<TripShell> createState() => _TripShellState();
}

class _TripShellState extends State<TripShell> {
  TripTab tab = TripTab.plan;

  @override
  Widget build(BuildContext context) {
    // Rebuild on state changes (adds, toggles, photo picks).
    AppScope.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TripHeader(trip: widget.trip, tab: tab),
            Expanded(
              child: switch (tab) {
                TripTab.plan => PlanTab(trip: widget.trip),
                TripTab.diary => DiaryTab(trip: widget.trip),
                TripTab.photos => PhotosTab(trip: widget.trip),
              },
            ),
            _BottomBar(
              active: tab,
              onSelect: (t) => setState(() => tab = t),
              onDone: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripHeader extends StatelessWidget {
  const _TripHeader({required this.trip, required this.tab});
  final Trip trip;
  final TripTab tab;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final subtitle = tab == TripTab.photos
        ? '${trip.photos.length} photos'
        : trip.headerSubtitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tappable(
            onTap: () => Navigator.of(context).pop(),
            child: Text('‹ Trips', style: TlbType.sans(size: 13, color: c.muted)),
          ),
          const SizedBox(height: 6),
          Text(
            trip.name,
            style: TlbType.sans(size: 24, weight: FontWeight.w700, color: c.ink),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: TlbType.sans(size: 13, color: c.muted)),
          ],
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.active,
    required this.onSelect,
    required this.onDone,
  });

  final TripTab active;
  final ValueChanged<TripTab> onSelect;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    Widget tabItem(TripTab t, String label) {
      final isActive = t == active;
      return Tappable(
        onTap: () => onSelect(t),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TlbType.sans(
                  size: 13,
                  weight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive ? c.ink : c.muted,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 20,
                height: 2,
                color: isActive ? c.accent : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset > 0 ? bottomInset : 18),
      child: Row(
        children: [
          tabItem(TripTab.plan, 'Plan'),
          const SizedBox(width: 28),
          tabItem(TripTab.diary, 'Diary'),
          const SizedBox(width: 28),
          tabItem(TripTab.photos, 'Photos'),
          const Spacer(),
          Tappable(
            onTap: onDone,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
              constraints: const BoxConstraints(minWidth: 44),
              alignment: Alignment.center,
              child: Text(
                'Done',
                style: TlbType.sans(size: 14, weight: FontWeight.w600, color: c.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
