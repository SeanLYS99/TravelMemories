import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/time_picker.dart';
import 'pagination.dart';

/// An open inline editor that can be asked to persist its in-progress
/// content before it is torn down (page turn, another line tapped, Save).
abstract class PendingCommit {
  void commitPending();
}

/// Exactly one inline editor is open across the whole book. Editors register
/// on mount and deregister on dispose; the book flushes the active editor
/// before page turns and pops. Plain field assignments only — these run
/// during build/dispose, so they must not call setState.
class EditRegistry {
  PendingCommit? _active;

  /// The active editor's field context, for the keyboard lift.
  BuildContext? activeFieldContext;

  void mount(PendingCommit editor, [BuildContext? fieldContext]) {
    _active = editor;
    activeFieldContext = fieldContext;
  }

  void unmount(PendingCommit editor) {
    if (identical(_active, editor)) {
      _active = null;
      activeFieldContext = null;
    }
  }

  void commitPending() => _active?.commitPending();
}

/// Inline itinerary line editor, book-styled: a tappable mono time slot
/// (opens the time sheet; 2px umber underline while it is open) plus a serif
/// text field. Committing (Return, or leaving the field) hands both back.
class ItineraryLineEditor extends StatefulWidget {
  const ItineraryLineEditor({
    super.key,
    required this.registry,
    required this.initialText,
    required this.initialTime,
    required this.onCommit,
    this.onTimeChanged,
  });

  final EditRegistry registry;
  final String initialText;
  final String? initialTime;
  final void Function(String text, String? time) onCommit;

  /// Called when the time picker returns for an EXISTING item, so the picked
  /// time is persisted immediately (null for add-rows — no model item yet).
  final void Function(String? time)? onTimeChanged;

  @override
  State<ItineraryLineEditor> createState() => _ItineraryLineEditorState();
}

class _ItineraryLineEditorState extends State<ItineraryLineEditor>
    implements PendingCommit {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);
  late final FocusNode _node = FocusNode()..addListener(_onFocus);
  late TimeOfDay? _time = _parse(widget.initialTime);
  bool _committed = false;
  bool _suppressCommit = false;
  bool _pickingTime = false;

  @override
  void initState() {
    super.initState();
    widget.registry.mount(this, context);
  }

  @override
  void commitPending() => _commit();

  static TimeOfDay? _parse(String? hhmm) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String? get _timeString {
    final t = _time;
    if (t == null) return null;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  void _onFocus() {
    if (!_node.hasFocus && !_suppressCommit) _commit();
  }

  void _commit() {
    if (_committed) return;
    _committed = true;
    widget.onCommit(_controller.text, _timeString);
  }

  Future<void> _pickTime() async {
    _suppressCommit = true;
    setState(() => _pickingTime = true);
    final result = await showTlbTimePicker(context, initial: _time);
    if (!mounted) return;
    setState(() => _pickingTime = false);
    if (result != null) {
      setState(() => _time = result.kind == TimePickKind.clear ? null : result.time);
      // Persist to the model right away for existing items.
      widget.onTimeChanged?.call(_timeString);
    }
    _suppressCommit = false;
    _node.requestFocus();
  }

  @override
  void dispose() {
    widget.registry.unmount(this);
    _node.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BookLayout.rowGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Tappable(
            onTap: _pickTime,
            child: Container(
              width: BookLayout.timeColW,
              decoration: _pickingTime
                  ? BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: TlbColors.of(context).accent,
                          width: 2,
                        ),
                      ),
                    )
                  : null,
              child: Text(_timeString ?? '—', style: BookStyles.planTime),
            ),
          ),
          const SizedBox(width: BookLayout.timeGap),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _node,
              autofocus: true,
              cursorWidth: 2,
              cursorColor: BookColors.text,
              style: BookStyles.planItem,
              decoration: InputDecoration(
                isDense: true,
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Add a plan…',
                hintStyle: BookStyles.planItem.copyWith(
                  color: BookColors.mutedOnPaper,
                  fontStyle: FontStyle.italic,
                ),
              ),
              onSubmitted: (_) => _commit(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline single-line serif editor for places and food lines. Commits on
/// Return or when focus leaves. An optional [leading] widget (the to-eat
/// circle) sits ahead of the field.
class BookLineEditor extends StatefulWidget {
  const BookLineEditor({
    super.key,
    required this.registry,
    required this.initialText,
    required this.onCommit,
    this.leading,
  });

  final EditRegistry registry;
  final String initialText;
  final ValueChanged<String> onCommit;
  final Widget? leading;

  @override
  State<BookLineEditor> createState() => _BookLineEditorState();
}

class _BookLineEditorState extends State<BookLineEditor> implements PendingCommit {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);
  late final FocusNode _node = FocusNode()..addListener(_onFocus);
  bool _committed = false;

  @override
  void initState() {
    super.initState();
    widget.registry.mount(this, context);
  }

  @override
  void commitPending() => _commit();

  void _onFocus() {
    if (!_node.hasFocus) _commit();
  }

  void _commit() {
    if (_committed) return;
    _committed = true;
    widget.onCommit(_controller.text);
  }

  @override
  void dispose() {
    widget.registry.unmount(this);
    _node.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BookLayout.rowGap),
      child: Row(
        children: [
          if (widget.leading != null) ...[
            widget.leading!,
            const SizedBox(width: BookLayout.foodDotGap),
          ],
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _node,
              autofocus: true,
              cursorWidth: 2,
              cursorColor: BookColors.text,
              style: BookStyles.planItem,
              decoration: const InputDecoration(
                isDense: true,
                isCollapsed: true,
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _commit(),
            ),
          ),
        ],
      ),
    );
  }
}
