import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../../../state/app_state.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/common.dart';
import '../page_chrome.dart';

/// 06/12 — the cover, editable in place. A brand-new book shows carets and
/// the cream underline invitation; an existing book looks printed until its
/// title or dates are tapped. Everything autosaves as typed.
class CoverPage extends StatefulWidget {
  const CoverPage({super.key, required this.trip, required this.isNew});
  final Trip trip;
  final bool isNew;

  @override
  State<CoverPage> createState() => _CoverPageState();
}

class _CoverPageState extends State<CoverPage> {
  late final TextEditingController _title =
      TextEditingController(text: widget.trip.name);
  late final TextEditingController _destination =
      TextEditingController(text: widget.trip.destination);
  late final FocusNode _titleNode = FocusNode()..addListener(_repaint);
  late final FocusNode _destinationNode = FocusNode()..addListener(_repaint);

  void _repaint() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _destination.dispose();
    _titleNode.dispose();
    _destinationNode.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final trip = widget.trip;
    final state = AppScope.of(context);
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: trip.start != null && trip.end != null
          ? DateTimeRange(start: trip.start!, end: trip.end!)
          : null,
    );
    if (range != null) {
      state.setTripDates(trip, range.start, range.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final state = AppScope.of(context);
    final showTitleLine =
        widget.isNew || _titleNode.hasFocus || _title.text.trim().isEmpty;
    final showDestination = widget.isNew ||
        trip.destination.trim().isNotEmpty ||
        _destinationNode.hasFocus;

    return Container(
      decoration: BoxDecoration(
        gradient: ShelfPalette.clothGradient(trip.coverSeed),
      ),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!widget.isNew) ...[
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
                  ],
                  // Trip name, typed straight onto the cloth.
                  Container(
                    decoration: showTitleLine
                        ? BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: BookColors.paperAlpha(0.5)),
                            ),
                          )
                        : null,
                    child: TextField(
                      controller: _title,
                      focusNode: _titleNode,
                      textAlign: TextAlign.center,
                      cursorWidth: 2,
                      cursorColor: BookColors.coverTitle,
                      style: TlbType.serif(
                        size: widget.isNew ? 44 : 46,
                        height: 1.15,
                        color: BookColors.coverTitle,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: widget.isNew ? 'Trip name' : null,
                        hintStyle: TlbType.serif(
                          size: 44,
                          height: 1.15,
                          style: FontStyle.italic,
                          color: BookColors.paperAlpha(0.55),
                        ),
                      ),
                      onChanged: (text) => state.renameTrip(trip, text),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Dates: tap → system date-range picker.
                  Tappable(
                    onTap: _pickDates,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                      child: Text(
                        trip.start == null ? 'ADD DATES' : trip.coverDatesLabel,
                        style: TlbType.sans(
                          size: 11,
                          weight: FontWeight.w500,
                          letterSpacing: 11 * (trip.start == null ? 0.28 : 0.3),
                          color: BookColors.paperAlpha(0.8),
                        ),
                      ),
                    ),
                  ),
                  if (showDestination) ...[
                    const SizedBox(height: 10),
                    // Destination, small caps.
                    TextField(
                      controller: _destination,
                      focusNode: _destinationNode,
                      textAlign: TextAlign.center,
                      cursorWidth: 1.5,
                      cursorColor: BookColors.paperAlpha(0.8),
                      textCapitalization: TextCapitalization.characters,
                      style: TlbType.sans(
                        size: 10,
                        weight: FontWeight.w500,
                        letterSpacing: 10 * 0.22,
                        color: BookColors.paperAlpha(0.8),
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: widget.isNew ? 'DESTINATION' : null,
                        hintStyle: TlbType.sans(
                          size: 10,
                          weight: FontWeight.w500,
                          letterSpacing: 10 * 0.22,
                          color: BookColors.paperAlpha(0.45),
                        ),
                      ),
                      onChanged: (text) => state.setTripDestination(trip, text),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 52,
            child: IgnorePointer(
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
          ),
          SpineShade(color: Colors.black.withValues(alpha: 0.24), width: 21),
        ],
      ),
    );
  }
}
