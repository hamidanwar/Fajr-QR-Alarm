import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/alarm_history_entry.dart';

class StorageService {
  StorageService._();

  static final SharedPreferencesAsync _preferences =
  SharedPreferencesAsync();

  static const FlutterSecureStorage _secureStorage =
  FlutterSecureStorage();

  // Existing alarm keys
  static const String _alarmHourKey = 'alarm_hour';
  static const String _alarmMinuteKey = 'alarm_minute';
  static const String _alarmEnabledKey = 'alarm_enabled';
  static const String _registeredQrKey = 'registered_qr';

  // New settings keys
  static const String _automaticFajrKey =
      'automatic_fajr';

  static const String _fajrAdjustmentKey =
      'fajr_adjustment';

  static const String _selectedWeekdaysKey =
      'selected_weekdays';

  static const String _backupMinutesKey =
      'backup_minutes';

  static const String _difficultyKey =
      'difficulty';

  static const String _strictStepTargetKey =
      'strict_step_target';

  static const String _lastLatitudeKey =
      'last_latitude';

  static const String _lastLongitudeKey =
      'last_longitude';

  static const String _nextAlarmTimeKey =
      'next_alarm_time';

  static const String _pendingAlarmTimeKey =
      'pending_alarm_time';

  static const String _pendingBackupKey =
      'pending_backup_alarm';

  static const String _historyKey =
      'alarm_history';

  static const String _awakeConfirmationKey =
      'awake_confirmation_pending';

  static const String _pinKey =
      'settings_pin';

  // --------------------------------------------------
  // Basic alarm settings
  // --------------------------------------------------

  static Future<void> saveAlarmTime({
    required int hour,
    required int minute,
  }) async {
    await _preferences.setInt(
      _alarmHourKey,
      hour,
    );

    await _preferences.setInt(
      _alarmMinuteKey,
      minute,
    );
  }

  static Future<int> getAlarmHour() async {
    return await _preferences.getInt(
      _alarmHourKey,
    ) ??
        5;
  }

  static Future<int> getAlarmMinute() async {
    return await _preferences.getInt(
      _alarmMinuteKey,
    ) ??
        0;
  }

  static Future<void> setAlarmEnabled(
      bool enabled,
      ) async {
    await _preferences.setBool(
      _alarmEnabledKey,
      enabled,
    );
  }

  static Future<bool> isAlarmEnabled() async {
    return await _preferences.getBool(
      _alarmEnabledKey,
    ) ??
        false;
  }

  // --------------------------------------------------
  // QR code
  // --------------------------------------------------

  static Future<void> saveQrCode(
      String qrCode,
      ) async {
    await _preferences.setString(
      _registeredQrKey,
      qrCode,
    );
  }

  static Future<String?> getQrCode() async {
    return _preferences.getString(
      _registeredQrKey,
    );
  }

  static Future<bool> hasQrCode() async {
    final String? code = await getQrCode();

    return code != null && code.isNotEmpty;
  }

  static Future<void> removeQrCode() async {
    await _preferences.remove(
      _registeredQrKey,
    );
  }

  // --------------------------------------------------
  // Automatic Fajr settings
  // --------------------------------------------------

  static Future<void> setAutomaticFajr(
      bool enabled,
      ) async {
    await _preferences.setBool(
      _automaticFajrKey,
      enabled,
    );
  }

  static Future<bool> isAutomaticFajrEnabled() async {
    return await _preferences.getBool(
      _automaticFajrKey,
    ) ??
        false;
  }

  static Future<void> setFajrAdjustment(
      int minutes,
      ) async {
    await _preferences.setInt(
      _fajrAdjustmentKey,
      minutes,
    );
  }

  static Future<int> getFajrAdjustment() async {
    return await _preferences.getInt(
      _fajrAdjustmentKey,
    ) ??
        0;
  }

  // --------------------------------------------------
  // Selected weekdays
  // Monday = 1 and Sunday = 7
  // --------------------------------------------------

  static Future<void> saveSelectedWeekdays(
      Set<int> weekdays,
      ) async {
    final List<int> sortedDays =
    weekdays.toList()..sort();

    final List<String> values = sortedDays
        .map((int day) => day.toString())
        .toList();

    await _preferences.setStringList(
      _selectedWeekdaysKey,
      values,
    );
  }

  static Future<Set<int>>
  getSelectedWeekdays() async {
    final List<String>? stored =
    await _preferences.getStringList(
      _selectedWeekdaysKey,
    );

    if (stored == null || stored.isEmpty) {
      return <int>{
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
        DateTime.sunday,
      };
    }

    return stored
        .map(int.tryParse)
        .whereType<int>()
        .where(
          (int day) => day >= 1 && day <= 7,
    )
        .toSet();
  }

  // --------------------------------------------------
  // Backup alarm
  // 0 means disabled
  // --------------------------------------------------

  static Future<void> setBackupMinutes(
      int minutes,
      ) async {
    await _preferences.setInt(
      _backupMinutesKey,
      minutes,
    );
  }

  static Future<int> getBackupMinutes() async {
    return await _preferences.getInt(
      _backupMinutesKey,
    ) ??
        0;
  }

  // --------------------------------------------------
  // Difficulty mode
  // easy, normal, strict
  // --------------------------------------------------

  static Future<void> setDifficulty(
      String difficulty,
      ) async {
    const Set<String> validValues = <String>{
      'easy',
      'normal',
      'strict',
    };

    final String safeValue =
    validValues.contains(difficulty)
        ? difficulty
        : 'easy';

    await _preferences.setString(
      _difficultyKey,
      safeValue,
    );
  }

  static Future<String> getDifficulty() async {
    return await _preferences.getString(
      _difficultyKey,
    ) ??
        'easy';
  }

  static Future<void> setStrictStepTarget(
      int steps,
      ) async {
    final int safeSteps =
    steps.clamp(10, 200);

    await _preferences.setInt(
      _strictStepTargetKey,
      safeSteps,
    );
  }

  static Future<int> getStrictStepTarget() async {
    return await _preferences.getInt(
      _strictStepTargetKey,
    ) ??
        30;
  }

  // --------------------------------------------------
  // Saved location
  // --------------------------------------------------

  static Future<void> saveLocation({
    required double latitude,
    required double longitude,
  }) async {
    await _preferences.setDouble(
      _lastLatitudeKey,
      latitude,
    );

    await _preferences.setDouble(
      _lastLongitudeKey,
      longitude,
    );
  }

  static Future<double?> getLatitude() async {
    return _preferences.getDouble(
      _lastLatitudeKey,
    );
  }

  static Future<double?> getLongitude() async {
    return _preferences.getDouble(
      _lastLongitudeKey,
    );
  }

  static Future<bool> hasSavedLocation() async {
    final double? latitude =
    await getLatitude();

    final double? longitude =
    await getLongitude();

    return latitude != null &&
        longitude != null;
  }

  // --------------------------------------------------
  // Scheduled and pending alarm information
  // --------------------------------------------------

  static Future<void> saveNextAlarmTime(
      DateTime dateTime,
      ) async {
    await _preferences.setString(
      _nextAlarmTimeKey,
      dateTime.toIso8601String(),
    );
  }

  static Future<DateTime?>
  getNextAlarmTime() async {
    final String? value =
    await _preferences.getString(
      _nextAlarmTimeKey,
    );

    if (value == null) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  static Future<void> clearNextAlarmTime() async {
    await _preferences.remove(
      _nextAlarmTimeKey,
    );
  }

  static Future<void> savePendingAlarm({
    required DateTime scheduledAt,
    required bool isBackup,
  }) async {
    await _preferences.setString(
      _pendingAlarmTimeKey,
      scheduledAt.toIso8601String(),
    );

    await _preferences.setBool(
      _pendingBackupKey,
      isBackup,
    );
  }

  static Future<DateTime?>
  getPendingAlarmTime() async {
    final String? value =
    await _preferences.getString(
      _pendingAlarmTimeKey,
    );

    if (value == null) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  static Future<bool>
  isPendingAlarmBackup() async {
    return await _preferences.getBool(
      _pendingBackupKey,
    ) ??
        false;
  }

  static Future<void> clearPendingAlarm() async {
    await _preferences.remove(
      _pendingAlarmTimeKey,
    );

    await _preferences.remove(
      _pendingBackupKey,
    );
  }

  // --------------------------------------------------
  // Awake confirmation
  // --------------------------------------------------

  static Future<void>
  setAwakeConfirmationPending(
      bool pending,
      ) async {
    await _preferences.setBool(
      _awakeConfirmationKey,
      pending,
    );
  }

  static Future<bool>
  isAwakeConfirmationPending() async {
    return await _preferences.getBool(
      _awakeConfirmationKey,
    ) ??
        false;
  }

  // --------------------------------------------------
  // PIN protection
  // --------------------------------------------------

  static Future<void> savePin(
      String pin,
      ) async {
    await _secureStorage.write(
      key: _pinKey,
      value: pin,
    );
  }

  static Future<bool> hasPin() async {
    final String? pin =
    await _secureStorage.read(
      key: _pinKey,
    );

    return pin != null && pin.isNotEmpty;
  }

  static Future<bool> verifyPin(
      String enteredPin,
      ) async {
    final String? storedPin =
    await _secureStorage.read(
      key: _pinKey,
    );

    return storedPin != null &&
        storedPin == enteredPin;
  }

  static Future<void> removePin() async {
    await _secureStorage.delete(
      key: _pinKey,
    );
  }

  // --------------------------------------------------
  // Alarm history
  // --------------------------------------------------

  static Future<List<AlarmHistoryEntry>>
  getHistory() async {
    final String? stored =
    await _preferences.getString(
      _historyKey,
    );

    if (stored == null || stored.isEmpty) {
      return <AlarmHistoryEntry>[];
    }

    try {
      final dynamic decoded =
      jsonDecode(stored);

      if (decoded is! List<dynamic>) {
        return <AlarmHistoryEntry>[];
      }

      final List<AlarmHistoryEntry> history =
      decoded.map(
            (dynamic item) {
          return AlarmHistoryEntry.fromJson(
            Map<String, dynamic>.from(
              item as Map<dynamic, dynamic>,
            ),
          );
        },
      ).toList();

      history.sort(
            (
            AlarmHistoryEntry first,
            AlarmHistoryEntry second,
            ) {
          return second.scheduledAt.compareTo(
            first.scheduledAt,
          );
        },
      );

      return history;
    } catch (_) {
      return <AlarmHistoryEntry>[];
    }
  }

  static Future<void> saveHistory(
      List<AlarmHistoryEntry> history,
      ) async {
    final String encoded = jsonEncode(
      history
          .map(
            (AlarmHistoryEntry entry) =>
            entry.toJson(),
      )
          .toList(),
    );

    await _preferences.setString(
      _historyKey,
      encoded,
    );
  }

  static Future<void> addHistoryEntry(
      AlarmHistoryEntry entry,
      ) async {
    final List<AlarmHistoryEntry> history =
    await getHistory();

    history.removeWhere(
          (AlarmHistoryEntry existing) =>
      existing.id == entry.id,
    );

    history.add(entry);

    history.sort(
          (
          AlarmHistoryEntry first,
          AlarmHistoryEntry second,
          ) {
        return second.scheduledAt.compareTo(
          first.scheduledAt,
        );
      },
    );

    await saveHistory(history);
  }

  static Future<void> clearHistory() async {
    await _preferences.remove(
      _historyKey,
    );
  }

  // --------------------------------------------------
  // Progress calculations
  // --------------------------------------------------

  static Future<int> getCurrentStreak() async {
    final List<AlarmHistoryEntry> history =
    await getHistory();

    final Set<String> successfulDays = history
        .where(
          (AlarmHistoryEntry entry) =>
      entry.success,
    )
        .map(
          (AlarmHistoryEntry entry) =>
          _dateKey(entry.scheduledAt),
    )
        .toSet();

    DateTime cursor = DateTime.now();

    if (!successfulDays.contains(
      _dateKey(cursor),
    )) {
      cursor = cursor.subtract(
        const Duration(days: 1),
      );
    }

    int streak = 0;

    while (successfulDays.contains(
      _dateKey(cursor),
    )) {
      streak++;

      cursor = cursor.subtract(
        const Duration(days: 1),
      );
    }

    return streak;
  }

  static Future<double>
  getSuccessPercentage() async {
    final List<AlarmHistoryEntry> history =
    await getHistory();

    if (history.isEmpty) {
      return 0;
    }

    final int successful = history
        .where(
          (AlarmHistoryEntry entry) =>
      entry.success,
    )
        .length;

    return successful / history.length * 100;
  }

  static Future<double>
  getAverageWakeDelayMinutes() async {
    final List<AlarmHistoryEntry> successful =
    (await getHistory())
        .where(
          (AlarmHistoryEntry entry) =>
      entry.success,
    )
        .toList();

    if (successful.isEmpty) {
      return 0;
    }

    final int totalDelay = successful.fold<int>(
      0,
          (
          int total,
          AlarmHistoryEntry entry,
          ) {
        return total + entry.wakeDelayMinutes;
      },
    );

    return totalDelay / successful.length;
  }

  static String _dateKey(
      DateTime dateTime,
      ) {
    final String month =
    dateTime.month.toString().padLeft(2, '0');

    final String day =
    dateTime.day.toString().padLeft(2, '0');

    return '${dateTime.year}-$month-$day';
  }
}