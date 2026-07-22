import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'diary_editor_screen.dart';

/// 11 — Diary tab. Serif previews; quiet muted metadata.
class DiaryTab extends StatelessWidget {
  const DiaryTab({super.key, required this.trip});
  final Trip trip;

  void _open(BuildContext context, DiaryEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiaryEditorScreen(trip: trip, entry: entry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final entry in trip.diary)
            Tappable(
              onTap: () => _open(context, entry),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                decoration:
                    BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            trip.entryTitle(entry),
                            style: TlbType.sans(
                                size: 15, weight: FontWeight.w600, color: c.ink),
                          ),
                        ),
                        Text(
                          trip.entryDateShort(entry),
                          style: TlbType.sans(size: 12, color: c.muted),
                        ),
                      ],
                    ),
                    if (entry.text.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TlbType.serif(size: 15, height: 1.55, color: c.muted),
                      ),
                    ],
                    if (entry.photoCount > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${entry.photoCount} photos',
                        style: TlbType.sans(size: 12, color: c.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          Tappable(
            onTap: () {
              final entry = AppScope.of(context).startEntry(trip);
              _open(context, entry);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
              child: Text(
                '+ Write about a day',
                style: TlbType.sans(size: 15, color: c.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
