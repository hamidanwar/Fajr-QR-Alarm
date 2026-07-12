import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';

import '../models/alarm_history_entry.dart';
import 'alarm_service.dart';
import 'storage_service.dart';

class AlarmRecoveryService {
  AlarmRecoveryService._();

  /// Checks the saved alarm state whenever the app starts.
  ///
  /// It will:
  /// 1. Leave an actively ringing alarm untouched.
  /// 2. Restore a missing future alarm.
  /// 3. Record an overdue, non-ringing alarm as missed.
  /// 4. Schedule the next selected alarm day.
  static Future<void> recoverOnLaunch() async {
    try {
      await _performRecovery();
    } catch (error, stackTrace) {
      // Recovery must never prevent the app from opening.
      debugPrint(
        'Alarm recovery failed: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );
    }
  }

  static Future<void> _performRecovery() async {
    final bool alarmEnabled =
    await StorageService.isAlarmEnabled();

    if (!alarmEnabled) {
      return;
    }

    /*
     * Never mark an alarm as missed while one of the
     * managed alarms is currently ringing.
     */
    final bool primaryRinging =
    await Alarm.isRinging(
      AlarmService.dailyAlarmId,
    );

    final bool backupRinging =
    await Alarm.isRinging(
      AlarmService.backupAlarmId,
    );

    final bool confirmationRinging =
    await Alarm.isRinging(
      AlarmService.awakeConfirmationAlarmId,
    );

    if (primaryRinging ||
        backupRinging ||
        confirmationRinging) {
      return;
    }

    final DateTime? savedNextAlarm =
    await StorageService.getNextAlarmTime();

    final List<AlarmSettings> savedAlarms =
    await Alarm.getAlarms();

    final DateTime now = DateTime.now();

    /*
     * The app says the alarm is enabled, but it has no
     * saved next time. Rebuild the schedule.
     */
    if (savedNextAlarm == null) {
      await AlarmService
          .scheduleNextConfiguredAlarm();

      return;
    }

    /*
     * The next alarm is still in the future.
     * Confirm that the plugin still contains it.
     */
    if (savedNextAlarm.isAfter(now)) {
      final bool primaryStillScheduled =
      savedAlarms.any(
            (AlarmSettings alarm) {
          return alarm.id ==
              AlarmService.dailyAlarmId &&
              alarm.dateTime.isAfter(now);
        },
      );

      if (!primaryStillScheduled) {
        await AlarmService
            .scheduleNextConfiguredAlarm();
      }

      return;
    }

    /*
     * Do not immediately classify the alarm as missed.
     *
     * This grace period allows:
     * - the primary alarm to start,
     * - the backup alarm to ring,
     * - Normal-mode confirmation to complete.
     */
    final int backupMinutes =
    await StorageService.getBackupMinutes();

    final int graceMinutes =
    backupMinutes > 0
        ? backupMinutes + 5
        : 10;

    final DateTime missedDeadline =
    savedNextAlarm.add(
      Duration(minutes: graceMinutes),
    );

    if (now.isBefore(missedDeadline)) {
      return;
    }

    await _recordMissedAlarm(
      scheduledAt: savedNextAlarm,
    );

    await StorageService.clearPendingAlarm();

    await StorageService
        .setAwakeConfirmationPending(false);

    await Alarm.stop(
      AlarmService.dailyAlarmId,
    );

    await Alarm.stop(
      AlarmService.backupAlarmId,
    );

    await Alarm.stop(
      AlarmService.awakeConfirmationAlarmId,
    );

    /*
     * Schedule the next selected day instead of leaving
     * the app without another alarm.
     */
    await AlarmService.scheduleNextConfiguredAlarm(
      forceTomorrow: true,
    );
  }

  static Future<void> _recordMissedAlarm({
    required DateTime scheduledAt,
  }) async {
    final List<AlarmHistoryEntry> history =
    await StorageService.getHistory();

    /*
     * Only one Fajr result should exist per calendar day.
     * This avoids creating duplicate missed entries.
     */
    final bool dayAlreadyRecorded =
    history.any(
          (AlarmHistoryEntry entry) {
        return _sameCalendarDay(
          entry.scheduledAt,
          scheduledAt,
        );
      },
    );

    if (dayAlreadyRecorded) {
      return;
    }

    final String difficulty =
    await StorageService.getDifficulty();

    final AlarmHistoryEntry missedEntry =
    AlarmHistoryEntry(
      id:
      '${scheduledAt.millisecondsSinceEpoch}_missed',
      scheduledAt: scheduledAt,
      completedAt: null,
      success: false,
      difficulty: difficulty,
      wakeDelayMinutes: 0,
      usedBackupAlarm: false,
    );

    await StorageService.addHistoryEntry(
      missedEntry,
    );
  }

  static bool _sameCalendarDay(
      DateTime first,
      DateTime second,
      ) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}