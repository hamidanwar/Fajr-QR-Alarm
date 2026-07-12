import 'package:flutter/material.dart';

import '../services/alarm_service.dart';
import '../services/fajr_time_service.dart';
import '../services/storage_service.dart';
import 'pin_protection_dialog.dart';
import 'qr_scanner_screen.dart';
import 'reliability_check_screen.dart';

class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    this.onSettingsChanged,
  });

  final Future<void> Function()? onSettingsChanged;

  @override
  State<SettingsPanel> createState() =>
      _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  static const Color _navy =
  Color(0xFF071C2C);

  static const Color _gold =
  Color(0xFFD7B56D);

  bool _isLoading = true;
  bool _isBusy = false;

  bool _automaticFajr = false;
  bool _qrRegistered = false;
  bool _pinEnabled = false;

  TimeOfDay _manualTime =
  const TimeOfDay(
    hour: 5,
    minute: 0,
  );

  int _fajrAdjustment = 0;
  int _backupMinutes = 0;
  int _strictStepTarget = 30;

  String _difficulty = 'easy';

  Set<int> _selectedWeekdays =
  <int>{};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // --------------------------------------------------
  // Load all saved settings
  // --------------------------------------------------

  Future<void> _loadSettings() async {
    final bool automatic =
    await StorageService
        .isAutomaticFajrEnabled();

    final bool qrRegistered =
    await StorageService.hasQrCode();

    final bool pinEnabled =
    await StorageService.hasPin();

    final int hour =
    await StorageService.getAlarmHour();

    final int minute =
    await StorageService.getAlarmMinute();

    final int adjustment =
    await StorageService
        .getFajrAdjustment();

    final int backup =
    await StorageService
        .getBackupMinutes();

    final int stepTarget =
    await StorageService
        .getStrictStepTarget();

    final String difficulty =
    await StorageService.getDifficulty();

    final Set<int> weekdays =
    await StorageService
        .getSelectedWeekdays();

    if (!mounted) {
      return;
    }

    setState(() {
      _automaticFajr = automatic;
      _qrRegistered = qrRegistered;
      _pinEnabled = pinEnabled;

      _manualTime = TimeOfDay(
        hour: hour,
        minute: minute,
      );

      _fajrAdjustment = adjustment;
      _backupMinutes = backup;
      _strictStepTarget = stepTarget;
      _difficulty = difficulty;
      _selectedWeekdays = weekdays;

      _isLoading = false;
    });
  }

  // --------------------------------------------------
  // Busy-state helper
  // --------------------------------------------------

  Future<void> _perform(
      Future<void> Function() action,
      ) async {
    if (_isBusy) {
      return;
    }

    setState(() {
      _isBusy = true;
    });

    try {
      await action();

      if (widget.onSettingsChanged != null) {
        await widget.onSettingsChanged!();
      }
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
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Reschedule alarm after a setting changes
  // --------------------------------------------------

  Future<void> _rescheduleIfEnabled() async {
    final bool enabled =
    await StorageService.isAlarmEnabled();

    if (!enabled) {
      return;
    }

    final bool automatic =
    await StorageService
        .isAutomaticFajrEnabled();

    if (automatic) {
      await AlarmService
          .scheduleAutomaticFajrAlarm();
    } else {
      final int hour =
      await StorageService.getAlarmHour();

      final int minute =
      await StorageService.getAlarmMinute();

      await AlarmService.scheduleDailyAlarm(
        hour: hour,
        minute: minute,
      );
    }
  }

  // --------------------------------------------------
  // Automatic Fajr timing
  // --------------------------------------------------

  Future<void> _changeAutomaticMode(
      bool enabled,
      ) async {
    await _perform(() async {
      if (enabled) {
        await FajrTimeService
            .refreshAndSaveLocation();
      }

      await StorageService.setAutomaticFajr(
        enabled,
      );

      if (mounted) {
        setState(() {
          _automaticFajr = enabled;
        });
      }

      await _rescheduleIfEnabled();

      _showMessage(
        enabled
            ? 'Automatic Fajr timing enabled.'
            : 'Manual alarm timing enabled.',
      );
    });
  }

  Future<void> _refreshLocation() async {
    await _perform(() async {
      await FajrTimeService
          .refreshAndSaveLocation();

      await _rescheduleIfEnabled();

      _showMessage(
        'Location refreshed and Fajr time updated.',
      );
    });
  }

  // --------------------------------------------------
  // Manual alarm time
  // --------------------------------------------------

  Future<void> _selectManualTime() async {
    final TimeOfDay? selected =
    await showTimePicker(
      context: context,
      initialTime: _manualTime,
      helpText: 'SELECT FAJR ALARM TIME',
    );

    if (selected == null || !mounted) {
      return;
    }

    await _perform(() async {
      await StorageService.saveAlarmTime(
        hour: selected.hour,
        minute: selected.minute,
      );

      await StorageService.setAutomaticFajr(
        false,
      );

      if (mounted) {
        setState(() {
          _manualTime = selected;
          _automaticFajr = false;
        });
      }

      await _rescheduleIfEnabled();

      _showMessage(
        'Manual alarm time updated.',
      );
    });
  }

  // --------------------------------------------------
  // Selected weekdays
  // --------------------------------------------------

  Future<void> _changeWeekday(
      int weekday,
      bool selected,
      ) async {
    final Set<int> updated =
    Set<int>.from(
      _selectedWeekdays,
    );

    if (selected) {
      updated.add(weekday);
    } else {
      updated.remove(weekday);
    }

    if (updated.isEmpty) {
      _showMessage(
        'At least one alarm day must remain selected.',
      );

      return;
    }

    await _perform(() async {
      await StorageService
          .saveSelectedWeekdays(updated);

      if (mounted) {
        setState(() {
          _selectedWeekdays = updated;
        });
      }

      await _rescheduleIfEnabled();
    });
  }

  // --------------------------------------------------
  // Backup alarm
  // --------------------------------------------------

  Future<void> _changeBackup(
      int? minutes,
      ) async {
    if (minutes == null) {
      return;
    }

    await _perform(() async {
      await StorageService.setBackupMinutes(
        minutes,
      );

      if (mounted) {
        setState(() {
          _backupMinutes = minutes;
        });
      }

      await _rescheduleIfEnabled();

      _showMessage(
        minutes == 0
            ? 'Backup alarm disabled.'
            : 'Backup alarm set for $minutes minutes later.',
      );
    });
  }

  // --------------------------------------------------
  // Difficulty mode with PIN protection
  // --------------------------------------------------

  Future<void> _changeDifficulty(
      Set<String> selection,
      ) async {
    if (selection.isEmpty) {
      return;
    }

    final String selected =
        selection.first;

    /*
     * A PIN is required when changing from Strict
     * mode to Normal or Easy mode.
     */
    if (_difficulty == 'strict' &&
        selected != 'strict') {
      final bool allowed =
      await PinProtectionDialog
          .verifyIfRequired(
        context,
        reason:
        'Enter your PIN before leaving Strict mode.',
      );

      if (!allowed || !mounted) {
        return;
      }
    }

    await _perform(() async {
      await StorageService.setDifficulty(
        selected,
      );

      if (mounted) {
        setState(() {
          _difficulty = selected;
        });
      }

      _showMessage(
        '${_difficultyName(selected)} mode selected.',
      );
    });
  }

  // --------------------------------------------------
  // Fajr adjustment
  // --------------------------------------------------

  Future<void> _saveAdjustment(
      double value,
      ) async {
    final int minutes =
    value.round();

    await _perform(() async {
      await StorageService
          .setFajrAdjustment(minutes);

      if (mounted) {
        setState(() {
          _fajrAdjustment = minutes;
        });
      }

      await _rescheduleIfEnabled();

      _showMessage(
        'Fajr adjustment saved.',
      );
    });
  }

  // --------------------------------------------------
  // Strict-mode step target
  // --------------------------------------------------

  Future<void> _saveStepTarget(
      double value,
      ) async {
    final int steps =
    value.round();

    await _perform(() async {
      await StorageService
          .setStrictStepTarget(steps);

      if (mounted) {
        setState(() {
          _strictStepTarget = steps;
        });
      }

      _showMessage(
        'Strict-mode target set to $steps steps.',
      );
    });
  }

  // --------------------------------------------------
  // QR registration with PIN protection
  // --------------------------------------------------

  Future<void> _registerQrCode() async {
    /*
     * The first QR registration does not require a PIN.
     * Replacing an existing QR requires verification.
     */
    if (_qrRegistered) {
      final bool allowed =
      await PinProtectionDialog
          .verifyIfRequired(
        context,
        reason:
        'Enter your PIN before replacing the registered QR code.',
      );

      if (!allowed || !mounted) {
        return;
      }
    }

    final String? scannedValue =
    await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
        const QrScannerScreen(),
      ),
    );

    if (scannedValue == null ||
        scannedValue.isEmpty) {
      return;
    }

    await _perform(() async {
      await StorageService.saveQrCode(
        scannedValue,
      );

      if (mounted) {
        setState(() {
          _qrRegistered = true;
        });
      }

      _showMessage(
        'Wake-up QR code registered successfully.',
      );
    });
  }

  // --------------------------------------------------
  // PIN management
  // --------------------------------------------------

  Future<void> _managePin() async {
    if (_isBusy) {
      return;
    }

    /*
     * No PIN exists yet, so open the create-PIN dialog.
     */
    if (!_pinEnabled) {
      final bool saved =
      await PinProtectionDialog
          .setOrChangePin(context);

      if (!mounted || !saved) {
        return;
      }

      setState(() {
        _pinEnabled = true;
      });

      _showMessage(
        'PIN protection enabled.',
      );

      return;
    }

    /*
     * A PIN already exists, so allow the user
     * to change it or remove it.
     */
    final String? action =
    await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (
          BuildContext sheetContext,
          ) {
        return SafeArea(
          child: Column(
            mainAxisSize:
            MainAxisSize.min,
            children: <Widget>[
              const ListTile(
                title: Text(
                  'PIN Protection',
                  style: TextStyle(
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Choose an action',
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.password_rounded,
                ),
                title: const Text(
                  'Change PIN',
                ),
                onTap: () {
                  Navigator.of(
                    sheetContext,
                  ).pop(
                    'change',
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.lock_open_rounded,
                  color: Colors.orangeAccent,
                ),
                title: const Text(
                  'Remove PIN',
                ),
                onTap: () {
                  Navigator.of(
                    sheetContext,
                  ).pop(
                    'remove',
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) {
      return;
    }

    if (action == 'change') {
      final bool changed =
      await PinProtectionDialog
          .setOrChangePin(context);

      if (changed) {
        _showMessage(
          'Security PIN changed.',
        );
      }

      return;
    }

    if (action == 'remove') {
      final bool removed =
      await PinProtectionDialog.removePin(
        context,
      );

      if (!mounted || !removed) {
        return;
      }

      setState(() {
        _pinEnabled = false;
      });

      _showMessage(
        'PIN protection removed.',
      );
    }
  }
  Future<void> _openReliabilityCheck() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
        const ReliabilityCheckScreen(),
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadSettings();
  }
  // --------------------------------------------------
  // Helper functions
  // --------------------------------------------------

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
          behavior:
          SnackBarBehavior.floating,
        ),
      );
  }

  String _difficultyName(
      String value,
      ) {
    switch (value) {
      case 'normal':
        return 'Normal';
      case 'strict':
        return 'Strict';
      default:
        return 'Easy';
    }
  }

  String _adjustmentText() {
    if (_fajrAdjustment == 0) {
      return 'No adjustment';
    }

    if (_fajrAdjustment > 0) {
      return '+$_fajrAdjustment minutes';
    }

    return '$_fajrAdjustment minutes';
  }

  // --------------------------------------------------
  // Main settings UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: _gold,
        ),
      );
    }

    return Stack(
      children: <Widget>[
        ListView(
          padding: const EdgeInsets.only(
            bottom: 35,
          ),
          children: <Widget>[
            // ------------------------------------------
            // Alarm timing
            // ------------------------------------------

            _sectionTitle(
              'Alarm Timing',
            ),

            _settingsCard(
              child: SwitchListTile(
                contentPadding:
                const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                title: const Text(
                  'Automatic Fajr time',
                ),
                subtitle: const Text(
                  'Calculate Fajr using your saved location',
                ),
                secondary: const Icon(
                  Icons.location_on_outlined,
                  color: _gold,
                ),
                value: _automaticFajr,
                onChanged: _isBusy
                    ? null
                    : _changeAutomaticMode,
              ),
            ),

            const SizedBox(height: 10),

            if (_automaticFajr) ...<Widget>[
              _settingsCard(
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(
                        Icons.tune_rounded,
                        color: _gold,
                      ),
                      title: const Text(
                        'Fajr adjustment',
                      ),
                      subtitle: Text(
                        _adjustmentText(),
                      ),
                    ),
                    Slider(
                      value:
                      _fajrAdjustment.toDouble(),
                      min: -30,
                      max: 30,
                      divisions: 12,
                      label:
                      _adjustmentText(),
                      onChanged: _isBusy
                          ? null
                          : (double value) {
                        setState(() {
                          _fajrAdjustment =
                              value.round();
                        });
                      },
                      onChangeEnd: _isBusy
                          ? null
                          : _saveAdjustment,
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        14,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child:
                        OutlinedButton.icon(
                          onPressed: _isBusy
                              ? null
                              : _refreshLocation,
                          icon: const Icon(
                            Icons.my_location,
                          ),
                          label: const Text(
                            'REFRESH LOCATION',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              _settingsCard(
                child: ListTile(
                  leading: const Icon(
                    Icons.access_time_rounded,
                    color: _gold,
                  ),
                  title: const Text(
                    'Manual alarm time',
                  ),
                  subtitle: Text(
                    _manualTime.format(context),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: _isBusy
                      ? null
                      : _selectManualTime,
                ),
              ),
            ],

            const SizedBox(height: 22),

            // ------------------------------------------
            // Alarm weekdays
            // ------------------------------------------

            _sectionTitle(
              'Alarm Days',
            ),

            _settingsCard(
              child: Padding(
                padding:
                const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _weekdayChip(
                      'Mon',
                      DateTime.monday,
                    ),
                    _weekdayChip(
                      'Tue',
                      DateTime.tuesday,
                    ),
                    _weekdayChip(
                      'Wed',
                      DateTime.wednesday,
                    ),
                    _weekdayChip(
                      'Thu',
                      DateTime.thursday,
                    ),
                    _weekdayChip(
                      'Fri',
                      DateTime.friday,
                    ),
                    _weekdayChip(
                      'Sat',
                      DateTime.saturday,
                    ),
                    _weekdayChip(
                      'Sun',
                      DateTime.sunday,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ------------------------------------------
            // Backup alarm
            // ------------------------------------------

            _settingsCard(
              child:
              DropdownButtonFormField<int>(
                key: ValueKey<int>(
                  _backupMinutes,
                ),
                initialValue:
                _backupMinutes,
                decoration:
                const InputDecoration(
                  prefixIcon: Icon(
                    Icons.alarm_add_rounded,
                    color: _gold,
                  ),
                  labelText: 'Backup alarm',
                  border: InputBorder.none,
                  contentPadding:
                  EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                items:
                const <DropdownMenuItem<int>>[
                  DropdownMenuItem<int>(
                    value: 0,
                    child: Text(
                      'Disabled',
                    ),
                  ),
                  DropdownMenuItem<int>(
                    value: 5,
                    child: Text(
                      '5 minutes later',
                    ),
                  ),
                  DropdownMenuItem<int>(
                    value: 10,
                    child: Text(
                      '10 minutes later',
                    ),
                  ),
                  DropdownMenuItem<int>(
                    value: 15,
                    child: Text(
                      '15 minutes later',
                    ),
                  ),
                ],
                onChanged: _isBusy
                    ? null
                    : _changeBackup,
              ),
            ),

            const SizedBox(height: 22),

            // ------------------------------------------
            // Difficulty selection
            // ------------------------------------------

            _sectionTitle(
              'Wake-up Difficulty',
            ),

            _settingsCard(
              child: Padding(
                padding:
                const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child:
                      SegmentedButton<String>(
                        segments:
                        const <
                            ButtonSegment<
                                String>>[
                          ButtonSegment<String>(
                            value: 'easy',
                            label: Text('Easy'),
                            icon: Icon(
                              Icons.qr_code_rounded,
                            ),
                          ),
                          ButtonSegment<String>(
                            value: 'normal',
                            label:
                            Text('Normal'),
                            icon: Icon(
                              Icons
                                  .notifications_active_outlined,
                            ),
                          ),
                          ButtonSegment<String>(
                            value: 'strict',
                            label:
                            Text('Strict'),
                            icon: Icon(
                              Icons
                                  .directions_walk_rounded,
                            ),
                          ),
                        ],
                        selected: <String>{
                          _difficulty,
                        },
                        onSelectionChanged:
                        _isBusy
                            ? null
                            : _changeDifficulty,
                      ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      _difficulty == 'easy'
                          ? 'Scan the registered QR code to complete the alarm.'
                          : _difficulty == 'normal'
                          ? 'Scan the QR code, then confirm you are awake after two minutes.'
                          : 'Scan the QR code, walk the required steps, then confirm you are awake.',
                      style: TextStyle(
                        color: Colors.white
                            .withValues(
                          alpha: 0.65,
                        ),
                        height: 1.4,
                      ),
                    ),

                    if (_difficulty ==
                        'strict') ...<Widget>[
                      const SizedBox(
                        height: 18,
                      ),
                      Text(
                        'Step target: $_strictStepTarget steps',
                        style:
                        const TextStyle(
                          fontWeight:
                          FontWeight.w600,
                        ),
                      ),
                      Slider(
                        value:
                        _strictStepTarget
                            .toDouble(),
                        min: 10,
                        max: 100,
                        divisions: 9,
                        label:
                        '$_strictStepTarget steps',
                        onChanged: _isBusy
                            ? null
                            : (double value) {
                          setState(() {
                            _strictStepTarget =
                                value.round();
                          });
                        },
                        onChangeEnd: _isBusy
                            ? null
                            : _saveStepTarget,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            // ------------------------------------------
            // QR code settings
            // ------------------------------------------

            _sectionTitle(
              'Wake-up QR Code',
            ),

            _settingsCard(
              child: ListTile(
                leading: Icon(
                  _qrRegistered
                      ? Icons.qr_code_2_rounded
                      : Icons
                      .qr_code_scanner_rounded,
                  color: _gold,
                ),
                title: Text(
                  _qrRegistered
                      ? 'QR code registered'
                      : 'No QR code registered',
                ),
                subtitle: Text(
                  _qrRegistered
                      ? 'Scan a new code to replace it'
                      : 'A QR code is required before enabling the alarm',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: _isBusy
                    ? null
                    : _registerQrCode,
              ),
            ),

            const SizedBox(height: 22),

            // ------------------------------------------
            // PIN protection
            // ------------------------------------------

            _sectionTitle(
              'Security',
            ),

            _settingsCard(
              child: ListTile(
                leading: Icon(
                  _pinEnabled
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  color: _gold,
                ),
                title: Text(
                  _pinEnabled
                      ? 'PIN protection enabled'
                      : 'Set security PIN',
                ),
                subtitle: Text(
                  _pinEnabled
                      ? 'Protects alarm disabling, QR replacement and Strict mode'
                      : 'Create a PIN to protect important settings',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: _isBusy
                    ? null
                    : _managePin,
              ),
            ),


            const SizedBox(height: 2),

            _sectionTitle(
              'Reliability',
            ),

            _settingsCard(
              child: ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: _gold,
                ),
                title: const Text(
                  'Check alarm reliability',
                ),
                subtitle: const Text(
                  'Review permissions, location, QR setup and phone settings',
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: _isBusy
                    ? null
                    : _openReliabilityCheck,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),

        // ----------------------------------------------
        // Busy loading overlay
        // ----------------------------------------------

        if (_isBusy)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: _navy.withValues(
                  alpha: 0.35,
                ),
                alignment:
                Alignment.center,
                child:
                const CircularProgressIndicator(
                  color: _gold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // --------------------------------------------------
  // Reusable UI widgets
  // --------------------------------------------------

  Widget _sectionTitle(
      String title,
      ) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 10,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: _gold,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _settingsCard({
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius:
        BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.07,
          ),
        ),
      ),
      child: child,
    );
  }

  Widget _weekdayChip(
      String label,
      int weekday,
      ) {
    final bool selected =
    _selectedWeekdays.contains(
      weekday,
    );

    return FilterChip(
      label: Text(label),
      selected: selected,
      selectedColor:
      const Color(0xFF0F766E),
      checkmarkColor: Colors.white,
      onSelected: _isBusy
          ? null
          : (bool value) {
        _changeWeekday(
          weekday,
          value,
        );
      },
    );
  }
}
