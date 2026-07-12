import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/fajr_time_service.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';

class ReliabilityCheckScreen extends StatefulWidget {
  const ReliabilityCheckScreen({
    super.key,
  });

  @override
  State<ReliabilityCheckScreen> createState() =>
      _ReliabilityCheckScreenState();
}

class _ReliabilityCheckScreenState
    extends State<ReliabilityCheckScreen> {
  static const Color _navy =
  Color(0xFF071C2C);

  static const Color _gold =
  Color(0xFFD7B56D);

  bool _isLoading = true;
  bool _isPerformingAction = false;

  bool _cameraPermission = false;
  bool _notificationPermission = false;
  bool _exactAlarmPermission = false;
  bool _activityPermission = false;

  bool _locationService = false;
  bool _locationPermission = false;
  bool _savedLocation = false;

  bool _qrRegistered = false;
  bool _alarmEnabled = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _refreshChecks();
  }

  Future<void> _refreshChecks() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final bool cameraPermission =
      await PermissionService
          .isCameraPermissionGranted();

      final bool notificationPermission =
      await PermissionService
          .isNotificationPermissionGranted();

      final bool exactAlarmPermission =
      await PermissionService
          .isExactAlarmPermissionGranted();

      final bool activityPermission =
      await PermissionService
          .isActivityRecognitionGranted();

      final bool locationService =
      await FajrTimeService
          .isLocationServiceEnabled();

      final LocationPermission locationStatus =
      await FajrTimeService
          .getLocationPermission();

      final bool locationPermission =
          locationStatus ==
              LocationPermission.whileInUse ||
              locationStatus ==
                  LocationPermission.always;

      final bool savedLocation =
      await StorageService
          .hasSavedLocation();

      final bool qrRegistered =
      await StorageService.hasQrCode();

      final bool alarmEnabled =
      await StorageService
          .isAlarmEnabled();

      if (!mounted) {
        return;
      }

      setState(() {
        _cameraPermission =
            cameraPermission;

        _notificationPermission =
            notificationPermission;

        _exactAlarmPermission =
            exactAlarmPermission;

        _activityPermission =
            activityPermission;

        _locationService =
            locationService;

        _locationPermission =
            locationPermission;

        _savedLocation =
            savedLocation;

        _qrRegistered =
            qrRegistered;

        _alarmEnabled =
            alarmEnabled;

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage =
        'Some checks could not be completed. Press Refresh and try again.';
      });
    }
  }

  Future<void> _performAction(
      Future<void> Function() action,
      ) async {
    if (_isPerformingAction) {
      return;
    }

    setState(() {
      _isPerformingAction = true;
      _errorMessage = null;
    });

    try {
      await action();

      await Future<void>.delayed(
        const Duration(milliseconds: 500),
      );

      await _refreshChecks();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            error.toString().replaceFirst(
              'Exception: ',
              '',
            );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPerformingAction = false;
        });
      }
    }
  }

  Future<void> _requestCamera() async {
    await _performAction(() async {
      await PermissionService
          .requestCameraPermission();
    });
  }

  Future<void> _requestAlarmPermissions() async {
    await _performAction(() async {
      await PermissionService
          .requestAlarmPermissions();
    });
  }

  Future<void> _requestActivityPermission() async {
    await _performAction(() async {
      await PermissionService
          .requestActivityRecognitionPermission();
    });
  }

  Future<void> _prepareLocation() async {
    await _performAction(() async {
      await FajrTimeService
          .refreshAndSaveLocation();
    });
  }

  Future<void> _openLocationSettings() async {
    await _performAction(() async {
      await FajrTimeService
          .openLocationSettings();
    });
  }

  Future<void> _openAppSettings() async {
    await PermissionService.openSettings();
  }

  int get _completedChecks {
    final List<bool> checks = <bool>[
      _cameraPermission,
      _notificationPermission,
      _exactAlarmPermission,
      _activityPermission,
      _locationService,
      _locationPermission,
      _savedLocation,
      _qrRegistered,
      _alarmEnabled,
    ];

    return checks.where(
          (bool value) => value,
    ).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Reliability Check',
        ),
        actions: <Widget>[
          IconButton(
            onPressed: _isLoading
                ? null
                : _refreshChecks,
            tooltip: 'Refresh checks',
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child:
          CircularProgressIndicator(
            color: _gold,
          ),
        )
            : Stack(
          children: <Widget>[
            ListView(
              padding:
              const EdgeInsets.fromLTRB(
                18,
                12,
                18,
                35,
              ),
              children: <Widget>[
                _buildSummaryCard(),

                if (_errorMessage != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding:
                    const EdgeInsets.all(
                      14,
                    ),
                    decoration:
                    BoxDecoration(
                      color: Colors.red
                          .withValues(
                        alpha: 0.14,
                      ),
                      borderRadius:
                      BorderRadius.circular(
                        16,
                      ),
                      border: Border.all(
                        color: Colors.redAccent
                            .withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style:
                      const TextStyle(
                        color:
                        Colors.white,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                _sectionTitle(
                  'Required Permissions',
                ),

                _CheckTile(
                  icon: Icons
                      .camera_alt_outlined,
                  title:
                  'Camera permission',
                  subtitle:
                  'Required to scan the wake-up QR code.',
                  passed:
                  _cameraPermission,
                  actionLabel:
                  'GRANT',
                  onAction:
                  _cameraPermission
                      ? null
                      : _requestCamera,
                ),

                _CheckTile(
                  icon: Icons
                      .notifications_outlined,
                  title:
                  'Notification permission',
                  subtitle:
                  'Allows the alarm notification to appear.',
                  passed:
                  _notificationPermission,
                  actionLabel:
                  'GRANT',
                  onAction:
                  _notificationPermission
                      ? null
                      : _requestAlarmPermissions,
                ),

                _CheckTile(
                  icon:
                  Icons.alarm_rounded,
                  title:
                  'Exact alarm permission',
                  subtitle:
                  'Allows the alarm to ring at the selected time.',
                  passed:
                  _exactAlarmPermission,
                  actionLabel:
                  'ALLOW',
                  onAction:
                  _exactAlarmPermission
                      ? null
                      : _requestAlarmPermissions,
                ),

                _CheckTile(
                  icon: Icons
                      .directions_walk_outlined,
                  title:
                  'Activity recognition',
                  subtitle:
                  'Required only when Strict mode uses step counting.',
                  passed:
                  _activityPermission,
                  actionLabel:
                  'GRANT',
                  onAction:
                  _activityPermission
                      ? null
                      : _requestActivityPermission,
                ),

                const SizedBox(height: 22),

                _sectionTitle(
                  'Location and Automatic Fajr',
                ),

                _CheckTile(
                  icon: Icons
                      .location_on_outlined,
                  title:
                  'Location service',
                  subtitle:
                  'GPS must be enabled to calculate local Fajr time.',
                  passed:
                  _locationService,
                  actionLabel:
                  'TURN ON',
                  onAction:
                  _locationService
                      ? null
                      : _openLocationSettings,
                ),

                _CheckTile(
                  icon: Icons
                      .my_location_rounded,
                  title:
                  'Location permission',
                  subtitle:
                  'Used once to save your area for Fajr calculation.',
                  passed:
                  _locationPermission,
                  actionLabel:
                  'ALLOW',
                  onAction:
                  _locationPermission
                      ? null
                      : _prepareLocation,
                ),

                _CheckTile(
                  icon:
                  Icons.map_outlined,
                  title:
                  'Saved location',
                  subtitle:
                  'A saved location is needed for automatic Fajr mode.',
                  passed:
                  _savedLocation,
                  actionLabel:
                  'SAVE',
                  onAction:
                  _savedLocation
                      ? null
                      : _prepareLocation,
                ),

                const SizedBox(height: 22),

                _sectionTitle(
                  'Alarm Setup',
                ),

                _CheckTile(
                  icon:
                  Icons.qr_code_rounded,
                  title:
                  'Wake-up QR code',
                  subtitle:
                  'Register a QR code in Settings before enabling the alarm.',
                  passed:
                  _qrRegistered,
                  actionLabel:
                  'SETTINGS',
                  onAction:
                  _qrRegistered
                      ? null
                      : () {
                    Navigator.of(
                      context,
                    ).pop();
                  },
                ),

                _CheckTile(
                  icon: Icons
                      .alarm_on_rounded,
                  title:
                  'Daily alarm enabled',
                  subtitle:
                  'Turn on the alarm from the Home screen.',
                  passed:
                  _alarmEnabled,
                  actionLabel:
                  'HOME',
                  onAction:
                  _alarmEnabled
                      ? null
                      : () {
                    Navigator.of(
                      context,
                    ).pop();
                  },
                ),

                const SizedBox(height: 22),

                _sectionTitle(
                  'Phone Reliability',
                ),

                _ManualCheckCard(
                  icon:
                  Icons.battery_saver,
                  title:
                  'Battery usage',
                  instructions:
                  'Open the app battery settings and select “No restrictions” or the closest available option.',
                  buttonLabel:
                  'OPEN APP SETTINGS',
                  onPressed:
                  _openAppSettings,
                ),

                const SizedBox(height: 12),

                _ManualCheckCard(
                  icon:
                  Icons.restart_alt_rounded,
                  title:
                  'Autostart',
                  instructions:
                  'On Xiaomi or Redmi phones, enable Autostart for Fajr QR Alarm when the option is available.',
                  buttonLabel:
                  'OPEN APP SETTINGS',
                  onPressed:
                  _openAppSettings,
                ),

                const SizedBox(height: 12),

                _ManualCheckCard(
                  icon: Icons
                      .volume_up_outlined,
                  title:
                  'Alarm volume',
                  instructions:
                  'Make sure the phone alarm volume is audible before sleeping.',
                  buttonLabel:
                  'CHECK MANUALLY',
                  onPressed: null,
                ),

                const SizedBox(height: 20),

                SizedBox(
                  height: 54,
                  child:
                  FilledButton.icon(
                    onPressed:
                    _refreshChecks,
                    icon: const Icon(
                      Icons.refresh_rounded,
                    ),
                    label: const Text(
                      'REFRESH ALL CHECKS',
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
              ],
            ),

            if (_isPerformingAction)
              Positioned.fill(
                child: Container(
                  color: _navy.withValues(
                    alpha: 0.65,
                  ),
                  alignment:
                  Alignment.center,
                  child:
                  const CircularProgressIndicator(
                    color: _gold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final int completed =
        _completedChecks;

    final bool ready =
        completed == 9;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient:
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF0F766E),
            Color(0xFF0B4D59),
          ],
        ),
        borderRadius:
        BorderRadius.circular(24),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(
                alpha: 0.12,
              ),
            ),
            child: Icon(
              ready
                  ? Icons
                  .verified_rounded
                  : Icons
                  .warning_amber_rounded,
              color: _gold,
              size: 38,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  ready
                      ? 'Alarm is Ready'
                      : 'Setup Needs Attention',
                  style:
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$completed of 9 automatic checks completed',
                  style: TextStyle(
                    color: Colors.white
                        .withValues(
                      alpha: 0.75,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
      String title,
      ) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 3,
        bottom: 8,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: _gold,
          fontWeight: FontWeight.bold,
          fontSize: 14,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.passed,
    required this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool passed;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius:
        BorderRadius.circular(18),
        border: Border.all(
          color: passed
              ? Colors.greenAccent
              .withValues(
            alpha: 0.25,
          )
              : Colors.orangeAccent
              .withValues(
            alpha: 0.25,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: passed
                  ? Colors.green
                  .withValues(
                alpha: 0.18,
              )
                  : Colors.orange
                  .withValues(
                alpha: 0.18,
              ),
            ),
            child: Icon(
              icon,
              color: passed
                  ? Colors.greenAccent
                  : Colors.orangeAccent,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style:
                  const TextStyle(
                    color: Colors.white,
                    fontWeight:
                    FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white
                        .withValues(
                      alpha: 0.58,
                    ),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (passed)
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
            )
          else
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
              ),
            ),
        ],
      ),
    );
  }
}

class _ManualCheckCard extends StatelessWidget {
  const _ManualCheckCard({
    required this.icon,
    required this.title,
    required this.instructions,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String instructions;
  final String buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.07,
        ),
        borderRadius:
        BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                icon,
                color:
                const Color(0xFFD7B56D),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style:
                const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            instructions,
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.65,
              ),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onPressed,
            child: Text(
              buttonLabel,
            ),
          ),
        ],
      ),
    );
  }
}