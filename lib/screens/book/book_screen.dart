import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import 'book_editing.dart';
import 'floating_header.dart';
import 'pagination.dart';
import 'pages/cover_page.dart';
import 'pages/diary_page.dart';
import 'pages/end_page.dart';
import 'pages/places_food_page.dart';
import 'pages/plan_page.dart';

/// The Book IS the app: full-bleed, all chrome hidden, always editable in
/// place. Horizontal drags from a page edge turn pages (the only motion in
/// the app); taps land on text and edit it. Pages derive from the trip and
/// repaginate as content changes — a page never scrolls.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.trip, this.isNew = false});

  final Trip trip;

  /// A brand-new book opens at its blank cover; the floating header shows
  /// Save, and an untouched draft silently vanishes on the way out.
  final bool isNew;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> with SingleTickerProviderStateMixin {
  static const _turnDuration = Duration(milliseconds: 320);
  static const _turnCurve = Cubic(0.25, 0.8, 0.3, 1);
  static const _perspective = 2600.0;

  /// How far in from each side a drag starts a page turn (§13: forward from
  /// the right region, back from the left ~28%).
  static const _edgeFraction = 0.28;

  final EditRegistry _registry = EditRegistry();

  List<BookPageData> _pages = const [CoverPageData(), EndPageData()];
  BookMetrics? _metrics;
  (int, double, double, TextScaler)? _pagesKey;
  bool _repaginateAfterTurn = false;

  int _page = 0;
  double _p = 0;
  int _dir = 1;
  bool _dragging = false;

  late final AnimationController _settle;
  Animation<double>? _settleAnim;
  bool _commitPending = false;

  double _startX = 0;
  double _width = 1;

  bool _headerVisible = true;
  Timer? _headerTimer;

  double _lift = 0;

  AppState? _appState;

  bool get _active => _dragging || _settle.isAnimating;

  @override
  void initState() {
    super.initState();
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
            if (_repaginateAfterTurn) {
              _repaginateAfterTurn = false;
              _pagesKey = null; // force recompute in the next build
            }
          });
        }
      });
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _restartHeaderTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appState = AppScope.of(context);
  }

  @override
  void dispose() {
    _headerTimer?.cancel();
    _settle.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---- Derived pagination ----

  void _ensurePages(Size size, TextScaler scaler, AppState state) {
    final key = (state.revision, size.width, size.height, scaler);
    if (_pagesKey == key) return;
    if (_active) {
      // Never reflow mid-turn; swap after the settle completes.
      _repaginateAfterTurn = true;
      return;
    }
    _metrics = BookMetrics(pageSize: size, textScaler: scaler);
    final fresh = paginate(widget.trip, _metrics!);
    // Preserve the reader's position across the reflow.
    if (_page < _pages.length) {
      final oldKey = _pages[_page].key;
      final idx = fresh.indexWhere((p) => p.key == oldKey);
      _page = idx >= 0 ? idx : math.min(_page, fresh.length - 1);
    } else {
      _page = fresh.length - 1;
    }
    _pages = fresh;
    _pagesKey = key;
  }

  // ---- Floating header stillness ----

  void _wakeHeader([PointerDownEvent? _]) {
    if (!_headerVisible && mounted) setState(() => _headerVisible = true);
    _restartHeaderTimer();
  }

  void _restartHeaderTimer() {
    _headerTimer?.cancel();
    _headerTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _headerVisible = false);
    });
  }

  // ---- Drag: the page follows the finger, not a swipe-triggered animation.

  /// A drag has landed in an edge strip but hasn't moved yet — the first
  /// movement decides its direction (leftward pull turns forward, rightward
  /// pull turns back).
  bool _pendingStrip = false;

  void _onStripDragStart(DragStartDetails d) {
    if (_active) return;
    // A page-edge drag while typing commits the line and closes the keyboard.
    _registry.commitPending();
    FocusManager.instance.primaryFocus?.unfocus();
    _startX = d.globalPosition.dx;
    _pendingStrip = true;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    final x = d.globalPosition.dx;
    if (_pendingStrip && !_dragging) {
      final dx = x - _startX;
      if (dx == 0) return;
      _pendingStrip = false;
      // Swipe left → next page; swipe right → previous page.
      final dir = dx < 0 ? 1 : -1;
      if (dir == 1 && _page >= _pages.length - 1) return;
      if (dir == -1 && _page <= 0) return;
      setState(() {
        _dragging = true;
        _dir = dir;
        _p = dir == 1 ? 0 : 1;
      });
    }
    if (!_dragging) return;
    final p = _dir == 1 ? (_startX - x) / _width : 1 - (x - _startX) / _width;
    setState(() => _p = p.clamp(0.0, 1.0));
  }

  void _onDragEnd(DragEndDetails d) {
    _pendingStrip = false;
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

  // ---- Leaving the book ----

  void _close() {
    _registry.commitPending();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop();
  }

  void _onPopInvoked(bool didPop, dynamic result) {
    if (didPop) {
      _registry.commitPending();
      // A book with nothing on it silently vanishes from the shelf.
      _appState?.discardTripIfEmpty(widget.trip);
      return;
    }
    // System back (Android button / predictive back) leaves through the same
    // door as "‹ Trips". The iOS edge swipe is disabled entirely so that a
    // rightward drag from the left edge turns back a page instead of
    // popping to the shelf.
    _close();
  }

  /// Keyboard lift for inline plan-page editors: slide the page paper just
  /// enough to keep the active line visible above the keyboard. (Diary pages
  /// handle the keyboard themselves; the cover's fields sit high enough.)
  double _keyboardLift(BuildContext context, Size size) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final fieldContext = _registry.activeFieldContext;
    final current = _pages[_page];
    if (keyboard <= 0 ||
        fieldContext == null ||
        !fieldContext.mounted ||
        current is! PlanPageData && current is! PlacesFoodPageData) {
      _lift = 0;
      return 0;
    }
    final box = fieldContext.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return _lift;
    // Compensate for the lift already applied when reading the position.
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy + _lift;
    _lift = math.max(0, bottom + 16 - (size.height - keyboard));
    return _lift;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final turnIdx = _dir == 1 ? _page : _page - 1;
    final active = _active;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        // Disables the route-level back swipe: inside the book, horizontal
        // drags belong to the page turn. "‹ Trips" is the way out.
        canPop: false,
        onPopInvokedWithResult: _onPopInvoked,
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: BookColors.surround,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              _width = size.width;
              _ensurePages(size, MediaQuery.textScalerOf(context), state);
              final lift = _keyboardLift(context, size);
              final children = <Widget>[];

              // Stacked pages beneath (deepest first; the current page on top).
              // Every stack child carries a stable key: a back-turn INSERTS
              // the turning page mid-list, and without keys that would
              // re-inflate the edge strips and kill the active drag.
              for (var i = math.min(_pages.length - 1, _page + 2); i >= _page; i--) {
                if (active && i == turnIdx) continue;
                Widget page = _pageWidget(_pages[i]);
                if (i == _page && lift > 0) {
                  page = Transform.translate(offset: Offset(0, -lift), child: page);
                }
                children.add(Positioned.fill(
                  key: ValueKey('stack:${_pages[i].key}'),
                  child: page,
                ));
              }

              // The turning page, rotating around the left spine.
              if (active && turnIdx >= 0 && turnIdx < _pages.length) {
                children.add(Positioned.fill(
                  key: const ValueKey('stack:turning'),
                  child: _turningPage(_pages[turnIdx]),
                ));
              }

              // Edge strips own horizontal drags; taps fall through to text.
              // Swipe left = next page, swipe right = previous page.
              children.add(_edgeStrip(size, leftSide: true));
              children.add(_edgeStrip(size, leftSide: false));

              // First-open hint.
              if (_page == 0 && !active) {
                children.add(Positioned(
                  key: const ValueKey('stack:hint'),
                  left: 0,
                  right: 0,
                  bottom: 46,
                  child: IgnorePointer(
                    child: Text(
                      widget.isNew
                          ? 'swipe left to plan the trip →'
                          : 'drag the page from its right edge →',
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

              // The quiet floating header.
              final onPaper = _pages[_page] is! CoverPageData;
              children.add(Positioned(
                key: const ValueKey('stack:header'),
                left: 16,
                right: 16,
                top: MediaQuery.viewPaddingOf(context).top + 10,
                child: FloatingHeader(
                  visible: _headerVisible ||
                      widget.isNew ||
                      state.sync != SyncState.synced,
                  onPaper: onPaper,
                  isNew: widget.isNew,
                  sync: state.sync,
                  onBack: _close,
                  onSave: _close,
                ),
              ));

              return Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _wakeHeader,
                child: Stack(children: children),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _edgeStrip(Size size, {required bool leftSide}) {
    return Positioned(
      key: ValueKey('stack:strip:${leftSide ? 'left' : 'right'}'),
      top: 0,
      bottom: 0,
      left: leftSide ? 0 : null,
      right: leftSide ? null : 0,
      width: size.width * _edgeFraction,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _onStripDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        onHorizontalDragCancel: () => _onDragEnd(DragEndDetails(primaryVelocity: 0)),
      ),
    );
  }

  Widget _turningPage(BookPageData data) {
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

  Widget _pageWidget(BookPageData data) {
    return switch (data) {
      CoverPageData() => CoverPage(
          key: ValueKey(data.key),
          trip: widget.trip,
          isNew: widget.isNew,
        ),
      PlanPageData() => PlanPage(
          key: ValueKey(data.key),
          trip: widget.trip,
          data: data,
          registry: _registry,
          metrics: _metrics!,
        ),
      PlacesFoodPageData() => PlacesFoodPage(
          key: ValueKey(data.key),
          trip: widget.trip,
          data: data,
          registry: _registry,
          metrics: _metrics!,
        ),
      DiaryPageData(:final day, :final number) => DiaryPage(
          key: ValueKey(data.key),
          trip: widget.trip,
          day: day,
          number: number,
        ),
      EndPageData() => EndPage(trip: widget.trip),
    };
  }
}
