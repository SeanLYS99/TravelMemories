import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/tokens.dart';
import '../page_chrome.dart';
import '../pagination.dart';

/// 09 — the day's diary page: full-width serif, no borders, no Save button —
/// autosaves as you type (the sync label lives in the floating header). One
/// page per trip day; the empty state is an italic serif prompt.
class DiaryPage extends StatefulWidget {
  const DiaryPage({
    super.key,
    required this.trip,
    required this.day,
    required this.number,
  });

  final Trip trip;
  final int day;
  final int number;

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.trip.diaryOfDay(widget.day)?.text ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final state = AppScope.of(context);
    final empty = _controller.text.isEmpty;
    // The page itself never moves for the keyboard; the writing area just
    // ends above it, and the field keeps the caret visible within itself.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return BookPageScaffold(
      headLeft: trip.bookDayLabel(widget.day),
      headRight: trip.name.toUpperCase(),
      folio: '${widget.number}',
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                maxLines: null,
                expands: true,
                cursorWidth: 2,
                cursorColor: BookColors.text,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                style: BookStyles.diaryBody,
                decoration: InputDecoration(
                  isDense: true,
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'Write what you want to remember…',
                  hintStyle: TlbType.serif(
                    size: 18,
                    height: 1.5,
                    style: FontStyle.italic,
                    color: BookColors.mutedOnPaper,
                  ),
                ),
                onChanged: (text) {
                  state.updateDiaryText(trip, state.diaryFor(trip, widget.day), text);
                  // Repaint only for the empty↔non-empty caption transition.
                  if (text.isEmpty != empty) setState(() {});
                },
              ),
            ),
            if (empty)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(
                    'Saves as you type — this page is already part of the book.',
                    style: TlbType.sans(size: 12, height: 1.6, color: BookColors.mutedOnPaper),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
