import 'package:adhan_dart/adhan_dart.dart';
import 'package:geolocator/geolocator.dart';

import 'storage_service.dart';

class FajrTimeException implements Exception {
  const FajrTimeException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FajrTimeService {
  FajrTimeService._();

  /// Requests the current location once and saves it locally.
  ///
  /// The app does not continuously track the user.
  static Future<Position> refreshAndSaveLocation() async {
    final bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw const FajrTimeException(
        'Location is turned off. Please enable GPS and try again.',
      );
    }

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission =
      await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const FajrTimeException(
        'Location permission was denied.',
      );
    }

    if (permission ==
        LocationPermission.deniedForever) {
      throw const FajrTimeException(
        'Location permission is permanently denied. Open app settings and allow location.',
      );
    }

    final Position position =
    await Geolocator.getCurrentPosition();

    await StorageService.saveLocation(
      latitude: position.latitude,
      longitude: position.longitude,
    );

    return position;
  }

  /// Returns today's calculated Fajr time.
  static Future<DateTime> getTodayFajr() async {
    final _SavedCoordinates coordinates =
    await _getSavedCoordinates();

    final int adjustment =
    await StorageService.getFajrAdjustment();

    return calculateFajrForDate(
      date: DateTime.now(),
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
      adjustmentMinutes: adjustment,
    );
  }

  /// Finds the next Fajr alarm on one of the selected weekdays.
  static Future<DateTime>
  getNextSelectedFajr() async {
    final _SavedCoordinates coordinates =
    await _getSavedCoordinates();

    final Set<int> selectedWeekdays =
    await StorageService.getSelectedWeekdays();

    if (selectedWeekdays.isEmpty) {
      throw const FajrTimeException(
        'Select at least one alarm day.',
      );
    }

    final int adjustment =
    await StorageService.getFajrAdjustment();

    final DateTime now = DateTime.now();

    // Search the next two weeks to safely find an enabled day.
    for (int dayOffset = 0;
    dayOffset < 14;
    dayOffset++) {
      final DateTime date = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(
        Duration(days: dayOffset),
      );

      if (!selectedWeekdays.contains(date.weekday)) {
        continue;
      }

      final DateTime fajrTime =
      calculateFajrForDate(
        date: date,
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        adjustmentMinutes: adjustment,
      );

      if (fajrTime.isAfter(now)) {
        return fajrTime;
      }
    }

    throw const FajrTimeException(
      'The next Fajr time could not be calculated.',
    );
  }

  /// Calculates Fajr for a specific local calendar date.
  static DateTime calculateFajrForDate({
    required DateTime date,
    required double latitude,
    required double longitude,
    int adjustmentMinutes = 0,
  }) {
    final Coordinates coordinates =
    Coordinates(
      latitude,
      longitude,
    );

    final CalculationParameters parameters =
    CalculationMethodParameters.karachi()
      ..madhab = Madhab.hanafi;

    final PrayerTimes prayerTimes =
    PrayerTimes(
      coordinates: coordinates,
      date: DateTime(
        date.year,
        date.month,
        date.day,
      ),
      calculationParameters: parameters,
      precision: false,
    );

    /*
     * adhan_dart returns the calculated value before the
     * device's local UTC offset is applied.
     *
     * We add the offset, then rebuild it as a local
     * DateTime so Android schedules the correct clock time.
     */
    final DateTime adjusted =
    prayerTimes.fajr
        .add(date.timeZoneOffset)
        .add(
      Duration(
        minutes: adjustmentMinutes,
      ),
    );

    return DateTime(
      adjusted.year,
      adjusted.month,
      adjusted.day,
      adjusted.hour,
      adjusted.minute,
      adjusted.second,
    );
  }

  static Future<_SavedCoordinates>
  _getSavedCoordinates() async {
    double? latitude =
    await StorageService.getLatitude();

    double? longitude =
    await StorageService.getLongitude();

    if (latitude == null || longitude == null) {
      final Position position =
      await refreshAndSaveLocation();

      latitude = position.latitude;
      longitude = position.longitude;
    }

    return _SavedCoordinates(
      latitude: latitude,
      longitude: longitude,
    );
  }

  static Future<bool>
  isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  static Future<LocationPermission>
  getLocationPermission() {
    return Geolocator.checkPermission();
  }

  static Future<bool>
  openLocationSettings() {
    return Geolocator.openLocationSettings();
  }

  static Future<bool>
  openApplicationSettings() {
    return Geolocator.openAppSettings();
  }
}

class _SavedCoordinates {
  const _SavedCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}