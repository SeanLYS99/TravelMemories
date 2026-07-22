import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';

/// Three-state sync label (Firestore offline-queue language).
/// Synced shows nothing — silence is success.
enum SyncState { synced, saving, pending }

class AppState extends ChangeNotifier {
  AppState() : trips = sampleTrips();

  final List<Trip> trips;

  bool signedIn = false;
  bool onboarded = false;

  /// Signed-in account, per spec copy.
  final String accountEmail = 'mika@example.com';
  String get monogram => accountEmail.substring(0, 1).toUpperCase();

  SyncState sync = SyncState.synced;
  Timer? _saveTimer;
  Timer? _stallTimer;

  void completeSignIn() {
    signedIn = true;
    notifyListeners();
  }

  void completeOnboarding() {
    onboarded = true;
    notifyListeners();
  }

  void signOut() {
    signedIn = false;
    notifyListeners();
  }

  Trip createTrip({
    required String name,
    required String destination,
    DateTime? start,
    DateTime? end,
  }) {
    // The system picks the cover color: next unused seed keeps every
    // trip's cloth distinct.
    final seed = trips.isEmpty
        ? 0
        : trips.map((t) => t.coverSeed).reduce((a, b) => a > b ? a : b) + 1;
    final trip = Trip(
      name: name,
      destination: destination,
      coverSeed: seed,
      start: start,
      end: end,
    );
    trips.insert(0, trip);
    notifyListeners();
    return trip;
  }

  void addItineraryItem(Trip trip, int day, String text, {String? time}) {
    trip.itinerary.add(ItineraryItem(day: day, time: time, text: text));
    notifyListeners();
  }

  void addPlace(Trip trip, String name, {String area = ''}) {
    trip.places.add(Place(name: name, area: area));
    notifyListeners();
  }

  void addFood(Trip trip, String text) {
    trip.food.add(FoodItem(text: text));
    notifyListeners();
  }

  void toggleFood(Trip trip, FoodItem item) {
    item.done = !item.done;
    notifyListeners();
  }

  /// The next day of the trip without an entry, for "+ Write about a day".
  DiaryEntry startEntry(Trip trip) {
    final taken = trip.diary.map((e) => e.day).toSet();
    var day = 1;
    final last = trip.dayCount == 0 ? 1000 : trip.dayCount;
    while (taken.contains(day) && day < last) {
      day++;
    }
    final entry = DiaryEntry(day: day);
    trip.diary
      ..add(entry)
      ..sort((a, b) => a.day.compareTo(b.day));
    notifyListeners();
    return entry;
  }

  /// Autosave on debounce — no Save button anywhere. A write shows "Saving…";
  /// only a write pending unusually long (~30s) escalates the label.
  void updateDiaryText(Trip trip, DiaryEntry entry, String text) {
    entry.text = text;
    entry.updatedAt = DateTime.now();
    sync = SyncState.saving;
    notifyListeners();

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 900), () {
      sync = SyncState.synced;
      _stallTimer?.cancel();
      notifyListeners();
    });
    _stallTimer ??= Timer(const Duration(seconds: 30), () {
      if (sync == SyncState.saving) {
        sync = SyncState.pending;
        notifyListeners();
      }
      _stallTimer = null;
    });
  }

  void addPhotos(Trip trip, List<XFile> files) {
    trip.photos.addAll(files.map(TripPhoto.picked));
    notifyListeners();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _stallTimer?.cancel();
    super.dispose();
  }
}

/// Sample data from the handoff spec.
List<Trip> sampleTrips() {
  final kyoto = Trip(
    name: 'Kyoto',
    destination: 'Kyoto, Japan',
    coverSeed: 0, // umber
    start: DateTime(2026, 4, 6),
    end: DateTime(2026, 4, 11),
    itinerary: [
      ItineraryItem(day: 1, time: '14:10', text: 'Arrive KIX'),
      ItineraryItem(day: 1, time: '15:30', text: 'Haruka express to Kyoto Station'),
      ItineraryItem(day: 1, time: '17:00', text: 'Check in — machiya in Gion'),
      ItineraryItem(day: 2, time: '06:30', text: 'Fushimi Inari at dawn'),
      ItineraryItem(day: 2, time: '12:00', text: 'Nishiki Market lunch'),
      ItineraryItem(day: 2, time: '16:30', text: 'Kiyomizu-dera at dusk'),
      ItineraryItem(day: 3, time: '09:00', text: 'Arashiyama bamboo grove'),
    ],
    places: [
      Place(name: 'Kinkaku-ji', area: 'north Kyoto'),
      Place(name: "Philosopher's Path", area: 'Higashiyama'),
      Place(name: 'Tenryū-ji garden', area: 'Arashiyama'),
      Place(name: 'Ippodo Tea', area: 'Teramachi'),
      Place(name: 'Kōdai-ji night illumination', area: 'Gion'),
    ],
    food: [
      FoodItem(text: 'Matcha parfait — Saryo Tsujiri', done: true),
      FoodItem(text: 'Tsukemen — Gion Duck Noodles'),
      FoodItem(text: 'Kaiseki dinner — booked Day 4'),
      FoodItem(text: "7-Eleven egg sando — Hana's pick"),
    ],
    diary: [
      DiaryEntry(
        day: 1,
        title: 'Arrival in the rain',
        text: 'We landed in rain, the good kind — soft and even, like the city '
            'was being developed in a darkroom. The Haruka smelled of wet wool. '
            'Hana slept on my shoulder from Ōsaka onward and missed every rice field.',
        photoCount: 2,
        photoLabel: 'photo — haruka train window, rain',
      ),
      DiaryEntry(
        day: 2,
        title: 'Fushimi Inari',
        text: 'The vermillion gates went on longer than any photograph had '
            'promised. We started before six and had whole stretches to ourselves '
            '— just cedar, fox statues, and our own footsteps.',
        photoCount: 3,
        photoLabel: 'photo — fushimi inari, first light',
      ),
      DiaryEntry(
        day: 4,
        title: 'Kaiseki',
        text: 'Kaiseki at the counter. Nine courses, each one an argument for '
            'paying attention. The chef told us the yuba was made that morning; '
            'I believed him completely. We walked home along the canal without '
            'talking much, which is its own kind of conversation.',
      ),
    ],
    photos: [
      for (final label in [
        'torii gates', 'bamboo grove', 'tea house', 'market', 'egg sando',
        'river walk', 'moss garden', 'train window', 'lanterns',
        'night streets', 'kaiseki', 'canal, dusk',
      ])
        TripPhoto.placeholder(label),
      for (var i = 0; i < 20; i++) TripPhoto.placeholder(null),
    ],
  );

  final seoul = Trip(
    name: 'Seoul',
    destination: 'Seoul, Korea',
    coverSeed: 1, // moss
    start: DateTime(2026, 11, 12),
    end: DateTime(2026, 11, 18),
    itinerary: [
      ItineraryItem(day: 1, time: '11:05', text: 'Arrive ICN'),
      ItineraryItem(day: 1, time: '13:00', text: 'AREX to Seoul Station'),
      ItineraryItem(day: 2, time: '10:00', text: 'Gyeongbokgung Palace'),
      ItineraryItem(day: 3, text: 'Bukchon Hanok Village walk'),
    ],
    places: [
      Place(name: 'Gwangjang Market', area: 'Jongno'),
      Place(name: 'Seoul Forest', area: 'Seongdong'),
      Place(name: 'Leeum Museum', area: 'Hannam'),
    ],
    food: [
      FoodItem(text: 'Tteokbokki — Sindang-dong'),
      FoodItem(text: 'Naengmyeon — Euljiro'),
    ],
  );

  final lisbon = Trip(
    name: 'Lisbon',
    destination: 'Lisbon, Portugal',
    coverSeed: 2, // slate
    start: DateTime(2025, 10, 3),
    end: DateTime(2025, 10, 9),
  );

  final hanoi = Trip(
    name: 'Hanoi',
    destination: 'Hanoi, Vietnam',
    coverSeed: 3, // clay
    start: DateTime(2025, 3, 2),
    end: DateTime(2025, 3, 8),
  );

  return [kyoto, seoul, lisbon, hanoi];
}

/// Inherited access to the single [AppState].
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
