import 'package:alarm/alarm.dart';

import '../models/alarm_history_entry.dart';
import 'fajr_time_service.dart';
import 'storage_service.dart';

enum QrChallengeResult {
  completed,
  confirmationScheduled,
  strictChallengeRequired,
}

class AlarmService {
  AlarmService._();

  static const int dailyAlarmId = 1001;
  static const int testAlarmId = 1002;
  static const int backupAlarmId = 1003;
  static const int awakeConfirmationAlarmId = 1004;

  static AlarmSettings _createAlarmSettings({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
  }) {
    return AlarmSettings(
      id: id,
      dateTime: dateTime,
      assetAudioPath: null,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: false,
      androidFullScreenIntent: true,
      androidStopAlarmOnTermination: false,
      volumeSettings: VolumeSettings.fade(
        volume: 1.0,
        fadeDuration: const Duration(seconds: 3),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: null,
      ),
    );
  }

  // --------------------------------------------------
  // Manual alarm
  // --------------------------------------------------

  static Future<DateTime> scheduleDailyAlarm({
    required int hour,
    required int minute,
    bool forceTomorrow = false,
  }) async {
    await StorageService.saveAlarmTime(
      hour: hour,
      minute: minute,
    );

    await StorageService.setAutomaticFajr(false);
    await StorageService.setAlarmEnabled(true);

    final DateTime nextAlarm =
    await _calculateNextManualAlarm(
      hour: hour,
      minute: minute,
      forceTomorrow: forceTomorrow,
    );

    return _schedulePrimaryAndBackup(nextAlarm);
  }

  static Future<DateTime> _calculateNextManualAlarm({
    required int hour,
    required int minute,
    bool forceTomorrow = false,
  }) async {
    final DateTime now = DateTime.now();

    final Set<int> selectedWeekdays =
    await StorageService.getSelectedWeekdays();

    if (selectedWeekdays.isEmpty) {
      throw StateError(
        'Select at least one alarm day.',
      );
    }

    final int startingOffset =
    forceTomorrow ? 1 : 0;

    for (int dayOffset = startingOffset;
    dayOffset < 14;
    dayOffset++) {
      final DateTime candidateDate = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(
        Duration(days: dayOffset),
      );

      if (!selectedWeekdays.contains(
        candidateDate.weekday,
      )) {
        continue;
      }

      final DateTime candidate = DateTime(
        candidateDate.year,
        candidateDate.month,
        candidateDate.day,
        hour,
        minute,
      );

      if (candidate.isAfter(now)) {
        return candidate;
      }
    }

    throw StateError(
      'The next alarm could not be calculated.',
    );
  }

  // --------------------------------------------------
  // Automatic Fajr alarm
  // --------------------------------------------------

  static Future<DateTime>
  scheduleAutomaticFajrAlarm() async {
    await StorageService.setAutomaticFajr(true);
    await StorageService.setAlarmEnabled(true);

    final DateTime fajrTime =
    await FajrTimeService.getNextSelectedFajr();

    return _schedulePrimaryAndBackup(fajrTime);
  }

  // --------------------------------------------------
  // Schedule from saved configuration
  // --------------------------------------------------

  static Future<DateTime>
  scheduleNextConfiguredAlarm({
    bool forceTomorrow = false,
  }) async {
    final bool automatic =
    await StorageService
        .isAutomaticFajrEnabled();

    if (automatic) {
      final DateTime fajrTime =
      await FajrTimeService
          .getNextSelectedFajr();

      return _schedulePrimaryAndBackup(
        fajrTime,
      );
    }

    final int hour =
    await StorageService.getAlarmHour();

    final int minute =
    await StorageService.getAlarmMinute();

    final DateTime manualTime =
    await _calculateNextManualAlarm(
      hour: hour,
      minute: minute,
      forceTomorrow: forceTomorrow,
    );

    return _schedulePrimaryAndBackup(
      manualTime,
    );
  }

  // --------------------------------------------------
  // Primary and backup
  // --------------------------------------------------

  static Future<DateTime>
  _schedulePrimaryAndBackup(
      DateTime primaryDateTime,
      ) async {
    await Alarm.stop(dailyAlarmId);
    await Alarm.stop(backupAlarmId);

    final AlarmSettings primarySettings =
    _createAlarmSettings(
      id: dailyAlarmId,
      dateTime: primaryDateTime,
      title: 'Time for Fajr Prayer',
      body:
      'Scan your registered QR code to stop the alarm.',
    );

    final bool primaryScheduled =
    await Alarm.set(
      alarmSettings: primarySettings,
    );

    if (!primaryScheduled) {
      throw StateError(
        'The primary alarm could not be scheduled.',
      );
    }

    final int backupMinutes =
    await StorageService.getBackupMinutes();

    if (backupMinutes > 0) {
      final DateTime backupDateTime =
      primaryDateTime.add(
        Duration(minutes: backupMinutes),
      );

      final AlarmSettings backupSettings =
      _createAlarmSettings(
        id: backupAlarmId,
        dateTime: backupDateTime,
        title: 'Backup Fajr Alarm',
        body:
        'Wake up for Fajr and scan your QR code.',
      );

      await Alarm.set(
        alarmSettings: backupSettings,
      );
    }

    await StorageService.saveNextAlarmTime(
      primaryDateTime,
    );

    await StorageService.setAlarmEnabled(true);

    return primaryDateTime;
  }

  // --------------------------------------------------
  // Test alarm
  // --------------------------------------------------

  static Future<DateTime> scheduleTestAlarm({
    int seconds = 10,
  }) async {
    await Alarm.stop(testAlarmId);

    final DateTime testDateTime =
    DateTime.now().add(
      Duration(seconds: seconds),
    );

    final AlarmSettings testSettings =
    _createAlarmSettings(
      id: testAlarmId,
      dateTime: testDateTime,
      title: 'Fajr QR Alarm Test',
      body:
      'Scan your registered QR code to stop the test.',
    );

    final bool scheduled =
    await Alarm.set(
      alarmSettings: testSettings,
    );

    if (!scheduled) {
      throw StateError(
        'The test alarm could not be scheduled.',
      );
    }

    return testDateTime;
  }

  // --------------------------------------------------
  // Alarm starts ringing
  // --------------------------------------------------

  static Future<void> registerRingingAlarm(
      AlarmSettings alarmSettings,
      ) async {
    if (alarmSettings.id == testAlarmId ||
        alarmSettings.id ==
            awakeConfirmationAlarmId) {
      return;
    }

    await StorageService.savePendingAlarm(
      scheduledAt: alarmSettings.dateTime,
      isBackup:
      alarmSettings.id == backupAlarmId,
    );
  }

  // --------------------------------------------------
  // Correct QR scanned
  // --------------------------------------------------

  static Future<QrChallengeResult>
  handleCorrectQr(
      AlarmSettings alarmSettings,
      ) async {
    await Alarm.stop(alarmSettings.id);

    // A test alarm stops immediately and does not
    // affect progress or schedule another alarm.
    if (alarmSettings.id == testAlarmId) {
      return QrChallengeResult.completed;
    }

    await Alarm.stop(dailyAlarmId);
    await Alarm.stop(backupAlarmId);

    final String difficulty =
    await StorageService.getDifficulty();

    if (difficulty == 'strict') {
      await StorageService
          .setAwakeConfirmationPending(false);

      return QrChallengeResult
          .strictChallengeRequired;
    }

    if (difficulty == 'normal') {
      await scheduleAwakeConfirmation();

      return QrChallengeResult
          .confirmationScheduled;
    }

    await _completeWakeUp(
      sourceAlarmId: alarmSettings.id,
      fallbackScheduledAt:
      alarmSettings.dateTime,
    );

    return QrChallengeResult.completed;
  }

  // --------------------------------------------------
  // Awake confirmation
  // --------------------------------------------------

  static Future<DateTime>
  scheduleAwakeConfirmation({
    int seconds = 120,
  }) async {
    await Alarm.stop(
      awakeConfirmationAlarmId,
    );

    final DateTime confirmationTime =
    DateTime.now().add(
      Duration(seconds: seconds),
    );

    final AlarmSettings settings =
    _createAlarmSettings(
      id: awakeConfirmationAlarmId,
      dateTime: confirmationTime,
      title: 'Are You Still Awake?',
      body:
      'Tap “I am awake” to complete your Fajr challenge.',
    );

    final bool scheduled =
    await Alarm.set(
      alarmSettings: settings,
    );

    if (!scheduled) {
      throw StateError(
        'The awake confirmation could not be scheduled.',
      );
    }

    await StorageService
        .setAwakeConfirmationPending(true);

    return confirmationTime;
  }

  static Future<DateTime>
  completeStrictChallenge() {
    return scheduleAwakeConfirmation();
  }

  static Future<void> confirmAwake() async {
    await Alarm.stop(
      awakeConfirmationAlarmId,
    );

    await _completeWakeUp(
      sourceAlarmId:
      awakeConfirmationAlarmId,
      fallbackScheduledAt: DateTime.now(),
    );
  }

  // --------------------------------------------------
  // Record successful wake-up
  // --------------------------------------------------

  static Future<void> _completeWakeUp({
    required int sourceAlarmId,
    required DateTime fallbackScheduledAt,
  }) async {
    final DateTime completedAt =
    DateTime.now();

    final DateTime scheduledAt =
        await StorageService
            .getPendingAlarmTime() ??
            fallbackScheduledAt;

    final bool pendingWasBackup =
    await StorageService
        .isPendingAlarmBackup();

    final int calculatedDelay =
        completedAt
            .difference(scheduledAt)
            .inMinutes;

    final int wakeDelayMinutes =
    calculatedDelay < 0
        ? 0
        : calculatedDelay;

    final String difficulty =
    await StorageService.getDifficulty();

    final AlarmHistoryEntry entry =
    AlarmHistoryEntry(
      id:
      '${scheduledAt.millisecondsSinceEpoch}_$sourceAlarmId',
      scheduledAt: scheduledAt,
      completedAt: completedAt,
      success: true,
      difficulty: difficulty,
      wakeDelayMinutes: wakeDelayMinutes,
      usedBackupAlarm:
      pendingWasBackup ||
          sourceAlarmId == backupAlarmId,
    );

    await StorageService.addHistoryEntry(
      entry,
    );

    await StorageService.clearPendingAlarm();

    await StorageService
        .setAwakeConfirmationPending(false);

    final bool enabled =
    await StorageService.isAlarmEnabled();

    if (enabled) {
      await scheduleNextConfiguredAlarm(
        forceTomorrow: true,
      );
    }
  }

  // --------------------------------------------------
  // Disable and cancellation
  // --------------------------------------------------

  static Future<void>
  disableDailyAlarm() async {
    await Alarm.stop(dailyAlarmId);
    await Alarm.stop(backupAlarmId);
    await Alarm.stop(
      awakeConfirmationAlarmId,
    );

    await StorageService.setAlarmEnabled(
      false,
    );

    await StorageService
        .clearNextAlarmTime();

    await StorageService
        .clearPendingAlarm();

    await StorageService
        .setAwakeConfirmationPending(false);
  }

  static Future<void>
  cancelBackupAlarm() async {
    await Alarm.stop(backupAlarmId);
  }

  static Future<void>
  cancelAllManagedAlarms() async {
    await Alarm.stop(dailyAlarmId);
    await Alarm.stop(testAlarmId);
    await Alarm.stop(backupAlarmId);
    await Alarm.stop(
      awakeConfirmationAlarmId,
    );
  }
}