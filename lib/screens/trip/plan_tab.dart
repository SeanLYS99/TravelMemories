import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

enum PlanSegment { itinerary, places, food }

/// 07–10 — Plan tab: Itinerary · Places · Food segments. "+ Add" is a single
/// tap straight into an inline text row — never a modal.
class PlanTab extends StatefulWidget {
  const PlanTab({super.key, required this.trip});
  final Trip trip;

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  PlanSegment segment = PlanSegment.itinerary;

  /// Day whose inline add-row is open (itinerary), or -1 for places/food add.
  int? editingDay;
  bool addingPlace = false;
  bool addingFood = false;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeEditor() {
    _controller.clear();
    setState(() {
      editingDay = null;
      addingPlace = false;
      addingFood = false;
    });
  }

  void _commitItinerary(int day, String text) {
    final t = text.trim();
    if (t.isNotEmpty) {
      AppScope.of(context).addItineraryItem(widget.trip, day, t);
    }
    _closeEditor();
  }

  void _commitPlace(String text) {
    final t = text.trim();
    if (t.isNotEmpty) {
      // "Name — area" splits into the two columns; plain text is just a name.
      final parts = t.split('—');
      final name = parts.first.trim();
      final area = parts.length > 1 ? parts.sublist(1).join('—').trim() : '';
      AppScope.of(context).addPlace(widget.trip, name, area: area);
    }
    _closeEditor();
  }

  void _commitFood(String text) {
    final t = text.trim();
    if (t.isNotEmpty) {
      AppScope.of(context).addFood(widget.trip, t);
    }
    _closeEditor();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _segments(context),
        Expanded(
          child: switch (segment) {
            PlanSegment.itinerary => _itineraryList(context),
            PlanSegment.places => _placesList(context),
            PlanSegment.food => _foodList(context),
          },
        ),
      ],
    );
  }

  Widget _segments(BuildContext context) {
    final c = TlbColors.of(context);

    Widget item(PlanSegment s, String label) {
      final isActive = s == segment;
      return Tappable(
        onTap: () {
          if (s != segment) {
            _controller.clear();
            setState(() {
              segment = s;
              editingDay = null;
              addingPlace = false;
              addingFood = false;
            });
          }
        },
        child: Container(
          padding: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: isActive ? c.accent : Colors.transparent,
              ),
            ),
          ),
          child: Text(
            label,
            style: TlbType.sans(
              size: 15,
              weight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: isActive ? c.ink : c.muted,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
      child: Row(
        children: [
          item(PlanSegment.itinerary, 'Itinerary'),
          const SizedBox(width: 24),
          item(PlanSegment.places, 'Places'),
          const SizedBox(width: 24),
          item(PlanSegment.food, 'Food'),
        ],
      ),
    );
  }

  // ---- Itinerary ----

  Widget _itineraryList(BuildContext context) {
    final c = TlbColors.of(context);
    final trip = widget.trip;
    final days = math.max(1, trip.dayCount);

    final children = <Widget>[];
    for (var day = 1; day <= days; day++) {
      children.add(Padding(
        padding: EdgeInsets.fromLTRB(24, day == 1 ? 18 : 16, 24, 4),
        child: Text(
          trip.dayGroupLabel(day),
          style: TlbType.mono(size: 10, lsEm: 0.1, weight: FontWeight.w600, color: c.muted),
        ),
      ));
      for (final item in trip.itinerary.where((i) => i.day == day)) {
        children.add(_itineraryRow(c, item));
      }
      if (editingDay == day) {
        children.add(_inlineItineraryEditor(c, day));
      } else {
        children.add(Tappable(
          onTap: () {
            _controller.clear();
            setState(() {
              editingDay = day;
              addingPlace = false;
              addingFood = false;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: Text('+ Add', style: TlbType.sans(size: 15, color: c.muted)),
          ),
        ));
      }
    }
    return ListView(padding: const EdgeInsets.only(bottom: 16), children: children);
  }

  Widget _itineraryRow(TlbColors c, ItineraryItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 24),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              item.time ?? '—',
              style: TlbType.mono(size: 12, lsEm: 0, weight: FontWeight.w400, color: c.muted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(item.text, style: TlbType.sans(size: 16, color: c.ink))),
        ],
      ),
    );
  }

  /// New row: "—" in the time column, active text with caret, ink underline.
  /// Return commits.
  Widget _inlineItineraryEditor(TlbColors c, int day) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 24),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.ink))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              '—',
              style: TlbType.mono(size: 12, lsEm: 0, weight: FontWeight.w400, color: c.muted),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: _inlineField((t) => _commitItinerary(day, t))),
        ],
      ),
    );
  }

  // ---- Places ----

  Widget _placesList(BuildContext context) {
    final c = TlbColors.of(context);
    final children = <Widget>[
      for (final place in widget.trip.places)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(place.name, style: TlbType.sans(size: 16, color: c.ink))),
              Text(place.area, style: TlbType.sans(size: 13, color: c.muted)),
            ],
          ),
        ),
      if (addingPlace)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.ink))),
          child: _inlineField(_commitPlace),
        )
      else
        Tappable(
          onTap: () {
            _controller.clear();
            setState(() => addingPlace = true);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 24),
            child: Text('+ Add place', style: TlbType.sans(size: 15, color: c.muted)),
          ),
        ),
    ];
    return ListView(padding: const EdgeInsets.only(bottom: 16), children: children);
  }

  // ---- Food ----

  Widget _foodList(BuildContext context) {
    final c = TlbColors.of(context);
    final state = AppScope.of(context);
    final children = <Widget>[
      for (final item in widget.trip.food)
        Tappable(
          onTap: () => state.toggleFood(widget.trip, item),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
            decoration:
                BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: item.done ? c.ink : null,
                    border: Border.all(color: c.hairline, width: 1.5),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    item.text,
                    style: TlbType.sans(
                      size: 16,
                      color: item.done ? c.muted : c.ink,
                    ).copyWith(
                      decoration: item.done ? TextDecoration.lineThrough : null,
                      decorationColor: c.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (addingFood)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.ink))),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.hairline, width: 1.5),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(child: _inlineField(_commitFood)),
            ],
          ),
        )
      else
        Tappable(
          onTap: () {
            _controller.clear();
            setState(() => addingFood = true);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 24),
            child: Text('+ Add', style: TlbType.sans(size: 15, color: c.muted)),
          ),
        ),
    ];
    return ListView(padding: const EdgeInsets.only(bottom: 16), children: children);
  }

  Widget _inlineField(ValueChanged<String> onCommit) {
    final c = TlbColors.of(context);
    return Focus(
      onFocusChange: (focused) {
        if (!focused) {
          // Leaving the field commits what was typed (or closes if empty).
          onCommit(_controller.text);
        }
      },
      child: TextField(
        controller: _controller,
        autofocus: true,
        cursorWidth: 2,
        style: TlbType.sans(size: 16, color: c.ink),
        decoration: const InputDecoration(
          isDense: true,
          isCollapsed: true,
          border: InputBorder.none,
        ),
        onSubmitted: onCommit,
      ),
    );
  }
}
