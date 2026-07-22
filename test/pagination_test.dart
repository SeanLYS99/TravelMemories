import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_life_book/models/models.dart';
import 'package:travel_life_book/screens/book/pagination.dart';

Trip _trip({int days = 2, int itemsDay1 = 0}) => Trip(
      name: 'Kyoto',
      destination: 'Kyoto, Japan',
      coverSeed: 0,
      start: DateTime(2026, 4, 6),
      end: DateTime(2026, 4, 5 + days),
      itinerary: [
        for (var i = 0; i < itemsDay1; i++)
          ItineraryItem(day: 1, text: 'Item number $i for the day', order: i),
      ],
    );

BookMetrics _metrics() => BookMetrics(
      pageSize: const Size(402, 874),
      textScaler: TextScaler.noScaling,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('roman numerals', () {
    expect(romanNumeral(1), 'i');
    expect(romanNumeral(2), 'ii');
    expect(romanNumeral(4), 'iv');
    expect(romanNumeral(9), 'ix');
    expect(romanNumeral(14), 'xiv');
  });

  test('page order: cover → plan (roman) → places & food → per-day diary → end',
      () {
    final pages = paginate(_trip(days: 6), _metrics());

    expect(pages.first, isA<CoverPageData>());
    expect(pages.last, isA<EndPageData>());

    final plan = pages.whereType<PlanPageData>().toList();
    final pf = pages.whereType<PlacesFoodPageData>().toList();
    final diary = pages.whereType<DiaryPageData>().toList();

    expect(plan.single.folio, 'i');
    expect(pf.single.folio, 'ii');
    expect([for (final d in diary) d.day], [1, 2, 3, 4, 5, 6]);
    expect([for (final d in diary) d.number], [1, 2, 3, 4, 5, 6]);

    // Front matter precedes the diary body.
    expect(pages.indexOf(pf.single), lessThan(pages.indexOf(diary.first)));
  });

  test('a dateless trip still gets one day group and one diary page', () {
    final trip = Trip(name: 'Bali', destination: '', coverSeed: 0);
    final pages = paginate(trip, _metrics());

    expect(pages.whereType<PlanPageData>(), hasLength(1));
    expect(pages.whereType<DiaryPageData>().single.day, 1);
  });

  test('long itinerary flows onto continuation pages — a page never scrolls',
      () {
    final m = _metrics();
    final pages = paginate(_trip(days: 1, itemsDay1: 40), m);
    final plan = pages.whereType<PlanPageData>().toList();

    expect(plan.length, greaterThan(1));
    expect(plan[0].folio, 'i');
    expect(plan[1].folio, 'ii');

    // Continuation pages reopen with the day header marked (CONT.).
    final cont = plan[1].blocks.first;
    expect(cont, isA<DayHeaderBlock>());
    expect((cont as DayHeaderBlock).cont, isTrue);

    // Every page's blocks fit inside the content area.
    for (final page in plan) {
      final used = page.blocks.fold(0.0, (sum, b) => sum + b.height(m));
      expect(used, lessThanOrEqualTo(m.contentHeight + 0.001));
    }

    // Every item appears exactly once across the pages.
    final items = [
      for (final page in plan)
        for (final block in page.blocks)
          if (block is ItemBlock) block.item.text,
    ];
    expect(items, hasLength(40));
    expect(items.toSet(), hasLength(40));
  });

  test('widow rule: a header is never a page\'s last block', () {
    final m = _metrics();
    for (var count = 0; count <= 30; count++) {
      final pages = paginate(_trip(days: 3, itemsDay1: count), m);
      for (final page in pages) {
        final blocks = switch (page) {
          PlanPageData(:final blocks) => blocks,
          PlacesFoodPageData(:final blocks) => blocks,
          _ => const <PlanBlock>[],
        };
        if (blocks.isEmpty) continue;
        expect(blocks.last, isNot(isA<DayHeaderBlock>()),
            reason: 'day header widowed with $count items');
        expect(blocks.last, isNot(isA<GroupHeaderBlock>()),
            reason: 'group header widowed with $count items');
      }
    }
  });
}
