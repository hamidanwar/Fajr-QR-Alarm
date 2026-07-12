import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/permission_service.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    super.key,
  });

  @override
  State<QrScannerScreen> createState() =>
      _QrScannerScreenState();
}

class _QrScannerScreenState
    extends State<QrScannerScreen> {
  final MobileScannerController _controller =
  MobileScannerController(
    formats: <BarcodeFormat>[
      BarcodeFormat.qrCode,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _isLoading = true;
  bool _cameraGranted = false;
  bool _isProcessing = false;

  String _message =
      'Preparing the QR scanner...';

  @override
  void initState() {
    super.initState();
    _prepareCamera();
  }

  Future<void> _prepareCamera() async {
    final bool granted =
    await PermissionService
        .requestCameraPermission();

    if (!mounted) {
      return;
    }

    setState(() {
      _cameraGranted = granted;
      _isLoading = false;

      _message = granted
          ? 'Point the camera at the QR code you want to register.'
          : 'Camera permission is required.';
    });
  }

  Future<void> _onDetect(
      BarcodeCapture capture,
      ) async {
    if (_isProcessing ||
        capture.barcodes.isEmpty) {
      return;
    }

    final String? value =
        capture.barcodes.first.rawValue;

    if (value == null || value.trim().isEmpty) {
      return;
    }

    _isProcessing = true;

    await _controller.stop();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop(
      value.trim(),
    );
  }

  Future<void> _openSettings() async {
    await PermissionService.openSettings();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
      const Color(0xFF071C2C),
      appBar: AppBar(
        backgroundColor:
        const Color(0xFF071C2C),
        foregroundColor: Colors.white,
        title: const Text(
          'Register Wake-up QR',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            20,
            14,
            20,
            24,
          ),
          child: Column(
            children: <Widget>[
              Text(
                'This QR code will be required whenever your alarm rings.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(
                    alpha: 0.70,
                  ),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 22),

              Expanded(
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius:
                    BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(
                        0xFFD7B56D,
                      ),
                      width: 2,
                    ),
                  ),
                  child: _buildScanner(),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                _message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),

              if (!_cameraGranted &&
                  !_isLoading) ...<Widget>[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _openSettings,
                  icon: const Icon(
                    Icons.settings_rounded,
                  ),
                  label: const Text(
                    'OPEN APP SETTINGS',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanner() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFFD7B56D),
        ),
      );
    }

    if (!_cameraGranted) {
      return const Center(
        child: Icon(
          Icons.no_photography_outlined,
          color: Color(0xFFD7B56D),
          size: 80,
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
        ),

        Center(
          child: IgnorePointer(
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                borderRadius:
                BorderRadius.circular(25),
                border: Border.all(
                  color: const Color(
                    0xFFD7B56D,
                  ),
                  width: 4,
                ),
              ),
            ),
          ),
        ),

        if (_isProcessing)
          Container(
            color: Colors.black.withValues(
              alpha: 0.50,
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