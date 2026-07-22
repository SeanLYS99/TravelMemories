import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';

/// Three-state sync label (Firestore offline-queue language).
/// Synced shows nothing — silence is success.
enum SyncState { synced, saving, pending }

class AppState extends ChangeNotifier {
  AppState();

  /// In-memory only — trips live for the session and clear when the app is
  /// closed. No sample/seed data: the shelf starts empty.
  final List<Trip> trips = [];

  bool signedIn = false;
  bool onboarded = false;

  /// Signed-in account, per spec copy.
  final String accountEmail = 'mika@example.com';
  String get monogram => accountEmail.substring(0, 1).toUpperCase();

  SyncState sync = SyncState.synced;

  /// Bumped on every trip write — the book's pagination memo key.
  int revision = 0;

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

  /// Every trip write goes through here: bumps [revision], flips the sync
  /// label to "Saving…" (debounced back to silence), and notifies. Only a
  /// write pending unusually long (~30s) escalates the label.
  void _markSaving() {
    revision++;
    sync = SyncState.saving;
    notifyListeners();

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 900), () {
      sync = SyncState.synced;
      _stallTimer?.cancel();
      _stallTimer = null;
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

  /// "+ New trip" opens a blank book — the draft exists at once and fills in
  /// as the user types on the cloth. The system picks the cover color: next
  /// unused seed keeps every trip's cloth distinct.
  Trip createDraftTrip() {
    final seed = trips.isEmpty
        ? 0
        : trips.map((t) => t.coverSeed).reduce((a, b) => a > b ? a : b) + 1;
    final trip = Trip(name: '', destination: '', coverSeed: seed);
    trips.insert(0, trip);
    notifyListeners();
    return trip;
  }

  /// A book left with nothing on it silently vanishes from the shelf —
  /// no error states, matching the no-forms philosophy.
  void discardTripIfEmpty(Trip trip) {
    final empty = trip.name.trim().isEmpty &&
        trip.destination.trim().isEmpty &&
        trip.start == null &&
        trip.end == null &&
        trip.itinerary.isEmpty &&
        trip.places.isEmpty &&
        trip.food.isEmpty &&
        trip.diary.every((e) => e.text.trim().isEmpty) &&
        trip.photos.isEmpty;
    if (empty && trips.remove(trip)) notifyListeners();
  }

  void renameTrip(Trip trip, String name) {
    trip.name = name;
    _markSaving();
  }

  void setTripDestination(Trip trip, String destination) {
    trip.destination = destination;
    _markSaving();
  }

  void setTripDates(Trip trip, DateTime? start, DateTime? end) {
    trip.start = start;
    trip.end = end;
    _markSaving();
  }

  void deleteTrip(Trip trip) {
    trips.remove(trip);
    notifyListeners();
  }

  void addItineraryItem(Trip trip, int day, String text, {String? time}) {
    final order = trip.itineraryOfDay(day).length;
    trip.itinerary.add(ItineraryItem(day: day, time: time, text: text, order: order));
    _markSaving();
  }

  void updateItineraryItem(ItineraryItem item, {required String text, String? time}) {
    item.text = text;
    item.time = time;
    _markSaving();
  }

  void removeItineraryItem(Trip trip, ItineraryItem item) {
    trip.itinerary.remove(item);
    _markSaving();
  }

  /// Move [item] to [newIndex] within its day, renumbering the day's orders.
  void reorderItineraryItem(Trip trip, ItineraryItem item, int newIndex) {
    final day = trip.itineraryOfDay(item.day);
    day.remove(item);
    day.insert(newIndex.clamp(0, day.length), item);
    for (var i = 0; i < day.length; i++) {
      day[i].order = i;
    }
    _markSaving();
  }

  void addPlace(Trip trip, String name, {String area = ''}) {
    trip.places.add(Place(name: name, area: area));
    _markSaving();
  }

  void updatePlace(Place place, {required String name, String area = ''}) {
    place.name = name;
    place.area = area;
    _markSaving();
  }

  void removePlace(Trip trip, Place place) {
    trip.places.remove(place);
    _markSaving();
  }

  void addFood(Trip trip, String text) {
    trip.food.add(FoodItem(text: text));
    _markSaving();
  }

  void updateFood(FoodItem item, String text) {
    item.text = text;
    _markSaving();
  }

  void removeFood(Trip trip, FoodItem item) {
    trip.food.remove(item);
    _markSaving();
  }

  void toggleFood(Trip trip, FoodItem item) {
    item.done = !item.done;
    _markSaving();
  }

  /// The diary entry for a day, created lazily on first use so untouched
  /// days add no model rows.
  DiaryEntry diaryFor(Trip trip, int day) {
    final existing = trip.diaryOfDay(day);
    if (existing != null) return existing;
    final entry = DiaryEntry(day: day);
    trip.diary
      ..add(entry)
      ..sort((a, b) => a.day.compareTo(b.day));
    return entry;
  }

  /// Autosave on debounce — no Save button anywhere.
  void updateDiaryText(Trip trip, DiaryEntry entry, String text) {
    entry.text = text;
    entry.updatedAt = DateTime.now();
    _markSaving();
  }

  void addPhotos(Trip trip, List<XFile> files, {int day = 1}) {
    final added = [for (final f in files) TripPhoto.picked(f, day: day)];
    trip.photos.addAll(added);
    _markSaving();
    for (final photo in added) {
      _readAspect(photo);
    }
  }

  /// Decode just the image header for width/height — the book picks each
  /// photo's cell from its aspect ratio.
  Future<void> _readAspect(TripPhoto photo) async {
    try {
      final bytes = await photo.file!.readAsBytes();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      photo.aspect = descriptor.width / descriptor.height;
      descriptor.dispose();
      buffer.dispose();
      notifyListeners();
    } catch (_) {
      // Unknown aspect → the photo renders as a single cell.
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _stallTimer?.cancel();
    super.dispose();
  }
}

/// Inherited access to the single [AppState].
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
