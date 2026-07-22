import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/common.dart';
import '../book_editing.dart';
import '../page_chrome.dart';
import '../pagination.dart';

/// 07 — an itinerary page, editable in place: tap any line to edit it, swipe
/// a row left to delete, press-and-hold to drag-reorder within the day,
/// "+ Add" ends each day. Content was measured by the paginator, so the
/// column always fits — the page never scrolls.
class PlanPage extends StatefulWidget {
  const PlanPage({
    super.key,
    required this.trip,
    required this.data,
    required this.registry,
    required this.metrics,
  });

  final Trip trip;
  final PlanPageData data;
  final EditRegistry registry;
  final BookMetrics metrics;

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  ItineraryItem? _editItem;
  int? _addDay;

  // Press-and-hold drag-reorder within a day.
  ItineraryItem? _dragItem;
  double _dragDy = 0;

  Trip get trip => widget.trip;

  void _open({ItineraryItem? editItem, int? addDay}) {
    widget.registry.commitPending();
    setState(() {
      _editItem = editItem;
      _addDay = addDay;
    });
  }

  void _commitItem(int day, ItineraryItem? item, String text, String? time) {
    final t = text.trim();
    final state = AppScope.of(context);
    if (item != null) {
      if (t.isEmpty) {
        state.removeItineraryItem(trip, item);
      } else {
        state.updateItineraryItem(item, text: t, time: time);
      }
    } else if (t.isNotEmpty) {
      state.addItineraryItem(trip, day, t, time: time);
    }
    if (mounted) {
      setState(() {
        _editItem = null;
        _addDay = null;
      });
    }
  }

  // ---- reorder geometry ----

  /// The dragged item's day-run on this page, in order.
  List<ItemBlock> _run(ItineraryItem item) => [
        for (final b in widget.data.blocks)
          if (b is ItemBlock && b.item.day == item.day) b,
      ];

  /// The slot the dragged row currently hovers over, from cumulative heights.
  int _slot(List<ItemBlock> run, List<double> heights, int origin) {
    var originTop = 0.0;
    for (var i = 0; i < origin; i++) {
      originTop += heights[i];
    }
    final center = originTop + heights[origin] / 2 + _dragDy;
    var slot = origin;
    if (_dragDy > 0) {
      var top = originTop + heights[origin];
      for (var i = origin + 1; i < run.length; i++) {
        if (center > top + heights[i] / 2) slot = i;
        top += heights[i];
      }
    } else if (_dragDy < 0) {
      var top = originTop;
      for (var i = origin - 1; i >= 0; i--) {
        top -= heights[i];
        if (center < top + heights[i] / 2) slot = i;
      }
    }
    return slot;
  }

  void _endDrag() {
    final item = _dragItem;
    if (item == null) return;
    final run = _run(item);
    final heights = [for (final b in run) b.height(widget.metrics)];
    final origin = run.indexWhere((b) => b.item == item);
    if (origin >= 0) {
      final slot = _slot(run, heights, origin);
      if (slot != origin) {
        final dayItems = trip.itineraryOfDay(item.day);
        final firstIdx = dayItems.indexOf(run.first.item);
        AppScope.of(context).reorderItineraryItem(trip, item, firstIdx + slot);
      }
    }
    setState(() {
      _dragItem = null;
      _dragDy = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BookPageScaffold(
      headLeft: 'THE PLAN · ITINERARY',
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
      DayHeaderBlock() => _dayHeader(block),
      ItemBlock() => _itemRow(block),
      AddItemBlock() => _addRow(block),
      _ => const SizedBox.shrink(),
    };
    return SizedBox(height: h, child: child);
  }

  Widget _dayHeader(DayHeaderBlock block) {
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

  Widget _itemRow(ItemBlock block) {
    final item = block.item;
    if (_editItem == item) {
      return ItineraryLineEditor(
        key: ObjectKey(item),
        registry: widget.registry,
        initialText: item.text,
        initialTime: item.time,
        // Persist a picked time to the model at once, so it survives even if
        // the editor is torn down without a commit (e.g. a page turn).
        onTimeChanged: (time) => AppScope.of(context)
            .updateItineraryItem(item, text: item.text, time: time),
        onCommit: (text, time) => _commitItem(item.day, item, text, time),
      );
    }

    Widget row = Padding(
      padding: const EdgeInsets.only(bottom: BookLayout.rowGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: BookLayout.timeColW,
            child: Text(item.time ?? '', style: BookStyles.planTime),
          ),
          const SizedBox(width: BookLayout.timeGap),
          Expanded(child: Text(item.text, style: BookStyles.planItem)),
        ],
      ),
    );

    final dragging = _dragItem == item;
    if (dragging) {
      // The lifted row tracks the finger; a paper backing + lift shadow.
      row = Transform.translate(
        offset: Offset(0, _dragDy),
        child: Container(
          decoration: BoxDecoration(
            color: BookColors.paper,
            boxShadow: [
              BoxShadow(
                offset: const Offset(0, 12),
                blurRadius: 26,
                color: const Color(0xFF2B2A27).withValues(alpha: 0.3),
              ),
            ],
          ),
          child: row,
        ),
      );
    } else if (_dragItem != null && _dragItem!.day == item.day) {
      // Rows between the origin and the hovered slot step aside.
      final run = _run(_dragItem!);
      final heights = [for (final b in run) b.height(widget.metrics)];
      final origin = run.indexWhere((b) => b.item == _dragItem);
      final index = run.indexWhere((b) => b.item == item);
      if (origin >= 0 && index >= 0) {
        final slot = _slot(run, heights, origin);
        var shift = 0.0;
        if (origin < slot && index > origin && index <= slot) {
          shift = -heights[origin];
        } else if (slot < origin && index >= slot && index < origin) {
          shift = heights[origin];
        }
        if (shift != 0) row = Transform.translate(offset: Offset(0, shift), child: row);
      }
    }

    return Dismissible(
      key: ObjectKey(item),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => AppScope.of(context).removeItineraryItem(trip, item),
      background: Container(
        color: BookColors.text,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Delete',
          style: TlbType.sans(size: 13, weight: FontWeight.w600, color: BookColors.paper),
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(editItem: item),
        onLongPressStart: (_) {
          widget.registry.commitPending();
          setState(() {
            _dragItem = item;
            _dragDy = 0;
          });
        },
        onLongPressMoveUpdate: (d) => setState(() => _dragDy = d.offsetFromOrigin.dy),
        onLongPressEnd: (_) => _endDrag(),
        onLongPressCancel: () => setState(() {
          _dragItem = null;
          _dragDy = 0;
        }),
        child: row,
      ),
    );
  }

  Widget _addRow(AddItemBlock block) {
    if (_addDay == block.day) {
      return ItineraryLineEditor(
        registry: widget.registry,
        initialText: '',
        initialTime: null,
        onCommit: (text, time) => _commitItem(block.day, null, text, time),
      );
    }
    return Tappable(
      onTap: () => _open(addDay: block.day),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text('+ Add', style: BookStyles.addRow),
      ),
    );
  }
}
