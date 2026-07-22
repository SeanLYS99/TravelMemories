import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

/// 12–13 — Diary writing. Full-width serif, no visible border, no Save
/// button — autosave only. The sync label is the only sync UI anywhere.
class DiaryEditorScreen extends StatefulWidget {
  const DiaryEditorScreen({super.key, required this.trip, required this.entry});
  final Trip trip;
  final DiaryEntry entry;

  @override
  State<DiaryEditorScreen> createState() => _DiaryEditorScreenState();
}

class _DiaryEditorScreenState extends State<DiaryEditorScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.entry.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _syncLabel(SyncState sync) => switch (sync) {
        SyncState.synced => '', // silence is success
        SyncState.saving => 'Saving…',
        SyncState.pending => 'Still saving — changes are safe on this device',
      };

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final state = AppScope.of(context);
    final trip = widget.trip;
    final entry = widget.entry;
    final empty = _controller.text.isEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Tappable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Text('‹ Diary', style: TlbType.sans(size: 13, color: c.muted)),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          _syncLabel(state.sync),
                          textAlign: TextAlign.right,
                          style: TlbType.sans(size: 12, color: c.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    trip.entryTitle(entry),
                    style: TlbType.sans(size: 20, weight: FontWeight.w700, color: c.ink),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    trip.entryDateLong(entry),
                    style: TlbType.sans(size: 13, color: c.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                child: TextField(
                  controller: _controller,
                  maxLines: null,
                  expands: true,
                  cursorWidth: 2,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  style: TlbType.serif(size: 18, height: 1.6, color: c.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Write what you want to remember…',
                    hintStyle: TlbType.serif(
                      size: 18,
                      height: 1.6,
                      style: FontStyle.italic,
                      color: c.muted,
                    ),
                  ),
                  onChanged: (text) {
                    state.updateDiaryText(trip, entry, text);
                    // Repaint only for the empty→non-empty footer transition.
                    if (text.isEmpty != empty) setState(() {});
                  },
                ),
              ),
            ),
            if (empty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(
                    'Everything saves as you type. No Save button. '
                    'This page becomes a page of the book.',
                    style: TlbType.sans(size: 12, height: 1.6, color: c.muted),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
