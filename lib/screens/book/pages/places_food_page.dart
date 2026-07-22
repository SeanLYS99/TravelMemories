import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/common.dart';
import '../book_editing.dart';
import '../page_chrome.dart';
import '../pagination.dart';

/// 08 — the places & food page. "PLACES" is serif lines; "TO EAT" rows carry
/// a hairline check circle (tap the circle to strike the line through). Same
/// inline editing rules as the itinerary: tap text to edit, swipe left to
/// delete, muted add-rows end each group.
class PlacesFoodPage extends StatefulWidget {
  const PlacesFoodPage({
    super.key,
    required this.trip,
    required this.data,
    required this.registry,
    required this.metrics,
  });

  final Trip trip;
  final PlacesFoodPageData data;
  final EditRegistry registry;
  final BookMetrics metrics;

  @override
  State<PlacesFoodPage> createState() => _PlacesFoodPageState();
}

class _PlacesFoodPageState extends State<PlacesFoodPage> {
  Place? _editPlace;
  FoodItem? _editFood;
  AddLineTarget? _adding;

  Trip get trip => widget.trip;

  void _open({Place? editPlace, FoodItem? editFood, AddLineTarget? adding}) {
    widget.registry.commitPending();
    setState(() {
      _editPlace = editPlace;
      _editFood = editFood;
      _adding = adding;
    });
  }

  void _reset() {
    if (!mounted) return;
    setState(() {
      _editPlace = null;
      _editFood = null;
      _adding = null;
    });
  }

  void _commitPlace(Place? place, String text) {
    final t = text.trim();
    final state = AppScope.of(context);
    // "Name — area" splits into the two parts; plain text is just a name.
    String name = t, area = '';
    if (t.contains('—')) {
      final parts = t.split('—');
      name = parts.first.trim();
      area = parts.sublist(1).join('—').trim();
    }
    if (place != null) {
      if (t.isEmpty) {
        state.removePlace(trip, place);
      } else {
        state.updatePlace(place, name: name, area: area);
      }
    } else if (t.isNotEmpty) {
      state.addPlace(trip, name, area: area);
    }
    _reset();
  }

  void _commitFood(FoodItem? item, String text) {
    final t = text.trim();
    final state = AppScope.of(context);
    if (item != null) {
      if (t.isEmpty) {
        state.removeFood(trip, item);
      } else {
        state.updateFood(item, t);
      }
    } else if (t.isNotEmpty) {
      state.addFood(trip, t);
    }
    _reset();
  }

  @override
  Widget build(BuildContext context) {
    return BookPageScaffold(
      headLeft: 'THE PLAN · PLACES & FOOD',
      headRight: trip.name.toUpperCase(),
      folio: widget.data.folio,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final block in widget.data.blocks) _block(block),
        ],
      ),
    );
  }

  Widget _block(PlanBlock block) {
    final h = block.height(widget.metrics);
    final child = switch (block) {
      GroupHeaderBlock() => _groupHeader(block),
      PlaceBlock() => _placeRow(block),
      FoodBlock() => _foodRow(block),
      AddLineBlock() => _addRow(block),
      _ => const SizedBox.shrink(),
    };
    return SizedBox(height: h, child: child);
  }

  Widget _groupHeader(GroupHeaderBlock block) {
    return Padding(
      padding: const EdgeInsets.only(
        top: BookLayout.dayHeaderTop,
        bottom: BookLayout.dayHeaderGapBelow,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.only(bottom: BookLayout.dayHeaderPadBottom),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: BookColors.hairlineOnPaper)),
        ),
        child: Text(block.label, style: BookStyles.groupHeader),
      ),
    );
  }

  Widget _deletable({
    required Key key,
    required VoidCallback onDelete,
    required Widget child,
  }) {
    return Dismissible(
      key: key,
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        color: BookColors.text,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Delete',
          style: TlbType.sans(size: 13, weight: FontWeight.w600, color: BookColors.paper),
        ),
      ),
      child: child,
    );
  }

  Widget _placeRow(PlaceBlock block) {
    final place = block.place;
    if (_editPlace == place) {
      return BookLineEditor(
        key: ObjectKey(place),
        registry: widget.registry,
        initialText: place.area.isEmpty ? place.name : '${place.name} — ${place.area}',
        onCommit: (text) => _commitPlace(place, text),
      );
    }
    return _deletable(
      key: ObjectKey(place),
      onDelete: () => AppScope.of(context).removePlace(trip, place),
      child: Tappable(
        onTap: () => _open(editPlace: place),
        child: Padding(
          padding: const EdgeInsets.only(bottom: BookLayout.rowGap),
          child: Text.rich(
            TextSpan(
              text: place.name,
              style: BookStyles.planItem,
              children: [
                if (place.area.isNotEmpty)
                  TextSpan(
                    text: ' — ${place.area}',
                    style: BookStyles.planItem.copyWith(color: BookColors.mutedOnPaper),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _foodDot(bool done) {
    return Container(
      width: BookLayout.foodDot,
      height: BookLayout.foodDot,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? BookColors.text : null,
        border: Border.all(color: BookColors.hairlineOnPaper, width: 1.5),
      ),
    );
  }

  Widget _foodRow(FoodBlock block) {
    final item = block.item;
    if (_editFood == item) {
      return BookLineEditor(
        key: ObjectKey(item),
        registry: widget.registry,
        initialText: item.text,
        leading: _foodDot(false),
        onCommit: (text) => _commitFood(item, text),
      );
    }
    return _deletable(
      key: ObjectKey(item),
      onDelete: () => AppScope.of(context).removeFood(trip, item),
      child: Padding(
        padding: const EdgeInsets.only(bottom: BookLayout.rowGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tappable(
              onTap: () => AppScope.of(context).toggleFood(trip, item),
              child: _foodDot(item.done),
            ),
            const SizedBox(width: BookLayout.foodDotGap),
            Expanded(
              child: Tappable(
                onTap: () => _open(editFood: item),
                child: Text(
                  item.text,
                  style: item.done
                      ? BookStyles.planItem.copyWith(
                          color: BookColors.mutedOnPaper,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: BookColors.mutedOnPaper,
                        )
                      : BookStyles.planItem,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addRow(AddLineBlock block) {
    if (_adding == block.target) {
      return BookLineEditor(
        registry: widget.registry,
        initialText: '',
        leading: block.target == AddLineTarget.food ? _foodDot(false) : null,
        onCommit: (text) => block.target == AddLineTarget.place
            ? _commitPlace(null, text)
            : _commitFood(null, text),
      );
    }
    return Tappable(
      onTap: () => _open(adding: block.target),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(block.label, style: BookStyles.addRow),
      ),
    );
  }
}
