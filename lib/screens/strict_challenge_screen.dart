import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';

import '../services/alarm_service.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';

class StrictChallengeScreen extends StatefulWidget {
  const StrictChallengeScreen({
    super.key,
  });

  @override
  State<StrictChallengeScreen> createState() =>
      _StrictChallengeScreenState();
}

class _StrictChallengeScreenState
    extends State<StrictChallengeScreen> {
  StreamSubscription<StepCount>? _stepSubscription;
  Timer? _sensorTimer;

  int _targetSteps = 30;
  int? _startingSteps;
  int _completedSteps = 0;

  bool _isLoading = true;
  bool _sensorUnavailable = false;
  bool _isCompleting = false;

  String _message =
      'Preparing the phone’s step sensor...';

  @override
  void initState() {
    super.initState();
    _startChallenge();
  }

  Future<void> _startChallenge() async {
    final int savedTarget =
    await StorageService.getStrictStepTarget();

    final bool permissionGranted =
    await PermissionService
        .requestActivityRecognitionPermission();

    if (!mounted) {
      return;
    }

    setState(() {
      _targetSteps = savedTarget;
    });

    if (!permissionGranted) {
      setState(() {
        _isLoading = false;
        _sensorUnavailable = true;
        _message =
        'Activity permission was not granted.';
      });

      return;
    }

    try {
      _stepSubscription =
          Pedometer.stepCountStream.listen(
            _onStepCount,
            onError: _onStepError,
          );

      _sensorTimer = Timer(
        const Duration(seconds: 15),
            () {
          if (!mounted ||
              _startingSteps != null ||
              _isCompleting) {
            return;
          }

          setState(() {
            _isLoading = false;
            _sensorUnavailable = true;
            _message =
            'No step information was received from this phone.';
          });
        },
      );

      setState(() {
        _isLoading = false;
        _message =
        'Start walking while keeping your phone with you.';
      });
    } catch (_) {
      _showSensorUnavailable();
    }
  }

  void _onStepCount(StepCount event) {
    if (!mounted || _isCompleting) {
      return;
    }

    if (_startingSteps == null) {
      _startingSteps = event.steps;

      setState(() {
        _completedSteps = 0;
        _isLoading = false;
        _message = 'Walk $_targetSteps steps to continue.';
      });

      return;
    }

    int progress =
        event.steps - _startingSteps!;

    if (progress < 0) {
      _startingSteps = event.steps;
      progress = 0;
    }

    setState(() {
      _completedSteps = progress > _targetSteps
          ? _targetSteps
          : progress;

      _message =
      'Keep walking — $_completedSteps of $_targetSteps steps completed.';
    });

    if (_completedSteps >= _targetSteps) {
      unawaited(_finishChallenge());
    }
  }

  void _onStepError(Object error) {
    _showSensorUnavailable();
  }

  void _showSensorUnavailable() {
    if (!mounted) {
      return;
    }

    _sensorTimer?.cancel();

    setState(() {
      _isLoading = false;
      _sensorUnavailable = true;
      _message =
      'The step sensor is unavailable on this phone.';
    });
  }

  Future<void> _finishChallenge() async {
    if (_isCompleting) {
      return;
    }

    setState(() {
      _isCompleting = true;
      _message =
      'Walking challenge completed!';
    });

    _sensorTimer?.cancel();
    await _stepSubscription?.cancel();

    try {
      await AlarmService.completeStrictChallenge();

      if (!mounted) {
        return;
      }

      setState(() {
        _message =
        'Excellent! An awake confirmation will appear in two minutes.';
      });

      await Future<void>.delayed(
        const Duration(seconds: 2),
      );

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
        _message =
        'Could not schedule the confirmation. Try again.';
      });
    }
  }

  Future<void> _useNormalFallback() async {
    if (_isCompleting) {
      return;
    }

    setState(() {
      _isCompleting = true;
      _message =
      'Switching this alarm to the normal challenge...';
    });

    try {
      await AlarmService.completeStrictChallenge();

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
        _message =
        'Could not schedule the confirmation.';
      });
    }
  }

  @override
  void dispose() {
    _sensorTimer?.cancel();
    _stepSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double progress =
    _targetSteps == 0
        ? 0
        : (_completedSteps / _targetSteps)
        .clamp(0.0, 1.0);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xFF071C2C),
                Color(0xFF0B3A46),
                Color(0xFF0F766E),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: 20),

                  const Text(
                    'STRICT MODE',
                    style: TextStyle(
                      color: Color(0xFFD7B56D),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'Walk to Wake Up',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 31,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Spacer(),

                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox.expand(
                          child:
                          CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 14,
                            backgroundColor:
                            Colors.white.withValues(
                              alpha: 0.12,
                            ),
                            color:
                            const Color(0xFFD7B56D),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.directions_walk_rounded,
                              color: Colors.white,
                              size: 55,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$_completedSteps',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 44,
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                            Text(
                              'of $_targetSteps steps',
                              style: TextStyle(
                                color:
                                Colors.white.withValues(
                                  alpha: 0.70,
                                ),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  if (_isLoading)
                    const CircularProgressIndicator(
                      color: Color(0xFFD7B56D),
                    ),

                  const SizedBox(height: 18),

                  Text(
                    _message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: 0.85,
                      ),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 24),

                  if (_sensorUnavailable)
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: _isCompleting
                            ? null
                            : _useNormalFallback,
                        icon: const Icon(
                          Icons.shield_outlined,
                        ),
                        label: const Text(
                          'USE NORMAL MODE THIS TIME',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                          const Color(0xFFD7B56D),
                          side: const BorderSide(
                            color: Color(0xFFD7B56D),
                          ),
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