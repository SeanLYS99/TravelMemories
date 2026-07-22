import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// 06 — New trip. Plain sheet; fields are hairline-underlined text lines,
/// not boxed inputs.
class NewTripScreen extends StatefulWidget {
  const NewTripScreen({super.key});

  @override
  State<NewTripScreen> createState() => _NewTripScreenState();
}

class _NewTripScreenState extends State<NewTripScreen> {
  final _name = TextEditingController();
  final _destination = TextEditingController();
  DateTimeRange? _dates;

  @override
  void dispose() {
    _name.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dates,
    );
    if (picked != null) setState(() => _dates = picked);
  }

  void _create() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    AppScope.of(context).createTrip(
      name: name,
      destination: _destination.text.trim(),
      start: _dates?.start,
      end: _dates?.end,
    );
    Navigator.of(context).pop();
  }

  String get _datesLabel {
    final d = _dates;
    if (d == null) return 'Add dates';
    final s = d.start, e = d.end;
    if (s.year == e.year && s.month == e.month) {
      return '${monthShort(s)} ${s.day} – ${e.day}, ${s.year}';
    }
    if (s.year == e.year) {
      return '${monthShort(s)} ${s.day} – ${monthShort(e)} ${e.day}, ${s.year}';
    }
    return '${monthShort(s)} ${s.day}, ${s.year} – ${monthShort(e)} ${e.day}, ${e.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Tappable(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TlbType.sans(size: 15, color: c.muted)),
                  ),
                  Text(
                    'New trip',
                    style: TlbType.sans(size: 17, weight: FontWeight.w600, color: c.ink),
                  ),
                  Tappable(
                    onTap: _create,
                    child: Text(
                      'Create',
                      style: TlbType.sans(size: 15, weight: FontWeight.w600, color: c.ink),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: Column(
                children: [
                  _field(c, 'TRIP NAME', _name, autofocus: true),
                  const SizedBox(height: 22),
                  _field(c, 'DESTINATION', _destination),
                  const SizedBox(height: 22),
                  _datesField(c),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TlbColors c, String label, TextEditingController controller,
      {bool autofocus = false}) {
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TlbType.mono(size: 10, lsEm: 0.12, color: c.muted)),
          const SizedBox(height: 7),
          TextField(
            controller: controller,
            autofocus: autofocus,
            cursorWidth: 2,
            style: TlbType.sans(size: 18, color: c.ink),
            decoration: const InputDecoration(
              isDense: true,
              isCollapsed: true,
              border: InputBorder.none,
            ),
          ),
        ],
      ),
    );
  }

  Widget _datesField(TlbColors c) {
    final placeholder = _dates == null;
    return Tappable(
      onTap: _pickDates,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DATES', style: TlbType.mono(size: 10, lsEm: 0.12, color: c.muted)),
            const SizedBox(height: 7),
            Text(
              _datesLabel,
              style: TlbType.sans(size: 18, color: placeholder ? c.muted : c.ink),
            ),
          ],
        ),
      ),
    );
  }
}
