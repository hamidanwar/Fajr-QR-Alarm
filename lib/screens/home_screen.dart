import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'settings_panel.dart';
import 'pin_protection_dialog.dart';

import '../models/alarm_history_entry.dart';
import '../services/alarm_service.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
  });

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _navy = Color(0xFF071C2C);
  static const Color _emerald = Color(0xFF0F766E);
  static const Color _gold = Color(0xFFD7B56D);

  int _selectedIndex = 0;

  bool _isLoading = true;
  bool _isChangingAlarm = false;
  bool _alarmEnabled = false;
  bool _qrRegistered = false;
  bool _automaticFajr = false;

  DateTime? _nextAlarmTime;
  DateTime _focusedCalendarDay = DateTime.now();

  int _currentStreak = 0;
  double _successPercentage = 0;
  double _averageDelay = 0;

  String _difficulty = 'easy';

  List<AlarmHistoryEntry> _history =
  <AlarmHistoryEntry>[];

  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();

    _loadAppData();

    _clockTimer = Timer.periodic(
      const Duration(seconds: 30),
          (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  Future<void> _loadAppData() async {
    final bool alarmEnabled =
    await StorageService.isAlarmEnabled();

    final bool qrRegistered =
    await StorageService.hasQrCode();

    final bool automaticFajr =
    await StorageService
        .isAutomaticFajrEnabled();

    final DateTime? nextAlarm =
    await StorageService.getNextAlarmTime();

    final int streak =
    await StorageService.getCurrentStreak();

    final double successPercentage =
    await StorageService
        .getSuccessPercentage();

    final double averageDelay =
    await StorageService
        .getAverageWakeDelayMinutes();

    final String difficulty =
    await StorageService.getDifficulty();

    final List<AlarmHistoryEntry> history =
    await StorageService.getHistory();

    if (!mounted) {
      return;
    }

    setState(() {
      _alarmEnabled = alarmEnabled;
      _qrRegistered = qrRegistered;
      _automaticFajr = automaticFajr;
      _nextAlarmTime = nextAlarm;
      _currentStreak = streak;
      _successPercentage = successPercentage;
      _averageDelay = averageDelay;
      _difficulty = difficulty;
      _history = history;
      _isLoading = false;
    });
  }

  Future<void> _changeAlarmStatus(
      bool enabled,
      ) async {
    if (_isChangingAlarm) {
      return;
    }

    // Disabling the alarm requires the PIN
    // when PIN protection is enabled.
    if (!enabled) {
      final bool allowed =
      await PinProtectionDialog.verifyIfRequired(
        context,
        reason:
        'Enter your PIN before disabling the daily Fajr alarm.',
      );

      if (!allowed || !mounted) {
        return;
      }
    }

    if (enabled && !_qrRegistered) {
      _showMessage(
        'Register a QR code before enabling the alarm.',
      );

      setState(() {
        _selectedIndex = 2;
      });

      return;
    }

    setState(() {
      _isChangingAlarm = true;
    });

    try {
      if (enabled) {
        await PermissionService.requestAlarmPermissions();

        DateTime scheduledTime;

        if (_automaticFajr) {
          scheduledTime =
          await AlarmService.scheduleAutomaticFajrAlarm();
        } else {
          final int hour =
          await StorageService.getAlarmHour();

          final int minute =
          await StorageService.getAlarmMinute();

          scheduledTime =
          await AlarmService.scheduleDailyAlarm(
            hour: hour,
            minute: minute,
          );
        }

        _showMessage(
          'Alarm scheduled for ${DateFormat('EEE, d MMM • h:mm a').format(scheduledTime)}.',
        );
      } else {
        await AlarmService.disableDailyAlarm();

        _showMessage(
          'Daily alarm disabled.',
        );
      }

      await _loadAppData();
    } catch (error) {
      _showMessage(
        error.toString().replaceFirst(
          'Exception: ',
          '',
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isChangingAlarm = false;
        });
      }
    }
  }

  Future<void> _scheduleTestAlarm() async {
    if (!_qrRegistered) {
      _showMessage(
        'Register a QR code before testing the alarm.',
      );

      setState(() {
        _selectedIndex = 2;
      });

      return;
    }

    try {
      await PermissionService
          .requestAlarmPermissions();

      await AlarmService.scheduleTestAlarm(
        seconds: 10,
      );

      _showMessage(
        'Test alarm will ring in 10 seconds.',
      );
    } catch (error) {
      _showMessage(
        'Could not schedule the test alarm.',
      );
    }
  }

  Future<void> _clearHistory() async {
    if (_history.isEmpty) {
      _showMessage(
        'There is no wake-up history to delete.',
      );
      return;
    }

    final bool allowed =
    await PinProtectionDialog.verifyIfRequired(
      context,
      reason:
      'Enter your PIN before deleting all wake-up history.',
    );

    if (!allowed || !mounted) {
      return;
    }

    // Allow the PIN dialog to close completely before
    // opening another dialog.
    await Future<void>.delayed(
      const Duration(milliseconds: 400),
    );

    if (!mounted) {
      return;
    }

    final bool? confirmed =
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (
          BuildContext dialogContext,
          ) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_forever_rounded,
            color: Colors.redAccent,
            size: 44,
          ),
          title: const Text(
            'Delete All History?',
          ),
          content: const Text(
            'This will permanently remove all wake-up records, streak data, success rate and calendar entries.',
            textAlign: TextAlign.center,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(false);
              },
              child: const Text(
                'CANCEL',
              ),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(true);
              },
              style: FilledButton.styleFrom(
                backgroundColor:
                Colors.redAccent,
                foregroundColor:
                Colors.white,
              ),
              child: const Text(
                'DELETE',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    // Allow the confirmation dialog to close completely.
    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    await StorageService.clearHistory();

    if (!mounted) {
      return;
    }

    await _loadAppData();

    if (!mounted) {
      return;
    }

    _showMessage(
      'Wake-up history deleted.',
    );
  }

  void _showMessage(
      String message,
      ) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _countdownText() {
    final DateTime? alarmTime =
        _nextAlarmTime;

    if (!_alarmEnabled || alarmTime == null) {
      return 'Alarm is not scheduled';
    }

    final Duration difference =
    alarmTime.difference(DateTime.now());

    if (difference.isNegative) {
      return 'Alarm time has arrived';
    }

    final int totalHours =
        difference.inHours;

    final int minutes =
    difference.inMinutes.remainder(60);

    if (totalHours >= 24) {
      final int days =
          difference.inDays;

      final int remainingHours =
      totalHours.remainder(24);

      return '${days}d ${remainingHours}h ${minutes}m remaining';
    }

    return '${totalHours}h ${minutes.toString().padLeft(2, '0')}m remaining';
  }

  String _alarmTimeText() {
    final DateTime? alarmTime =
        _nextAlarmTime;

    if (!_alarmEnabled || alarmTime == null) {
      return '--:--';
    }

    return DateFormat('h:mm a').format(
      alarmTime,
    );
  }

  String _alarmDateText() {
    final DateTime? alarmTime =
        _nextAlarmTime;

    if (!_alarmEnabled || alarmTime == null) {
      return 'Open Settings to configure';
    }

    return DateFormat(
      'EEEE, d MMMM',
    ).format(alarmTime);
  }

  String _difficultyLabel() {
    switch (_difficulty) {
      case 'normal':
        return 'Normal';
      case 'strict':
        return 'Strict';
      default:
        return 'Easy';
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      _HomeDashboardTab(
        isLoading: _isLoading,
        alarmEnabled: _alarmEnabled,
        qrRegistered: _qrRegistered,
        automaticFajr: _automaticFajr,
        isChangingAlarm: _isChangingAlarm,
        alarmTime: _alarmTimeText(),
        alarmDate: _alarmDateText(),
        countdown: _countdownText(),
        currentStreak: _currentStreak,
        difficulty: _difficultyLabel(),
        onAlarmChanged: _changeAlarmStatus,
        onTestAlarm: _scheduleTestAlarm,
        onOpenSettings: () {
          setState(() {
            _selectedIndex = 2;
          });
        },
        onRefresh: _loadAppData,
      ),
      _ProgressTab(
        history: _history,
        streak: _currentStreak,
        successPercentage:
        _successPercentage,
        averageDelay: _averageDelay,
        focusedDay: _focusedCalendarDay,
        onFocusedDayChanged: (
            DateTime day,
            ) {
          setState(() {
            _focusedCalendarDay = day;
          });
        },
        onRefresh: _loadAppData,
        onClearHistory: _clearHistory,
      ),
      _SettingsPreviewTab(
        automaticFajr: _automaticFajr,
        difficulty: _difficultyLabel(),
        qrRegistered: _qrRegistered,
        onSettingsChanged: _loadAppData,
      ),
    ];

    return Scaffold(
      backgroundColor: _navy,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor:
        const Color(0xFF0A2738),
        indicatorColor:
        _emerald.withValues(alpha: 0.55),
        labelBehavior:
        NavigationDestinationLabelBehavior
            .alwaysShow,
        onDestinationSelected: (
            int index,
            ) {
          setState(() {
            _selectedIndex = index;
          });

          if (index == 0 || index == 1) {
            _loadAppData();
          }
        },
        destinations:
        const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(
              Icons.home_outlined,
            ),
            selectedIcon: Icon(
              Icons.home_rounded,
              color: _gold,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.insights_outlined,
            ),
            selectedIcon: Icon(
              Icons.insights_rounded,
              color: _gold,
            ),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.settings_outlined,
            ),
            selectedIcon: Icon(
              Icons.settings_rounded,
              color: _gold,
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _HomeDashboardTab extends StatelessWidget {
  const _HomeDashboardTab({
    required this.isLoading,
    required this.alarmEnabled,
    required this.qrRegistered,
    required this.automaticFajr,
    required this.isChangingAlarm,
    required this.alarmTime,
    required this.alarmDate,
    required this.countdown,
    required this.currentStreak,
    required this.difficulty,
    required this.onAlarmChanged,
    required this.onTestAlarm,
    required this.onOpenSettings,
    required this.onRefresh,
  });

  final bool isLoading;
  final bool alarmEnabled;
  final bool qrRegistered;
  final bool automaticFajr;
  final bool isChangingAlarm;

  final String alarmTime;
  final String alarmDate;
  final String countdown;
  final int currentStreak;
  final String difficulty;

  final ValueChanged<bool> onAlarmChanged;
  final VoidCallback onTestAlarm;
  final VoidCallback onOpenSettings;
  final Future<void> Function() onRefresh;

  static const Color _navy =
  Color(0xFF071C2C);

  static const Color _emerald =
  Color(0xFF0F766E);

  static const Color _gold =
  Color(0xFFD7B56D);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFF071C2C),
            Color(0xFF0A3040),
            Color(0xFF0B3A46),
          ],
        ),
      ),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: onRefresh,
          color: _emerald,
          child: SingleChildScrollView(
            physics:
            const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              20,
              18,
              20,
              30,
            ),
            child: isLoading
                ? const SizedBox(
              height: 600,
              child: Center(
                child:
                CircularProgressIndicator(
                  color: _gold,
                ),
              ),
            )
                : Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 48,
                      height: 48,
                      decoration:
                      BoxDecoration(
                        color:
                        _emerald.withValues(
                          alpha: 0.22,
                        ),
                        borderRadius:
                        BorderRadius.circular(
                          16,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .nightlight_round,
                        color: _gold,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                        children: <Widget>[
                          const Text(
                            'Assalamu Alaikum',
                            style: TextStyle(
                              color:
                              Colors.white,
                              fontSize: 21,
                              fontWeight:
                              FontWeight.bold,
                            ),
                          ),
                          const SizedBox(
                            height: 3,
                          ),
                          Text(
                            DateFormat(
                              'EEEE, d MMMM',
                            ).format(
                              DateTime.now(),
                            ),
                            style: TextStyle(
                              color: Colors.white
                                  .withValues(
                                alpha: 0.65,
                              ),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onRefresh,
                      tooltip: 'Refresh',
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    borderRadius:
                    BorderRadius.circular(
                      30,
                    ),
                    gradient:
                    const LinearGradient(
                      begin:
                      Alignment.topLeft,
                      end: Alignment
                          .bottomRight,
                      colors: <Color>[
                        Color(0xFF0F766E),
                        Color(0xFF0B4D59),
                      ],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black
                            .withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 24,
                        offset:
                        const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                        children: <Widget>[
                          const Icon(
                            Icons
                                .alarm_rounded,
                            size: 18,
                            color: _gold,
                          ),
                          const SizedBox(
                            width: 8,
                          ),
                          Text(
                            automaticFajr
                                ? 'NEXT FAJR ALARM'
                                : 'NEXT MANUAL ALARM',
                            style:
                            const TextStyle(
                              color: _gold,
                              fontSize: 13,
                              fontWeight:
                              FontWeight.bold,
                              letterSpacing: 1.7,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 16,
                      ),
                      Text(
                        alarmTime,
                        style:
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 53,
                          height: 1,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                      const SizedBox(
                        height: 12,
                      ),
                      Text(
                        alarmDate,
                        style: TextStyle(
                          color: Colors.white
                              .withValues(
                            alpha: 0.80,
                          ),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(
                        height: 8,
                      ),
                      Container(
                        padding:
                        const EdgeInsets
                            .symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration:
                        BoxDecoration(
                          color: _navy
                              .withValues(
                            alpha: 0.35,
                          ),
                          borderRadius:
                          BorderRadius.circular(
                            30,
                          ),
                        ),
                        child: Text(
                          countdown,
                          style:
                          const TextStyle(
                            color:
                            Colors.white,
                            fontWeight:
                            FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 22,
                      ),
                      Container(
                        padding:
                        const EdgeInsets
                            .symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        decoration:
                        BoxDecoration(
                          color: Colors.white
                              .withValues(
                            alpha: 0.10,
                          ),
                          borderRadius:
                          BorderRadius.circular(
                            18,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                alarmEnabled
                                    ? 'Daily alarm enabled'
                                    : 'Daily alarm disabled',
                                style:
                                const TextStyle(
                                  color:
                                  Colors.white,
                                  fontWeight:
                                  FontWeight
                                      .w600,
                                ),
                              ),
                            ),
                            if (isChangingAlarm)
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _gold,
                                ),
                              )
                            else
                              Switch(
                                value:
                                alarmEnabled,
                                activeThumbColor:
                                _gold,
                                onChanged:
                                onAlarmChanged,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: <Widget>[
                    Expanded(
                      child: _StatusCard(
                        icon: Icons
                            .local_fire_department_rounded,
                        value:
                        '$currentStreak',
                        label:
                        'Day streak',
                        iconColor:
                        Colors.orangeAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatusCard(
                        icon: Icons
                            .shield_rounded,
                        value: difficulty,
                        label:
                        'Difficulty',
                        iconColor: _gold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Container(
                  padding:
                  const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white
                        .withValues(
                      alpha: 0.07,
                    ),
                    borderRadius:
                    BorderRadius.circular(
                      22,
                    ),
                    border: Border.all(
                      color: Colors.white
                          .withValues(
                        alpha: 0.08,
                      ),
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      _InformationRow(
                        icon: Icons
                            .qr_code_2_rounded,
                        title: 'Wake-up QR',
                        value: qrRegistered
                            ? 'Registered'
                            : 'Not registered',
                        good: qrRegistered,
                      ),
                      const Divider(
                        height: 28,
                      ),
                      _InformationRow(
                        icon: Icons
                            .schedule_rounded,
                        title:
                        'Alarm timing',
                        value: automaticFajr
                            ? 'Automatic Fajr'
                            : 'Manual time',
                        good: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    onPressed:
                    onTestAlarm,
                    icon: const Icon(
                      Icons
                          .notifications_active_rounded,
                    ),
                    label: const Text(
                      'TEST ALARM IN 10 SECONDS',
                      style: TextStyle(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                    style:
                    FilledButton.styleFrom(
                      backgroundColor:
                      _gold,
                      foregroundColor:
                      _navy,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child:
                  OutlinedButton.icon(
                    onPressed:
                    onOpenSettings,
                    icon: const Icon(
                      Icons
                          .tune_rounded,
                    ),
                    label: const Text(
                      'ALARM SETTINGS',
                    ),
                    style:
                    OutlinedButton.styleFrom(
                      foregroundColor:
                      Colors.white,
                      side: BorderSide(
                        color: Colors.white
                            .withValues(
                          alpha: 0.30,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressTab extends StatelessWidget {
  const _ProgressTab({
    required this.history,
    required this.streak,
    required this.successPercentage,
    required this.averageDelay,
    required this.focusedDay,
    required this.onFocusedDayChanged,
    required this.onRefresh,
    required this.onClearHistory,
  });

  final List<AlarmHistoryEntry> history;
  final int streak;
  final double successPercentage;
  final double averageDelay;
  final DateTime focusedDay;
  final ValueChanged<DateTime>
  onFocusedDayChanged;
  final Future<void> Function() onRefresh;
  final Future<void> Function()
  onClearHistory;

  static const Color _navy =
  Color(0xFF071C2C);

  static const Color _gold =
  Color(0xFFD7B56D);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _navy,
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: SingleChildScrollView(
            physics:
            const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              20,
              22,
              20,
              35,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Your Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track your Fajr wake-up consistency.',
                  style: TextStyle(
                    color: Colors.white.withValues(
                      alpha: 0.65,
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  children: <Widget>[
                    Expanded(
                      child: _ProgressCard(
                        value: '$streak',
                        label: 'Current streak',
                        suffix: ' days',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProgressCard(
                        value:
                        '${successPercentage.toStringAsFixed(0)}%',
                        label: 'Success rate',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProgressCard(
                        value: averageDelay
                            .toStringAsFixed(1),
                        label: 'Average delay',
                        suffix: ' min',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                Container(
                  padding:
                  const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white
                        .withValues(
                      alpha: 0.07,
                    ),
                    borderRadius:
                    BorderRadius.circular(24),
                  ),
                  child:
                  TableCalendar<AlarmHistoryEntry>(
                    firstDay:
                    DateTime.utc(2025, 1, 1),
                    lastDay:
                    DateTime.utc(2035, 12, 31),
                    focusedDay: focusedDay,
                    calendarFormat:
                    CalendarFormat.month,
                    availableCalendarFormats:
                    const <CalendarFormat,
                        String>{
                      CalendarFormat.month:
                      'Month',
                    },
                    onPageChanged:
                    onFocusedDayChanged,
                    eventLoader: (
                        DateTime day,
                        ) {
                      return history.where(
                            (
                            AlarmHistoryEntry entry,
                            ) {
                          return isSameDay(
                            entry.scheduledAt,
                            day,
                          );
                        },
                      ).toList();
                    },
                    headerStyle:
                    const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle:
                      TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight:
                        FontWeight.bold,
                      ),
                      leftChevronIcon: Icon(
                        Icons.chevron_left,
                        color: _gold,
                      ),
                      rightChevronIcon: Icon(
                        Icons.chevron_right,
                        color: _gold,
                      ),
                    ),
                    daysOfWeekStyle:
                    DaysOfWeekStyle(
                      weekdayStyle:
                      TextStyle(
                        color: Colors.white
                            .withValues(
                          alpha: 0.65,
                        ),
                      ),
                      weekendStyle:
                      TextStyle(
                        color: Colors.white
                            .withValues(
                          alpha: 0.65,
                        ),
                      ),
                    ),
                    calendarStyle:
                    CalendarStyle(
                      outsideDaysVisible: false,
                      defaultTextStyle:
                      const TextStyle(
                        color: Colors.white,
                      ),
                      weekendTextStyle:
                      const TextStyle(
                        color: Colors.white,
                      ),
                      todayDecoration:
                      BoxDecoration(
                        shape: BoxShape.circle,
                        color: _gold.withValues(
                          alpha: 0.25,
                        ),
                        border: Border.all(
                          color: _gold,
                        ),
                      ),
                      markerDecoration:
                      const BoxDecoration(
                        color: _gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Recent Wake-ups',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete history',
                      onPressed: history.isEmpty
                          ? null
                          : () async {
                        await onClearHistory();
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                      ),
                      color: Colors.redAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (history.isEmpty)
                  Container(
                    width: double.infinity,
                    padding:
                    const EdgeInsets.all(
                      28,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white
                          .withValues(
                        alpha: 0.06,
                      ),
                      borderRadius:
                      BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Icon(
                          Icons
                              .calendar_month_outlined,
                          size: 50,
                          color: Colors.white
                              .withValues(
                            alpha: 0.45,
                          ),
                        ),
                        const SizedBox(
                          height: 12,
                        ),
                        Text(
                          'No wake-up history yet.',
                          style: TextStyle(
                            color: Colors.white
                                .withValues(
                              alpha: 0.75,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...history
                      .take(7)
                      .map(
                        (
                        AlarmHistoryEntry entry,
                        ) {
                      return _HistoryTile(
                        entry: entry,
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsPreviewTab extends StatelessWidget {
  const _SettingsPreviewTab({
    required this.automaticFajr,
    required this.difficulty,
    required this.qrRegistered,
    required this.onSettingsChanged,
  });

  final bool automaticFajr;
  final String difficulty;
  final bool qrRegistered;
  final Future<void> Function()
  onSettingsChanged;


  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF071C2C),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            20,
            20,
            20,
            0,
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Settings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Configure how and when your alarm works.',
                style: TextStyle(
                  color: Colors.white.withValues(
                    alpha: 0.65,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: <Widget>[
                  Expanded(
                    child: _SettingsPreviewCard(
                      icon:
                      Icons.schedule_rounded,
                      title: 'Timing',
                      value: automaticFajr
                          ? 'Automatic'
                          : 'Manual',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SettingsPreviewCard(
                      icon:
                      Icons.shield_rounded,
                      title: 'Difficulty',
                      value: difficulty,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SettingsPreviewCard(
                      icon:
                      Icons.qr_code_rounded,
                      title: 'QR',
                      value: qrRegistered
                          ? 'Ready'
                          : 'Missing',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: SettingsPanel(
                  onSettingsChanged:
                  onSettingsChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.iconColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius:
        BorderRadius.circular(21),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.07,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            icon,
            color: iconColor,
            size: 27,
          ),
          const SizedBox(height: 13),
          Text(
            value,
            maxLines: 1,
            overflow:
            TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight:
              FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.58,
              ),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.good,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool good;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          icon,
          color:
          const Color(0xFFD7B56D),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight:
              FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: good
                ? Colors.greenAccent
                : Colors.orangeAccent,
            fontWeight:
            FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.value,
    required this.label,
    this.suffix = '',
  });

  final String value;
  final String label;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 115,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius:
        BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment:
        MainAxisAlignment.center,
        children: <Widget>[
          FittedBox(
            child: Text(
              '$value$suffix',
              style: const TextStyle(
                color:
                Color(0xFFD7B56D),
                fontSize: 21,
                fontWeight:
                FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.62,
              ),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.entry,
  });

  final AlarmHistoryEntry entry;

  String _difficultyText() {
    if (entry.difficulty == 'strict') {
      return 'Strict';
    }

    if (entry.difficulty == 'normal') {
      return 'Normal';
    }

    return 'Easy';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.06,
        ),
        borderRadius:
        BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration:
            const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF0F766E),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  DateFormat(
                    'EEEE, d MMM',
                  ).format(
                    entry.scheduledAt,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight:
                    FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_difficultyText()} • ${entry.wakeDelayMinutes} min delay',
                  style: TextStyle(
                    color: Colors.white
                        .withValues(
                      alpha: 0.58,
                    ),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            DateFormat(
              'h:mm a',
            ).format(
              entry.completedAt ??
                  entry.scheduledAt,
            ),
            style: const TextStyle(
              color:
              Color(0xFFD7B56D),
              fontWeight:
              FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsPreviewCard extends StatelessWidget {
  const _SettingsPreviewCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.07,
          ),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            icon,
            color: const Color(0xFFD7B56D),
            size: 27,
          ),

          const SizedBox(height: 9),

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.65,
              ),
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}