import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'common.dart';

/// What the custom time picker returned. Cancelling (tapping the scrim)
/// returns null; the sheet distinguishes "Set" from "Clear time".
enum TimePickKind { set, clear }

class TimePickResult {
  const TimePickResult.set(TimeOfDay this.time) : kind = TimePickKind.set;
  const TimePickResult.clear()
      : kind = TimePickKind.clear,
        time = null;
  final TimePickKind kind;
  final TimeOfDay? time;
}

/// Custom time picker (design: "Time picker"). A bottom sheet over a scrim
/// with a grab handle, a Clear time / Time / Set header, and two mono wheels
/// (hours 00–23, minutes in 5-minute steps) framed by a center selection band.
Future<TimePickResult?> showTlbTimePicker(
  BuildContext context, {
  TimeOfDay? initial,
}) {
  final c = TlbColors.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<TimePickResult>(
    context: context,
    // Scrim tones from the spec: warm ink at 32% (light), black at 45% (dark).
    barrierColor: dark ? const Color(0x73000000) : const Color(0x522B2A27),
    backgroundColor: dark ? c.surface : c.bg,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    builder: (_) => _TimeSheet(initial: initial),
  );
}

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initial});
  final TimeOfDay? initial;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  static const _extent = 40.0;
  static const _minuteStep = 5;

  late int _hour;
  late int _minuteIndex; // index into 0,5,10,…,55
  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minuteCtrl;

  @override
  void initState() {
    super.initState();
    final now = TimeOfDay.now();
    final t = widget.initial ?? now;
    _hour = t.hour;
    // Snap the incoming minute to the nearest 5-minute slot.
    _minuteIndex = ((t.minute + _minuteStep ~/ 2) ~/ _minuteStep) % (60 ~/ _minuteStep);
    _hourCtrl = FixedExtentScrollController(initialItem: _hour);
    _minuteCtrl = FixedExtentScrollController(initialItem: _minuteIndex);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    final c = TlbColors.of(context);
    return SizedBox(
      width: 62,
      height: 176,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: _extent,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 1.7,
        perspective: 0.0032,
        useMagnifier: true,
        magnification: 1.28,
        overAndUnderCenterOpacity: 0.45,
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          // Tapping a number scrolls the wheel to centre it, as well as the
          // usual drag-to-select.
          builder: (_, i) => Tappable(
            onTap: () => controller.animateToItem(
              i,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
            child: Center(
              child: Text(
                label(i),
                style: TlbType.mono(
                  size: 22,
                  lsEm: 0,
                  weight: FontWeight.w400,
                  color: c.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grab handle.
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: c.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header: Clear time · Time · Set.
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Tappable(
                  onTap: () =>
                      Navigator.of(context).pop(const TimePickResult.clear()),
                  child: Text('Clear time', style: TlbType.sans(size: 14, color: c.muted)),
                ),
                Text(
                  'Time',
                  style: TlbType.sans(size: 15, weight: FontWeight.w600, color: c.ink),
                ),
                Tappable(
                  onTap: () => Navigator.of(context).pop(
                    TimePickResult.set(
                      TimeOfDay(hour: _hour, minute: _minuteIndex * _minuteStep),
                    ),
                  ),
                  child: Text(
                    'Set',
                    style: TlbType.sans(size: 15, weight: FontWeight.w600, color: c.ink),
                  ),
                ),
              ],
            ),
          ),
          // Wheels with a center selection band.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Selection band behind the numbers.
                Positioned(
                  left: 24,
                  right: 24,
                  child: IgnorePointer(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: c.hairline),
                          bottom: BorderSide(color: c.hairline),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _wheel(
                      controller: _hourCtrl,
                      count: 24,
                      label: _two,
                      onChanged: (i) => _hour = i,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        ':',
                        style: TlbType.mono(
                          size: 26,
                          lsEm: 0,
                          weight: FontWeight.w400,
                          color: c.ink,
                        ),
                      ),
                    ),
                    _wheel(
                      controller: _minuteCtrl,
                      count: 60 ~/ _minuteStep,
                      label: (i) => _two(i * _minuteStep),
                      onChanged: (i) => _minuteIndex = i,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 20 + bottomInset),
        ],
      ),
    );
  }
}
