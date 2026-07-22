import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'book/book_reader.dart';
import 'new_trip_screen.dart';
import 'settings_screen.dart';
import 'trip/trip_shell.dart';

/// 04–05 — Trips is home: a shelf, not a list. A 2-column grid of
/// physical-feeling books, each cover auto-colored per trip. Tapping a book
/// opens the Book directly; trips still in planning open the Plan tab.
/// "Edit" under each book opens the trip workspace.
class TripListScreen extends StatelessWidget {
  const TripListScreen({super.key});

  void _openNewTrip(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const NewTripScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final state = AppScope.of(context);
    final trips = state.trips;
    final empty = trips.isEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 6),
              child: Row(
                children: [
                  Text(
                    'Trips',
                    style: TlbType.sans(
                      size: 28,
                      weight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: c.ink,
                    ),
                  ),
                  const Spacer(),
                  if (!empty) ...[
                    Tappable(
                      onTap: () => _openNewTrip(context),
                      child: Text(
                        '+ New trip',
                        style: TlbType.sans(size: 15, weight: FontWeight.w500, color: c.muted),
                      ),
                    ),
                    const SizedBox(width: 18),
                  ],
                  Tappable(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                    ),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.hairline),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        state.monogram,
                        style: TlbType.sans(size: 12, weight: FontWeight.w600, color: c.muted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: empty
                  ? _EmptyShelf(onNewTrip: () => _openNewTrip(context))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final cellWidth = (constraints.maxWidth - 48 - 18) / 2;
                        final coverHeight = cellWidth * 4.1 / 3;
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 18,
                            mainAxisSpacing: 26,
                            mainAxisExtent: coverHeight + 9 + 35,
                          ),
                          itemCount: trips.length,
                          itemBuilder: (context, i) =>
                              _ShelfBook(trip: trips[i], coverHeight: coverHeight),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfBook extends StatelessWidget {
  const _ShelfBook({required this.trip, required this.coverHeight});
  final Trip trip;
  final double coverHeight;

  void _openBookOrPlan(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            trip.bookReady ? BookReader(trip: trip) : TripShell(trip: trip),
      ),
    );
  }

  void _openWorkspace(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TripShell(trip: trip)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tappable(
          onTap: () => _openBookOrPlan(context),
          child: SizedBox(
            height: coverHeight,
            width: double.infinity,
            child: _BookCover(trip: trip),
          ),
        ),
        const SizedBox(height: 9),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  trip.statusLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TlbType.sans(size: 12, color: c.muted),
                ),
              ),
              Tappable(
                onTap: () => _openWorkspace(context),
                child: Padding(
                  // Generous padding keeps the small label near a 44pt target.
                  padding: const EdgeInsets.fromLTRB(14, 6, 0, 10),
                  child: Text(
                    'Edit',
                    style: TlbType.sans(size: 13, weight: FontWeight.w500, color: c.muted),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A physical-feeling book: cloth-sheen gradient, spine groove, blind-stamp
/// frame, deckled page edge, ribbon bookmark, lift shadow.
class _BookCover extends StatelessWidget {
  const _BookCover({required this.trip});
  final Trip trip;

  static const _radius = BorderRadius.horizontal(
    left: Radius.circular(2),
    right: Radius.circular(6),
  );

  @override
  Widget build(BuildContext context) {
    final cloth = ShelfPalette.coverColor(trip.coverSeed);
    final hsl = HSLColor.fromColor(cloth);
    final lighter =
        hsl.withLightness((hsl.lightness * 1.12).clamp(0.0, 1.0)).toColor();
    final darker =
        hsl.withLightness((hsl.lightness * 0.88).clamp(0.0, 1.0)).toColor();

    // 128° CSS gradient direction: lighter top-left → base → darker bottom-right.
    const dir = Alignment(0.788, 0.616);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: _radius,
              gradient: LinearGradient(
                begin: Alignment(-dir.x, -dir.y),
                end: dir,
                colors: [lighter, cloth, darker],
                stops: const [0, 0.5, 1],
              ),
              boxShadow: const [
                BoxShadow(
                  offset: Offset(0, 16),
                  blurRadius: 26,
                  spreadRadius: -14,
                  color: Color(0x80171614),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top-edge highlight.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 1,
                  child: ColoredBox(color: BookColors.paperAlpha(0.2)),
                ),
                // Spine groove + highlight.
                Positioned(
                  left: 9,
                  top: 0,
                  bottom: 0,
                  width: 2,
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.24)),
                ),
                Positioned(
                  left: 11,
                  top: 0,
                  bottom: 0,
                  width: 1,
                  child: ColoredBox(color: BookColors.paperAlpha(0.16)),
                ),
                // Blind-stamped hairline frame, inset 12 (18 on the spine side).
                Positioned(
                  left: 18,
                  top: 12,
                  right: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: BookColors.paperAlpha(0.4)),
                    ),
                  ),
                ),
                // Deckled page edge.
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 3,
                  child: CustomPaint(painter: _DecklePainter()),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        trip.name,
                        textAlign: TextAlign.center,
                        style: TlbType.serif(
                          size: 26,
                          height: 1.15,
                          color: const Color(0xFFF7F2E7),
                        ).copyWith(
                          shadows: [
                            Shadow(
                              offset: const Offset(0, 1),
                              color: Colors.black.withValues(alpha: 0.35),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        width: 26,
                        height: 1,
                        color: BookColors.paperAlpha(0.4),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        trip.shelfDatesLabel,
                        textAlign: TextAlign.center,
                        style: TlbType.sans(
                          size: 8,
                          weight: FontWeight.w500,
                          letterSpacing: 8 * 0.24,
                          color: BookColors.paperAlpha(0.82),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Ribbon bookmark hanging past the bottom edge, near the page block.
        Positioned(
          right: 12,
          bottom: -11,
          child: ClipPath(
            clipper: _RibbonClipper(),
            child: Container(
              width: 9,
              height: 30,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.34),
                    Colors.black.withValues(alpha: 0.5),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 3px sliver of stacked page edges: alternating #F5F1E8 / #CFC9BB.
class _DecklePainter extends CustomPainter {
  static const _light = Color(0xFFF5F1E8);
  static const _dark = Color(0xFFCFC9BB);

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = _light;
    final dark = Paint()..color = _dark;
    for (var y = 0.0; y < size.height; y += 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), light);
      canvas.drawRect(Rect.fromLTWH(0, y + 1, size.width, 1), dark);
    }
  }

  @override
  bool shouldRepaint(_DecklePainter oldDelegate) => false;
}

/// Ribbon with the classic V-notched tail.
class _RibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 5)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_RibbonClipper oldClipper) => false;
}

class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf({required this.onNewTrip});
  final VoidCallback onNewTrip;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(44, 0, 44, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StackedPagesGlyph(),
            const SizedBox(height: 18),
            Text(
              'No trips yet',
              style: TlbType.sans(size: 17, weight: FontWeight.w600, color: c.ink),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 250),
              child: Text(
                'Plan your first trip, and this shelf starts to fill.',
                textAlign: TextAlign.center,
                style: TlbType.sans(size: 14, height: 1.6, color: c.muted),
              ),
            ),
            const SizedBox(height: 18),
            Tappable(
              onTap: onNewTrip,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
                color: c.ink,
                child: Text(
                  'New trip',
                  style: TlbType.sans(size: 15, weight: FontWeight.w600, color: c.bg),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
