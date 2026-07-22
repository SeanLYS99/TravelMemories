import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../models/models.dart';
import '../../theme/tokens.dart';

/// Fixed page geometry shared by the paginator and the page widgets, so
/// measurement always equals rendering. Book pages: 28pt side margins,
/// running head at top, centered mono folio at the foot.
abstract final class BookLayout {
  static const margin = 28.0;
  static const headTop = 64.0;
  static const headGap = 20.0;
  static const footPad = 42.0;
  static const footGap = 14.0;

  static const dayHeaderTop = 18.0;
  static const dayHeaderPadBottom = 6.0;
  static const dayHeaderGapBelow = 8.0;
  static const rowGap = 8.0;
  static const timeColW = 34.0;
  static const timeGap = 12.0;
  static const foodDot = 16.0;
  static const foodDotGap = 13.0;
}

/// Text styles shared by the paginator and the page widgets.
abstract final class BookStyles {
  static final head = TlbType.mono(size: 10, lsEm: 0.14, color: BookColors.mutedOnPaper);
  static final groupHeader = TlbType.mono(
      size: 9, lsEm: 0.12, weight: FontWeight.w600, color: BookColors.mutedOnPaper);
  static final planItem = TlbType.serif(size: 15, height: 1.5, color: BookColors.text);
  static final planTime = TlbType.mono(
      size: 10, lsEm: 0, weight: FontWeight.w400, color: BookColors.mutedOnPaper);
  static final addRow = TlbType.sans(
      size: 13, weight: FontWeight.w500, color: BookColors.mutedOnPaper);
  static final folio = TlbType.mono(
      size: 10, lsEm: 0, weight: FontWeight.w400, color: BookColors.mutedOnPaper);
  static final diaryBody = TlbType.serif(size: 17, height: 1.65, color: BookColors.text);
}

/// Measures text at the exact styles + text scale the pages render with.
class BookMetrics {
  BookMetrics({required this.pageSize, required this.textScaler});

  final Size pageSize;
  final TextScaler textScaler;

  final Map<String, double> _cache = {};

  double get contentWidth => pageSize.width - 2 * BookLayout.margin;
  double get itemTextWidth => contentWidth - BookLayout.timeColW - BookLayout.timeGap;
  double get foodTextWidth => contentWidth - BookLayout.foodDot - BookLayout.foodDotGap;

  /// Vertical space available to blocks between the running head and folio.
  double get contentHeight =>
      pageSize.height -
      BookLayout.headTop -
      heightOf('X', BookStyles.head, contentWidth) -
      BookLayout.headGap -
      BookLayout.footGap -
      heightOf('0', BookStyles.folio, contentWidth) -
      BookLayout.footPad;

  double heightOf(String text, TextStyle style, double maxWidth) {
    final key = '${style.hashCode}|${maxWidth.toStringAsFixed(1)}|$text';
    return _cache.putIfAbsent(key, () {
      final painter = TextPainter(
        text: TextSpan(text: text.isEmpty ? ' ' : text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout(maxWidth: maxWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    });
  }
}

// ---- Blocks: one measurable line/row of a plan-style page. ----

sealed class PlanBlock {
  const PlanBlock();
  double height(BookMetrics m);
}

/// "DAY 3 · WED, APR 8" with its hairline underline. [cont] marks a group
/// spilling over from the previous page.
class DayHeaderBlock extends PlanBlock {
  const DayHeaderBlock(this.trip, this.day, {this.cont = false});
  final Trip trip;
  final int day;
  final bool cont;

  String get label => cont ? '${trip.dayGroupLabel(day)} (CONT.)' : trip.dayGroupLabel(day);

  @override
  double height(BookMetrics m) =>
      BookLayout.dayHeaderTop +
      m.heightOf(label, BookStyles.groupHeader, m.contentWidth) +
      BookLayout.dayHeaderPadBottom +
      1 +
      BookLayout.dayHeaderGapBelow;
}

/// One itinerary line: mono time column + serif text.
class ItemBlock extends PlanBlock {
  const ItemBlock(this.item);
  final ItineraryItem item;

  @override
  double height(BookMetrics m) =>
      math.max(
        m.heightOf(item.text, BookStyles.planItem, m.itemTextWidth),
        m.heightOf('00:00', BookStyles.planTime, BookLayout.timeColW),
      ) +
      BookLayout.rowGap;
}

/// Muted "+ Add" ending each day. Sized like a one-line item so the inline
/// add-editor swaps in without reflowing the page.
class AddItemBlock extends PlanBlock {
  const AddItemBlock(this.day);
  final int day;

  @override
  double height(BookMetrics m) =>
      m.heightOf(' ', BookStyles.planItem, m.itemTextWidth) + BookLayout.rowGap;
}

/// "PLACES" / "TO EAT" group heading on the places & food page.
class GroupHeaderBlock extends PlanBlock {
  const GroupHeaderBlock(this.title, {this.cont = false});
  final String title;
  final bool cont;

  String get label => cont ? '$title (CONT.)' : title;

  @override
  double height(BookMetrics m) =>
      BookLayout.dayHeaderTop +
      m.heightOf(label, BookStyles.groupHeader, m.contentWidth) +
      BookLayout.dayHeaderPadBottom +
      1 +
      BookLayout.dayHeaderGapBelow;
}

/// One place line ("Tanah Lot — Tabanan").
class PlaceBlock extends PlanBlock {
  const PlaceBlock(this.place);
  final Place place;

  String get label => place.area.isEmpty ? place.name : '${place.name} — ${place.area}';

  @override
  double height(BookMetrics m) =>
      m.heightOf(label, BookStyles.planItem, m.contentWidth) + BookLayout.rowGap;
}

/// One to-eat line: hairline check circle + serif text.
class FoodBlock extends PlanBlock {
  const FoodBlock(this.item);
  final FoodItem item;

  @override
  double height(BookMetrics m) =>
      math.max(
        m.heightOf(item.text, BookStyles.planItem, m.foodTextWidth),
        BookLayout.foodDot,
      ) +
      BookLayout.rowGap;
}

/// "+ Add place" / "+ Add" for the places & food groups.
class AddLineBlock extends PlanBlock {
  const AddLineBlock(this.label, this.target);
  final String label;
  final AddLineTarget target;

  @override
  double height(BookMetrics m) =>
      m.heightOf(' ', BookStyles.planItem, m.contentWidth) + BookLayout.rowGap;
}

enum AddLineTarget { place, food }

// ---- Pages ----

sealed class BookPageData {
  const BookPageData();

  /// Stable identity used to preserve the reader's position (and page-widget
  /// state) across repagination.
  String get key;
}

class CoverPageData extends BookPageData {
  const CoverPageData();
  @override
  String get key => 'cover';
}

/// One itinerary page (front matter, roman folio).
class PlanPageData extends BookPageData {
  const PlanPageData(this.index, this.blocks, this.folio);
  final int index;
  final List<PlanBlock> blocks;
  final String folio;

  @override
  String get key => 'plan:$index';
}

/// One places & food page (front matter, roman folio continues).
class PlacesFoodPageData extends BookPageData {
  const PlacesFoodPageData(this.index, this.blocks, this.folio);
  final int index;
  final List<PlanBlock> blocks;
  final String folio;

  @override
  String get key => 'pf:$index';
}

/// The day's diary page (arabic folio, continuous).
class DiaryPageData extends BookPageData {
  const DiaryPageData(this.day, this.number);
  final int day;
  final int number;

  @override
  String get key => 'diary:$day';
}

class EndPageData extends BookPageData {
  const EndPageData();
  @override
  String get key => 'end';
}

/// Lowercase roman numeral for front-matter folios.
String romanNumeral(int n) {
  const pairs = [
    (1000, 'm'), (900, 'cm'), (500, 'd'), (400, 'cd'),
    (100, 'c'), (90, 'xc'), (50, 'l'), (40, 'xl'),
    (10, 'x'), (9, 'ix'), (5, 'v'), (4, 'iv'), (1, 'i'),
  ];
  final buffer = StringBuffer();
  var rest = n;
  for (final (value, glyph) in pairs) {
    while (rest >= value) {
      buffer.write(glyph);
      rest -= value;
    }
  }
  return buffer.toString();
}

/// Derives the whole book from the trip: cover → itinerary (roman) →
/// places & food (roman continues) → one diary page per trip day (arabic)
/// → end. A page never scrolls: groups spill onto continuation pages with
/// their header repeated, and a header is never left as a page's last block.
List<BookPageData> paginate(Trip trip, BookMetrics m) {
  final days = math.max(1, trip.dayCount);

  // Itinerary groups: header + items + add-row per day.
  final itineraryGroups = <(PlanBlock, List<PlanBlock>)>[
    for (var day = 1; day <= days; day++)
      (
        DayHeaderBlock(trip, day),
        [
          for (final item in trip.itineraryOfDay(day)) ItemBlock(item),
          AddItemBlock(day),
        ],
      ),
  ];

  // Places & food groups.
  final pfGroups = <(PlanBlock, List<PlanBlock>)>[
    (
      const GroupHeaderBlock('PLACES'),
      [
        for (final place in trip.places) PlaceBlock(place),
        const AddLineBlock('+ Add place', AddLineTarget.place),
      ],
    ),
    (
      const GroupHeaderBlock('TO EAT'),
      [
        for (final item in trip.food) FoodBlock(item),
        const AddLineBlock('+ Add', AddLineTarget.food),
      ],
    ),
  ];

  final planPages = _fillPages(itineraryGroups, m);
  final pfPages = _fillPages(pfGroups, m);

  var folio = 0;
  var number = 0;
  return [
    const CoverPageData(),
    for (var i = 0; i < planPages.length; i++)
      PlanPageData(i, planPages[i], romanNumeral(++folio)),
    for (var i = 0; i < pfPages.length; i++)
      PlacesFoodPageData(i, pfPages[i], romanNumeral(++folio)),
    for (var day = 1; day <= days; day++) DiaryPageData(day, ++number),
    const EndPageData(),
  ];
}

/// Greedy top-down fill of grouped blocks into pages of [BookMetrics]
/// contentHeight. Widow rule: a group header must be followed by at least
/// one of its blocks on the same page. Spilled groups repeat their header
/// marked "(CONT.)".
List<List<PlanBlock>> _fillPages(
  List<(PlanBlock, List<PlanBlock>)> groups,
  BookMetrics m,
) {
  final limit = m.contentHeight;
  final pages = <List<PlanBlock>>[];
  var page = <PlanBlock>[];
  var used = 0.0;

  void breakPage() {
    if (page.isNotEmpty) pages.add(page);
    page = <PlanBlock>[];
    used = 0;
  }

  PlanBlock contHeader(PlanBlock header) => switch (header) {
        DayHeaderBlock(:final trip, :final day) => DayHeaderBlock(trip, day, cont: true),
        GroupHeaderBlock(:final title) => GroupHeaderBlock(title, cont: true),
        _ => header,
      };

  for (final (header, blocks) in groups) {
    // Widow rule: the header plus its first block must fit together.
    final lead = header.height(m) + (blocks.isEmpty ? 0 : blocks.first.height(m));
    if (page.isNotEmpty && used + lead > limit) breakPage();
    page.add(header);
    used += header.height(m);

    for (final block in blocks) {
      final h = block.height(m);
      if (used + h > limit && page.isNotEmpty) {
        breakPage();
        final cont = contHeader(header);
        page.add(cont);
        used += cont.height(m);
      }
      page.add(block);
      used += h;
    }
  }
  breakPage();
  if (pages.isEmpty) pages.add(<PlanBlock>[]);
  return pages;
}
