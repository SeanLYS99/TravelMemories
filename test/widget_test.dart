import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_life_book/main.dart';

void main() {
  testWidgets('sign-in screen shows wordmark and auth options', (tester) async {
    await tester.pumpWidget(const TravelLifeBookApp());

    expect(find.text('Travel Life Book'), findsOneWidget);
    expect(find.text('Plan the trip. Keep the memories.'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Use email instead'), findsOneWidget);
  });

  testWidgets('signing in leads to onboarding, then the trip list', (tester) async {
    // Phone-shaped viewport so the whole shelf grid is laid out.
    tester.view.physicalSize = const Size(430, 930);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TravelLifeBookApp());

    await tester.tap(find.text('Continue with Apple'));
    await tester.pumpAndSettle();

    expect(find.text('1 OF 2'), findsOneWidget);
    expect(find.text('Plan it in plain lists.'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Then turn the pages.'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('Kyoto'), findsOneWidget);
    // Past trips read "Book ready"; the future trip is still planning.
    expect(find.text('Book ready'), findsNWidgets(3));
    expect(find.text('Planning · 9 items'), findsOneWidget);
  });
}
