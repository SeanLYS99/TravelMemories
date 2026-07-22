import 'package:travel_life_book/models/models.dart';
import 'package:travel_life_book/state/app_state.dart';

/// A finished trip (dates in the past) with plan and diary content — used by
/// the book tests. Fixtures live in tests, not in production state.
Trip kyotoFixture() => Trip(
      name: 'Kyoto',
      destination: 'Kyoto, Japan',
      coverSeed: 0,
      start: DateTime(2026, 4, 6),
      end: DateTime(2026, 4, 11),
      itinerary: [
        ItineraryItem(day: 1, time: '14:10', text: 'Arrive KIX', order: 0),
        ItineraryItem(day: 2, time: '06:30', text: 'Fushimi Inari at dawn', order: 0),
      ],
      diary: [
        DiaryEntry(day: 1, text: 'We landed in rain, the good kind.'),
      ],
      // Day-tagged photos, bound into hand-arranged photo pages in Phase 2.
      photos: [
        TripPhoto.placeholder('train window', day: 1),
        TripPhoto.placeholder('machiya door', day: 1),
        TripPhoto.placeholder('torii gates', day: 2, aspect: 1.5),
        TripPhoto.placeholder('lanterns', day: 2, aspect: 0.7),
        TripPhoto.placeholder('market', day: 2, aspect: 1.0),
        TripPhoto.placeholder('tea house', day: 2, aspect: 1.0),
      ],
    );

/// A still-planning trip (future dates).
Trip seoulFixture() => Trip(
      name: 'Seoul',
      destination: 'Seoul, Korea',
      coverSeed: 1,
      start: DateTime(2099, 11, 12),
      end: DateTime(2099, 11, 18),
    );

/// App state seeded with the two fixtures above, newest first.
AppState seededState() => AppState()..trips.addAll([kyotoFixture(), seoulFixture()]);
