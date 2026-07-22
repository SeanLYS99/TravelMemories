import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_life_book/main.dart';
import 'package:travel_life_book/screens/book/pages/cover_page.dart';
import 'package:travel_life_book/screens/book/pages/diary_page.dart';
import 'package:travel_life_book/screens/book/pages/places_food_page.dart';
import 'package:travel_life_book/screens/book/pages/plan_page.dart';
import 'package:travel_life_book/state/app_state.dart';

import 'book_screen_test.dart' show turnPages;
import 'fixtures.dart';

/// Phone-shaped viewport so the whole shelf grid is laid out.
void _sizePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 930);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Sign in and skip onboarding, landing on the shelf.
Future<void> _toShelf(WidgetTester tester, {bool seeded = false}) async {
  _sizePhone(tester);
  await tester.pumpWidget(
    TravelLifeBookApp(initialState: seeded ? seededState() : null),
  );
  await tester.tap(find.text('Continue with Apple'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
}

/// Open Kyoto's book and turn to the first plan page.
Future<void> _toKyotoPlanPage(WidgetTester tester) async {
  await _toShelf(tester, seeded: true);
  await tester.tap(find.text('Kyoto'));
  await tester.pumpAndSettle();
  await turnPages(tester, 1);
}

/// The single inline editor field on the current plan-style page.
Finder _planField() => find.descendant(
    of: find.byType(PlanPage), matching: find.byType(TextField));

Finder _pfField() => find.descendant(
    of: find.byType(PlacesFoodPage), matching: find.byType(TextField));

/// Type into the currently-open inline editor and commit with the keyboard
/// "done" action.
Future<void> _commitField(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field.first, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign-in screen shows wordmark and auth options', (tester) async {
    await tester.pumpWidget(const TravelLifeBookApp());

    expect(find.text('Travel Life Book'), findsOneWidget);
    expect(find.text('Plan the trip. Keep the memories.'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Use email instead'), findsOneWidget);
  });

  testWidgets('a fresh install lands on an empty shelf', (tester) async {
    _sizePhone(tester);
    await tester.pumpWidget(const TravelLifeBookApp());

    await tester.tap(find.text('Continue with Apple'));
    await tester.pumpAndSettle();
    expect(find.text('1 OF 2'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    // No seed data: the shelf is empty, not full of sample trips.
    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('No trips yet'), findsOneWidget);
    expect(find.text('Kyoto'), findsNothing);
  });

  testWidgets('a new trip is typed straight onto the cover and saved',
      (tester) async {
    await _toShelf(tester);

    // "+ New trip" opens a blank book at its cover.
    await tester.tap(find.text('New trip'));
    await tester.pumpAndSettle();
    expect(find.text('swipe left to plan the trip →'), findsOneWidget);

    // The trip name is typed on the cloth; Save returns to the shelf.
    final title = find
        .descendant(of: find.byType(CoverPage), matching: find.byType(TextField))
        .first;
    await tester.enterText(title, 'Bali');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('No trips yet'), findsNothing);
    expect(find.text('Bali'), findsOneWidget);
    expect(find.text('Planning'), findsOneWidget);
  });

  testWidgets('an untouched draft silently vanishes on the way out',
      (tester) async {
    await _toShelf(tester);

    await tester.tap(find.text('New trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Nothing was entered — no book appears on the shelf.
    expect(find.text('No trips yet'), findsOneWidget);
  });

  testWidgets('itinerary lines are edited inline on the plan page',
      (tester) async {
    await _toKyotoPlanPage(tester);

    // "+ Add" on day 1 opens an inline editor right on the page.
    await tester.tap(
        find.descendant(of: find.byType(PlanPage), matching: find.text('+ Add')).first);
    await tester.pumpAndSettle();
    await _commitField(tester, _planField(), 'Sunrise walk');
    expect(find.text('Sunrise walk'), findsOneWidget);

    // Tap the line to edit it in place.
    await tester.tap(find.text('Sunrise walk'));
    await tester.pumpAndSettle();
    await _commitField(tester, _planField(), 'Sunset walk');
    expect(find.text('Sunset walk'), findsOneWidget);
    expect(find.text('Sunrise walk'), findsNothing);

    // Editing to empty deletes the line.
    await tester.tap(find.text('Sunset walk'));
    await tester.pumpAndSettle();
    await _commitField(tester, _planField(), '');
    expect(find.text('Sunset walk'), findsNothing);
  });

  testWidgets('the time sheet sets a time from the plan page', (tester) async {
    await _toKyotoPlanPage(tester);

    // Tap the 14:10 line to edit; tap its time to open the sheet.
    await tester.tap(find.text('Arrive KIX'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('14:10'));
    await tester.pumpAndSettle();
    expect(find.text('Clear time'), findsOneWidget);
    expect(find.text('Set'), findsOneWidget);

    // Tap the visible hour '13' (one above centre); the wheel scrolls to it.
    await tester.tap(find.text('13'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // The line's time is now 13:10, not 14:10.
    expect(find.text('13:10'), findsOneWidget);
    expect(find.text('14:10'), findsNothing);
  });

  testWidgets('places and food live on one page; the circle strikes a line',
      (tester) async {
    await _toShelf(tester, seeded: true);
    await tester.tap(find.text('Kyoto'));
    await tester.pumpAndSettle();
    await turnPages(tester, 2);
    expect(find.text('THE PLAN · PLACES & FOOD'), findsOneWidget);

    // Places: "Name — area" renders as one serif line.
    await tester.tap(find.text('+ Add place'));
    await tester.pumpAndSettle();
    await _commitField(tester, _pfField(), 'Tanah Lot — Tabanan');
    expect(find.text('Tanah Lot — Tabanan', findRichText: true), findsOneWidget);

    // Food: add a line, then tap its circle to strike it through.
    await tester.tap(
        find.descendant(of: find.byType(PlacesFoodPage), matching: find.text('+ Add')));
    await tester.pumpAndSettle();
    await _commitField(tester, _pfField(), 'Babi guling');

    final foodText = tester.widget<Text>(find.text('Babi guling'));
    expect(foodText.style?.decoration, isNot(TextDecoration.lineThrough));

    final circle = find.descendant(
      of: find.byType(PlacesFoodPage),
      matching: find.byWidgetPredicate((w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle),
    );
    await tester.tap(circle.first);
    await tester.pumpAndSettle();
    final foodDone = tester.widget<Text>(find.text('Babi guling'));
    expect(foodDone.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('every trip day gets a diary page that autosaves', (tester) async {
    await _toShelf(tester, seeded: true);
    await tester.tap(find.text('Kyoto'));
    await tester.pumpAndSettle();
    await turnPages(tester, 3);

    // Day 1's page carries its written entry.
    expect(find.text('DAY 1 · APRIL 6'), findsOneWidget);
    final day1 = find.descendant(
      of: find.byWidgetPredicate((w) => w is DiaryPage && w.day == 1),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(day1).controller?.text,
      'We landed in rain, the good kind.',
    );

    // Typing autosaves: the floating header says "Saving…", then quiets.
    await tester.enterText(day1, 'We landed in rain.');
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Saving…'), findsNothing);

    // Later days exist even with nothing written — the empty prompt shows.
    await turnPages(tester, 1);
    expect(find.text('DAY 2 · APRIL 7'), findsOneWidget);
    expect(find.text('Write what you want to remember…'), findsWidgets);
  });

  testWidgets('long-press on the shelf opens the delete sheet', (tester) async {
    await _toShelf(tester, seeded: true);

    // Keep it: nothing changes.
    await tester.longPress(find.text('Kyoto'));
    await tester.pumpAndSettle();
    expect(find.text('Delete “Kyoto”?'), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.text('Kyoto'), findsOneWidget);

    // Delete: the trip and its book are gone; Seoul remains.
    await tester.longPress(find.text('Kyoto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete trip and book'));
    await tester.pumpAndSettle();
    expect(find.text('Kyoto'), findsNothing);
    expect(find.text('Seoul'), findsOneWidget);
  });

  testWidgets('press-and-hold drags a line to a new slot in its day',
      (tester) async {
    await _toKyotoPlanPage(tester);

    // Two more lines under day 1.
    for (final text in ['Second stop', 'Third stop']) {
      await tester.tap(find
          .descendant(of: find.byType(PlanPage), matching: find.text('+ Add'))
          .first);
      await tester.pumpAndSettle();
      await _commitField(tester, _planField(), text);
    }
    expect(
      tester.getTopLeft(find.text('Arrive KIX')).dy,
      lessThan(tester.getTopLeft(find.text('Third stop')).dy),
    );

    // Lift the first line and carry it below the other two.
    final rowHeight = tester.getTopLeft(find.text('Second stop')).dy -
        tester.getTopLeft(find.text('Arrive KIX')).dy;
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Arrive KIX')));
    await tester.pump(const Duration(milliseconds: 600)); // long-press
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(Offset(0, rowHeight * 2.2 / 6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    // The line settled at the bottom of the day.
    expect(
      tester.getTopLeft(find.text('Arrive KIX')).dy,
      greaterThan(tester.getTopLeft(find.text('Third stop')).dy),
    );
  });

  test('reorder renumbers a day and leaves other days alone', () {
    final state = AppState();
    final trip = kyotoFixture();
    state.trips.add(trip);
    state.addItineraryItem(trip, 1, 'Second');
    state.addItineraryItem(trip, 1, 'Third');

    final day1 = trip.itineraryOfDay(1);
    expect([for (final i in day1) i.text], ['Arrive KIX', 'Second', 'Third']);

    state.reorderItineraryItem(trip, day1.last, 0);
    expect(
      [for (final i in trip.itineraryOfDay(1)) i.text],
      ['Third', 'Arrive KIX', 'Second'],
    );
    expect([for (final i in trip.itineraryOfDay(1)) i.order], [0, 1, 2]);
    expect(trip.itineraryOfDay(2).single.text, 'Fushimi Inari at dawn');
    state.dispose();
  });
}
