import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_life_book/main.dart';

Future<void> openShelf(WidgetTester tester) async {
  // Phone-shaped viewport so the whole shelf grid is laid out.
  tester.view.physicalSize = const Size(430, 930);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const TravelLifeBookApp());
  await tester.tap(find.text('Continue with Apple'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
}

/// Tapping a finished trip's book on the shelf opens the Book directly.
Future<void> openKyotoBook(WidgetTester tester) async {
  await openShelf(tester);
  await tester.tap(find.text('Kyoto'));
  await tester.pumpAndSettle();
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

    final size = tester.getSize(find.byType(Scaffold).last);
    final start = Offset(size.width - 30, size.height / 2);
    final gesture = await tester.startGesture(start);
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(Offset(-size.width * 0.1, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    // Page 1 is now the top page; the cover hint is gone.
    expect(find.text('DAY 1 · APRIL 6'), findsOneWidget);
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
    // (The next page's text stays in the tree — it is stacked beneath the
    // opaque cover, like the prototype's z-ordering.)
    expect(find.text('APRIL 6 – 11, 2026'), findsOneWidget);
    expect(find.text('drag the page from its right edge →'), findsOneWidget);
  });

  testWidgets('tap reveals the quiet close affordance and it fades', (tester) async {
    await openKyotoBook(tester);

    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 250));
    final closeText = find.text('‹ Kyoto');
    expect(closeText, findsOneWidget);

    await tester.tap(closeText);
    await tester.pumpAndSettle();
    // Back on the shelf.
    expect(find.text('+ New trip'), findsOneWidget);
  });

  testWidgets('a planning trip opens the Plan tab instead of the Book', (tester) async {
    await openShelf(tester);

    await tester.tap(find.text('Seoul'));
    await tester.pumpAndSettle();

    expect(find.text('Itinerary'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('Edit opens the workspace; Done returns to the shelf', (tester) async {
    await openShelf(tester);

    // First Edit belongs to the first shelf book (Kyoto).
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Itinerary'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('+ New trip'), findsOneWidget);
  });
}
