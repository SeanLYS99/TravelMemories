import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_life_book/main.dart';

import 'fixtures.dart';

Future<void> openShelf(WidgetTester tester) async {
  // Phone-shaped viewport so the whole shelf grid is laid out.
  tester.view.physicalSize = const Size(430, 930);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // Seed fixtures so the book flow has a real trip to open.
  await tester.pumpWidget(TravelLifeBookApp(initialState: seededState()));
  await tester.tap(find.text('Continue with Apple'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
}

/// Tapping a trip's book on the shelf opens the Book at the cover.
Future<void> openKyotoBook(WidgetTester tester) async {
  await openShelf(tester);
  await tester.tap(find.text('Kyoto'));
  await tester.pumpAndSettle();
}

/// Drag-turn [turns] pages from the right edge.
Future<void> turnPages(WidgetTester tester, int turns) async {
  final size = tester.getSize(find.byType(Scaffold).last);
  for (var t = 0; t < turns; t++) {
    final gesture =
        await tester.startGesture(Offset(size.width - 30, size.height / 2));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(Offset(-size.width * 0.1, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('book opens on the cover with the drag hint', (tester) async {
    await openKyotoBook(tester);

    expect(find.text('APRIL 6 – 11, 2026'), findsOneWidget);
    expect(find.text('TRAVEL LIFE BOOK'), findsOneWidget);
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
  });

  testWidgets('dragging past 35% commits the page turn', (tester) async {
    await openKyotoBook(tester);

    await turnPages(tester, 1);

    // Page 1 is now the top page (the plan, bound in after the cover); the
    // cover hint is gone.
    expect(find.text('THE PLAN · ITINERARY'), findsOneWidget);
    expect(find.text('drag the page from its right edge →'), findsNothing);
  });

  testWidgets('a short drag settles back to the cover', (tester) async {
    await openKyotoBook(tester);

    final size = tester.getSize(find.byType(Scaffold).last);
    final gesture =
        await tester.startGesture(Offset(size.width - 30, size.height / 2));
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(Offset(-size.width * 0.05, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    // Still on the cover: the first-open hint only renders at rest on page 0.
    expect(find.text('APRIL 6 – 11, 2026'), findsOneWidget);
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
  });

  testWidgets('a rightward swipe turns back a page — never out of the book',
      (tester) async {
    await openKyotoBook(tester);
    await turnPages(tester, 1);
    expect(find.text('THE PLAN · ITINERARY'), findsOneWidget);

    // Swipe right from the left edge: back to the cover.
    final size = tester.getSize(find.byType(Scaffold).last);
    final gesture = await tester.startGesture(Offset(30, size.height / 2));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(Offset(size.width * 0.1, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    // Back on the cover, still inside the book — the shelf only comes back
    // via "‹ Trips".
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
    expect(find.text('+ New trip'), findsNothing);

    // A rightward swipe from the right edge also turns back (direction, not
    // strip, decides): forward once, then back from the right side.
    await turnPages(tester, 1);
    final g2 = await tester.startGesture(Offset(size.width - 30, size.height / 2));
    for (var i = 0; i < 5; i++) {
      await g2.moveBy(Offset(size.width * 0.1, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g2.up();
    await tester.pumpAndSettle();
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
  });

  testWidgets('the floating header fades on stillness and returns on touch',
      (tester) async {
    await openKyotoBook(tester);

    AnimatedOpacity headerOpacity() => tester.widget<AnimatedOpacity>(
          find
              .ancestor(of: find.text('‹ Trips'), matching: find.byType(AnimatedOpacity))
              .first,
        );

    // Visible on open.
    expect(headerOpacity().opacity, 1);

    // Fades after a moment of stillness.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(headerOpacity().opacity, 0);

    // Any touch brings it back.
    await tester.tapAt(const Offset(215, 500));
    await tester.pump();
    expect(headerOpacity().opacity, 1);

    // "‹ Trips" returns to the shelf.
    await tester.tap(find.text('‹ Trips'));
    await tester.pumpAndSettle();
    expect(find.text('+ New trip'), findsOneWidget);
  });

  testWidgets('a planning trip also opens the Book on cover tap', (tester) async {
    await openShelf(tester);

    await tester.tap(find.text('Seoul'));
    await tester.pumpAndSettle();

    expect(find.text('TRAVEL LIFE BOOK'), findsOneWidget);
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
    // No workspace anywhere.
    expect(find.text('Done'), findsNothing);
    expect(find.text('Itinerary'), findsNothing);
  });
}
