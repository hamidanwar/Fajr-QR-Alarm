import 'package:flutter/material.dart';

import '../services/alarm_service.dart';

class AwakeConfirmationScreen extends StatefulWidget {
  const AwakeConfirmationScreen({
    super.key,
  });

  @override
  State<AwakeConfirmationScreen> createState() =>
      _AwakeConfirmationScreenState();
}

class _AwakeConfirmationScreenState
    extends State<AwakeConfirmationScreen> {
  bool _isCompleting = false;
  String? _errorMessage;

  Future<void> _confirmAwake() async {
    if (_isCompleting) {
      return;
    }

    setState(() {
      _isCompleting = true;
      _errorMessage = null;
    });

    try {
      await AlarmService.confirmAwake();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isCompleting = false;
        _errorMessage =
        'Could not complete the challenge. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
              padding: const EdgeInsets.all(28),
              child: Column(
                children: <Widget>[
                  const Spacer(),

                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(
                        alpha: 0.10,
                      ),
                      border: Border.all(
                        color: const Color(0xFFD7B56D),
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.wb_twilight_rounded,
                      size: 80,
                      color: Color(0xFFD7B56D),
                    ),
                  ),

                  const SizedBox(height: 36),

                  const Text(
                    'Are You Still Awake?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Text(
                    'Confirm that you are awake to complete today’s Fajr challenge.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: 0.80,
                      ),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),

                  if (_errorMessage != null) ...<Widget>[
                    const SizedBox(height: 20),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const Spacer(),

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton.icon(
                      onPressed: _isCompleting
                          ? null
                          : _confirmAwake,
                      icon: _isCompleting
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                        ),
                      )
                          : const Icon(
                        Icons.check_circle_rounded,
                      ),
                      label: Text(
                        _isCompleting
                            ? 'Completing...'
                            : 'I AM AWAKE',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor:
                        const Color(0xFFD7B56D),
                        foregroundColor:
                        const Color(0xFF071C2C),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}