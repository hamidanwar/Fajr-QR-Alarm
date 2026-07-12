import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/alarm_service.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';
import 'awake_confirmation_screen.dart';
import 'strict_challenge_screen.dart';

class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({
    super.key,
    required this.alarmSettings,
  });

  final AlarmSettings alarmSettings;

  @override
  State<AlarmRingingScreen> createState() =>
      _AlarmRingingScreenState();
}

class _AlarmRingingScreenState
    extends State<AlarmRingingScreen> {
  final MobileScannerController _scannerController =
  MobileScannerController(
    formats: <BarcodeFormat>[
      BarcodeFormat.qrCode,
    ],
    detectionSpeed:
    DetectionSpeed.noDuplicates,
  );

  String? _registeredQrCode;

  bool _isPreparing = true;
  bool _cameraGranted = false;
  bool _isProcessing = false;

  String _statusMessage =
      'Preparing the QR scanner...';

  bool get _isAwakeConfirmation =>
      widget.alarmSettings.id ==
          AlarmService.awakeConfirmationAlarmId;

  @override
  void initState() {
    super.initState();

    if (!_isAwakeConfirmation) {
      _prepareScanner();
    }
  }

  Future<void> _prepareScanner() async {
    final String? savedQrCode =
    await StorageService.getQrCode();

    final bool cameraGranted =
    await PermissionService
        .requestCameraPermission();

    if (!mounted) {
      return;
    }

    setState(() {
      _registeredQrCode = savedQrCode;
      _cameraGranted = cameraGranted;
      _isPreparing = false;

      if (savedQrCode == null ||
          savedQrCode.isEmpty) {
        _statusMessage =
        'No registered QR code was found.';
      } else if (!cameraGranted) {
        _statusMessage =
        'Camera permission is required to scan the QR code.';
      } else {
        _statusMessage =
        'Point the camera at your registered QR code.';
      }
    });
  }

  Future<void> _onBarcodeDetected(
      BarcodeCapture capture,
      ) async {
    if (_isProcessing ||
        !_cameraGranted ||
        _registeredQrCode == null ||
        capture.barcodes.isEmpty) {
      return;
    }

    final String? scannedValue =
        capture.barcodes.first.rawValue;

    if (scannedValue == null ||
        scannedValue.isEmpty) {
      return;
    }

    _isProcessing = true;

    if (scannedValue != _registeredQrCode) {
      if (mounted) {
        setState(() {
          _statusMessage =
          'Incorrect QR code. Scan the registered code.';
        });
      }

      await Future<void>.delayed(
        const Duration(seconds: 1),
      );

      _isProcessing = false;
      return;
    }

    await _scannerController.stop();

    try {
      final QrChallengeResult result =
      await AlarmService.handleCorrectQr(
        widget.alarmSettings,
      );

      if (!mounted) {
        return;
      }

      switch (result) {
        case QrChallengeResult.completed:
          Navigator.of(context).pop();

        case QrChallengeResult
            .confirmationScheduled:
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (
                BuildContext dialogContext,
                ) {
              return AlertDialog(
                icon: const Icon(
                  Icons.notifications_active_rounded,
                  size: 42,
                ),
                title: const Text(
                  'QR Accepted',
                ),
                content: const Text(
                  'The alarm has stopped. An awake confirmation will ring in two minutes.',
                  textAlign: TextAlign.center,
                ),
                actionsAlignment:
                MainAxisAlignment.center,
                actions: <Widget>[
                  FilledButton(
                    onPressed: () {
                      Navigator.of(
                        dialogContext,
                      ).pop();
                    },
                    child: const Text('OK'),
                  ),
                ],
              );
            },
          );

          if (mounted) {
            Navigator.of(context).pop();
          }

        case QrChallengeResult
            .strictChallengeRequired:
          await Navigator.of(context)
              .pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) =>
              const StrictChallengeScreen(),
            ),
          );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _statusMessage =
        'Something went wrong. Please scan the QR code again.';
      });

      _isProcessing = false;
      await _scannerController.start();
    }
  }

  Future<void> _openSettings() async {
    await PermissionService.openSettings();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAwakeConfirmation) {
      return const AwakeConfirmationScreen();
    }

    final String alarmTime =
    TimeOfDay.fromDateTime(
      widget.alarmSettings.dateTime,
    ).format(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Color(0xFF071C2C),
                Color(0xFF0B3A46),
                Color(0xFF0F766E),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                22,
                20,
                22,
                28,
              ),
              child: Column(
                children: <Widget>[
                  const Text(
                    'TIME FOR FAJR',
                    style: TextStyle(
                      color: Color(0xFFD7B56D),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.2,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    alarmTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'Prayer is better than sleep',
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: 0.75,
                      ),
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 30),

                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius:
                        BorderRadius.circular(28),
                        border: Border.all(
                          color:
                          const Color(0xFFD7B56D),
                          width: 2,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black
                                .withValues(
                              alpha: 0.35,
                            ),
                            blurRadius: 20,
                            offset:
                            const Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _buildScannerArea(),
                    ),
                  ),

                  const SizedBox(height: 22),

                  AnimatedSwitcher(
                    duration:
                    const Duration(milliseconds: 250),
                    child: Text(
                      _statusMessage,
                      key: ValueKey<String>(
                        _statusMessage,
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(
                          alpha: 0.85,
                        ),
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),

                  if (!_cameraGranted &&
                      !_isPreparing) ...<Widget>[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(
                        Icons.settings,
                      ),
                      label: const Text(
                        'OPEN APP SETTINGS',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                        const Color(0xFFD7B56D),
                        side: const BorderSide(
                          color: Color(0xFFD7B56D),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScannerArea() {
    if (_isPreparing) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFFD7B56D),
        ),
      );
    }

    if (!_cameraGranted ||
        _registeredQrCode == null ||
        _registeredQrCode!.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.qr_code_scanner_rounded,
                color: Color(0xFFD7B56D),
                size: 75,
              ),
              const SizedBox(height: 20),
              Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        MobileScanner(
          controller: _scannerController,
          onDetect: _onBarcodeDetected,
        ),

        Center(
          child: IgnorePointer(
            child: Container(
              width: 225,
              height: 225,
              decoration: BoxDecoration(
                borderRadius:
                BorderRadius.circular(24),
                border: Border.all(
                  color:
                  const Color(0xFFD7B56D),
                  width: 4,
                ),
              ),
            ),
          ),
        ),

        if (_isProcessing)
          Container(
            color: Colors.black.withValues(
              alpha: 0.45,
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFD7B56D),
              ),
            ),
          ),
      ],
    );
  }
}