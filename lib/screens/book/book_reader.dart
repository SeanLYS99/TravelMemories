import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

/// 16–18 — The Book. Full-bleed, all chrome hidden, serif type as if
/// printed. The page-turn is a direct-manipulation drag: the page tracks
/// the finger 1:1, rotating around the left spine. This is the only motion
/// in the entire app.
class BookReader extends StatefulWidget {
  const BookReader({super.key, required this.trip});
  final Trip trip;

  @override
  State<BookReader> createState() => _BookReaderState();
}

sealed class _PageData {
  const _PageData();
}

class _CoverPage extends _PageData {
  const _CoverPage();
}

class _EntryPage extends _PageData {
  const _EntryPage(this.entry, this.number);
  final DiaryEntry entry;
  final int number;
}

class _EndPage extends _PageData {
  const _EndPage();
}

class _BookReaderState extends State<BookReader>
    with SingleTickerProviderStateMixin {
  static const _turnDuration = Duration(milliseconds: 320);
  static const _turnCurve = Cubic(0.25, 0.8, 0.3, 1);
  static const _perspective = 2600.0;

  late final List<_PageData> _pages;

  int _page = 0;
  double _p = 0;
  int _dir = 1;
  bool _dragging = false;

  late final AnimationController _settle;
  Animation<double>? _settleAnim;
  bool _commitPending = false;

  double _startX = 0;
  double _width = 1;

  bool _showClose = false;
  Timer? _closeTimer;

  bool get _active => _dragging || _settle.isAnimating;

  @override
  void initState() {
    super.initState();
    _pages = [
      const _CoverPage(),
      for (var i = 0; i < widget.trip.diary.length; i++)
        _EntryPage(widget.trip.diary[i], i + 1),
      const _EndPage(),
    ];
    _settle = AnimationController(vsync: this, duration: _turnDuration)
      ..addListener(() {
        setState(() => _p = _settleAnim!.value);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            if (_commitPending) _page += _dir;
            _p = 0;
            _dir = 1;
            _commitPending = false;
          });
        }
      });
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _settle.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---- Drag: the page follows the finger, not a swipe-triggered animation.

  void _onDragStart(DragStartDetails d) {
    if (_active) return;
    final x = d.localPosition.dx;
    final back = x < _width * 0.28 && _page > 0;
    if (!back && _page >= _pages.length - 1) return;
    _startX = x;
    setState(() {
      _dragging = true;
      _dir = back ? -1 : 1;
      _p = back ? 1 : 0;
    });
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    final x = d.localPosition.dx;
    final p = _dir == 1 ? (_startX - x) / _width : 1 - (x - _startX) / _width;
    setState(() => _p = p.clamp(0.0, 1.0));
  }

  void _onDragEnd(DragEndDetails d) {
    if (!_dragging) return;
    // Release past ~35% progress completes the turn; otherwise settle back.
    final commit = _dir == 1 ? _p > 0.35 : _p < 0.65;
    final target = _dir == 1 ? (commit ? 1.0 : 0.0) : (commit ? 0.0 : 1.0);
    _commitPending = commit;
    _dragging = false;
    _settleAnim = Tween<double>(begin: _p, end: target)
        .animate(CurvedAnimation(parent: _settle, curve: _turnCurve));
    _settle.forward(from: 0);
  }

  void _onTap() {
    // Tap once → quiet close affordance; fades after ~2s.
    _closeTimer?.cancel();
    setState(() => _showClose = true);
    _closeTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showClose = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final turnIdx = _dir == 1 ? _page : _page - 1;
    final active = _active;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BookColors.surround,
        body: LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            final children = <Widget>[];

            // Stacked pages beneath (deepest first; the current page on top).
            for (var i = math.min(_pages.length - 1, _page + 2); i >= _page; i--) {
              if (active && i == turnIdx) continue;
              children.add(Positioned.fill(child: _pageWidget(_pages[i])));
            }

            // The turning page, rotating around the left spine.
            if (active && turnIdx >= 0 && turnIdx < _pages.length) {
              children.add(Positioned.fill(child: _turningPage(_pages[turnIdx])));
            }

            // First-open hint.
            if (_page == 0 && !active) {
              children.add(Positioned(
                left: 0,
                right: 0,
                bottom: 46,
                child: IgnorePointer(
                  child: Text(
                    'drag the page from its right edge →',
                    textAlign: TextAlign.center,
                    style: TlbType.mono(
                      size: 11,
                      lsEm: 0,
                      weight: FontWeight.w400,
                      color: BookColors.paperAlpha(0.6),
                    ),
                  ),
                ),
              ));
            }

            // Quiet close affordance.
            children.add(Positioned(
              left: 24,
              top: MediaQuery.viewPaddingOf(context).top + 16,
              child: AnimatedOpacity(
                opacity: _showClose ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_showClose,
                  child: Tappable(
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        '‹ ${widget.trip.name}',
                        style: TlbType.sans(
                          size: 15,
                          weight: FontWeight.w500,
                          color: BookColors.paperAlpha(0.75),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ));

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Anchor the drag to the pointer-down position, like the
              // prototype's pointerdown — the page tracks the finger 1:1.
              dragStartBehavior: DragStartBehavior.down,
              onTap: _onTap,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: _onDragEnd,
              onHorizontalDragCancel: () =>
                  _onDragEnd(DragEndDetails(primaryVelocity: 0)),
              child: Stack(children: children),
            );
          },
        ),
      ),
    );
  }

  Widget _turningPage(_PageData data) {
    final p = _p.clamp(0.0, 1.0);
    final transform = Matrix4.identity()
      ..setEntry(3, 2, -1.0 / _perspective)
      ..rotateY(-math.pi * p);

    final Widget face;
    if (p <= 0.5) {
      // Front, with the moving shade: opacity = sin(progress·π)·0.32.
      final shade = math.sin(p * math.pi) * 0.32;
      face = Stack(
        fit: StackFit.expand,
        children: [
          _pageWidget(data),
          IgnorePointer(
            child: Opacity(
              opacity: shade,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [Color(0x8C171614), Color(0x00171614)],
                    stops: [0.0, 0.45],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      // Back of the page: blank paper.
      face = Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationY(math.pi),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [BookColors.pageBackFrom, BookColors.pageBackTo],
              stops: [0.0, 0.3],
            ),
          ),
        ),
      );
    }

    return Transform(
      alignment: Alignment.centerLeft,
      transform: transform,
      child: face,
    );
  }

  Widget _pageWidget(_PageData data) {
    return switch (data) {
      _CoverPage() => _cover(),
      _EntryPage(:final entry, :final number) => _entryPage(entry, number),
      _EndPage() => _endPage(),
    };
  }

  /// Inset spine shadow, approximated with a left-edge gradient overlay.
  Widget _spineShade({required Color color, required double width}) {
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: width,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover() {
    final trip = widget.trip;
    return Container(
      color: BookColors.cloth,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Blind-stamped hairline frame, inset 18.
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: BookColors.paperAlpha(0.35)),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 180,
                  height: 130,
                  child: StripedTile(
                    label: 'hero photo',
                    stripeA: BookColors.paperAlpha(0.16),
                    stripeB: BookColors.paperAlpha(0.04),
                    borderColor: BookColors.paperAlpha(0.4),
                    labelStyle: TlbType.mono(
                      size: 9,
                      lsEm: 0,
                      weight: FontWeight.w400,
                      color: BookColors.paperAlpha(0.75),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  trip.name,
                  style: TlbType.serif(size: 46, height: 1.15, color: BookColors.coverTitle),
                ),
                const SizedBox(height: 20),
                Text(
                  trip.coverDatesLabel,
                  style: TlbType.sans(
                    size: 11,
                    weight: FontWeight.w500,
                    letterSpacing: 11 * 0.3,
                    color: BookColors.paperAlpha(0.8),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 52,
            child: Text(
              'TRAVEL LIFE BOOK',
              textAlign: TextAlign.center,
              style: TlbType.mono(
                size: 9,
                lsEm: 0.18,
                weight: FontWeight.w400,
                color: BookColors.paperAlpha(0.55),
              ),
            ),
          ),
          _spineShade(color: Colors.black.withValues(alpha: 0.24), width: 21),
        ],
      ),
    );
  }

  Widget _entryPage(DiaryEntry entry, int number) {
    final trip = widget.trip;
    return Container(
      color: BookColors.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 64, 28, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      trip.bookDayLabel(entry.day),
                      style: TlbType.mono(size: 10, lsEm: 0.14, color: BookColors.mutedOnPaper),
                    ),
                    Text(
                      trip.name.toUpperCase(),
                      style: TlbType.mono(size: 10, lsEm: 0.14, color: BookColors.mutedOnPaper),
                    ),
                  ],
                ),
              ),
              if (entry.photoCount > 0)
                Container(
                  margin: const EdgeInsets.fromLTRB(28, 0, 28, 22),
                  height: 300,
                  width: double.infinity,
                  child: StripedTile(
                    label: entry.photoLabel ?? 'photo',
                    stripeA: BookColors.surfaceOnPaper,
                    stripeB: BookColors.paper,
                    borderColor: BookColors.hairlineOnPaper,
                    labelStyle: TlbType.mono(
                      size: 10,
                      lsEm: 0,
                      weight: FontWeight.w400,
                      color: BookColors.mutedOnPaper,
                    ),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: ClipRect(
                    child: Text(
                      entry.text,
                      overflow: TextOverflow.fade,
                      style: TlbType.serif(size: 17, height: 1.65, color: BookColors.text),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 42),
                child: Center(
                  child: Text(
                    '$number',
                    style: TlbType.mono(
                      size: 10,
                      lsEm: 0,
                      weight: FontWeight.w400,
                      color: BookColors.mutedOnPaper,
                    ),
                  ),
                ),
              ),
            ],
          ),
          _spineShade(color: const Color(0xFF2B2A27).withValues(alpha: 0.08), width: 18),
        ],
      ),
    );
  }

  Widget _endPage() {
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
                  '${widget.trip.name.toUpperCase()} · TRAVEL LIFE BOOK',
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
          _spineShade(color: const Color(0xFF2B2A27).withValues(alpha: 0.08), width: 18),
        ],
      ),
    );
  }
}
