import 'package:image_picker/image_picker.dart';

const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsFull = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String monthShort(DateTime d) => _monthsShort[d.month - 1];
String monthFull(DateTime d) => _monthsFull[d.month - 1];
String weekdayShort(DateTime d) => _weekdaysShort[d.weekday - 1];

class ItineraryItem {
  ItineraryItem({required this.day, this.time, required this.text});
  final int day;
  String? time;
  String text;
}

class Place {
  Place({required this.name, this.area = ''});
  String name;
  String area;
}

class FoodItem {
  FoodItem({required this.text, this.done = false});
  String text;
  bool done;
}

class DiaryEntry {
  DiaryEntry({
    required this.day,
    this.title,
    this.text = '',
    this.photoCount = 0,
    this.photoLabel,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  final int day;

  /// Optional short title ("Fushimi Inari"); shown as "Day 2 · Fushimi Inari".
  String? title;
  String text;
  int photoCount;

  /// Placeholder caption for the book-page photo block.
  String? photoLabel;
  DateTime updatedAt;
}

class TripPhoto {
  TripPhoto.placeholder(this.placeholderLabel) : file = null;
  TripPhoto.picked(this.file) : placeholderLabel = null;
  final String? placeholderLabel;
  final XFile? file;
}

class Trip {
  Trip({
    required this.name,
    required this.destination,
    required this.coverSeed,
    this.start,
    this.end,
    List<ItineraryItem>? itinerary,
    List<Place>? places,
    List<FoodItem>? food,
    List<DiaryEntry>? diary,
    List<TripPhoto>? photos,
  })  : itinerary = itinerary ?? [],
        places = places ?? [],
        food = food ?? [],
        diary = diary ?? [],
        photos = photos ?? [];

  String name;
  String destination;

  /// Stable per-trip seed the system derives the cover cloth color from.
  final int coverSeed;
  DateTime? start;
  DateTime? end;
  final List<ItineraryItem> itinerary;
  final List<Place> places;
  final List<FoodItem> food;
  final List<DiaryEntry> diary;
  final List<TripPhoto> photos;

  int get dayCount {
    if (start == null || end == null) return 0;
    return end!.difference(start!).inDays + 1;
  }

  DateTime? dateOfDay(int day) => start?.add(Duration(days: day - 1));

  /// "Apr 6 – 11, 2026" (same month) / "Apr 28 – May 2, 2026" / cross-year.
  String get dateRangeLabel {
    final s = start, e = end;
    if (s == null || e == null) return '';
    if (s.year == e.year) {
      if (s.month == e.month) {
        return '${monthShort(s)} ${s.day} – ${e.day}, ${s.year}';
      }
      return '${monthShort(s)} ${s.day} – ${monthShort(e)} ${e.day}, ${s.year}';
    }
    return '${monthShort(s)} ${s.day}, ${s.year} – ${monthShort(e)} ${e.day}, ${e.year}';
  }

  /// "Apr 6 – 11, 2026 · 6 days" — trip header subtitle.
  String get headerSubtitle {
    if (start == null || end == null) return '';
    return '$dateRangeLabel · $dayCount days';
  }

  /// "DAY 1 · MON, APR 6" — itinerary day-group header.
  String dayGroupLabel(int day) {
    final d = dateOfDay(day);
    if (d == null) return 'DAY $day';
    return 'DAY $day · ${weekdayShort(d)}, ${monthShort(d)} ${d.day}'.toUpperCase();
  }

  /// "DAY 2 · APRIL 7" — book-page running head.
  String bookDayLabel(int day) {
    final d = dateOfDay(day);
    if (d == null) return 'DAY $day';
    return 'DAY $day · ${monthFull(d)} ${d.day}'.toUpperCase();
  }

  /// "APRIL 6 – 11, 2026" — book cover dates.
  String get coverDatesLabel {
    final s = start, e = end;
    if (s == null || e == null) return '';
    if (s.year == e.year && s.month == e.month) {
      return '${monthFull(s)} ${s.day} – ${e.day}, ${s.year}'.toUpperCase();
    }
    return dateRangeLabel.toUpperCase();
  }

  /// "Day 2 · Fushimi Inari" (or the date when the entry has no title).
  String entryTitle(DiaryEntry e) {
    if (e.title != null && e.title!.isNotEmpty) return 'Day ${e.day} · ${e.title}';
    final d = dateOfDay(e.day);
    if (d == null) return 'Day ${e.day}';
    return 'Day ${e.day} · ${weekdayShort(d)}, ${monthShort(d)} ${d.day}';
  }

  /// "Apr 7" — diary row date.
  String entryDateShort(DiaryEntry e) {
    final d = dateOfDay(e.day);
    return d == null ? '' : '${monthShort(d)} ${d.day}';
  }

  /// "Tue, Apr 7" — diary editor date line.
  String entryDateLong(DiaryEntry e) {
    final d = dateOfDay(e.day);
    return d == null ? '' : '${weekdayShort(d)}, ${monthShort(d)} ${d.day}';
  }

  int get planItemCount => itinerary.length + places.length + food.length;

  /// The trip's book exists once the trip is over; until then the shelf
  /// book opens the Plan tab instead.
  bool get bookReady => end != null && end!.isBefore(DateTime.now());

  /// Text-only status caption under each shelf book — no pills, no color.
  String get statusLine {
    if (bookReady) return 'Book ready';
    return planItemCount > 0 ? 'Planning · $planItemCount items' : 'Planning';
  }

  /// "APR 6 – 11, 2026" — shelf cover dates.
  String get shelfDatesLabel {
    final s = start, e = end;
    if (s == null || e == null) return '';
    if (s.year == e.year && s.month == e.month) {
      return '${monthShort(s)} ${s.day} – ${e.day}, ${s.year}'.toUpperCase();
    }
    return dateRangeLabel.toUpperCase();
  }
}
