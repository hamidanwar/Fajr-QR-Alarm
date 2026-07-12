import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';

import 'screens/alarm_ringing_screen.dart';
import 'screens/home_screen.dart';
import 'services/alarm_recovery_service.dart';
import 'services/alarm_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Alarm.init();

  await AlarmRecoveryService.recoverOnLaunch();

  runApp(
    const FajrQrAlarmApp(),
  );
}

class FajrQrAlarmApp extends StatefulWidget {
  const FajrQrAlarmApp({
    super.key,
  });

  @override
  State<FajrQrAlarmApp> createState() =>
      _FajrQrAlarmAppState();
}

class _FajrQrAlarmAppState
    extends State<FajrQrAlarmApp> {
  final GlobalKey<NavigatorState> _navigatorKey =
  GlobalKey<NavigatorState>();

  StreamSubscription<AlarmSet>? _ringSubscription;

  bool _alarmScreenIsOpen = false;

  @override
  void initState() {
    super.initState();

    _ringSubscription =
        Alarm.ringing.listen(
          _onRingingAlarmsChanged,
        );
  }

  Future<void> _onRingingAlarmsChanged(
      AlarmSet alarmSet,
      ) async {
    if (alarmSet.alarms.isEmpty ||
        _alarmScreenIsOpen) {
      return;
    }

    final AlarmSettings ringingAlarm =
        alarmSet.alarms.first;

    await AlarmService.registerRingingAlarm(
      ringingAlarm,
    );

    _alarmScreenIsOpen = true;

    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    final NavigatorState? navigator =
        _navigatorKey.currentState;

    if (navigator != null) {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              AlarmRingingScreen(
                alarmSettings: ringingAlarm,
              ),
        ),
      );
    }

    _alarmScreenIsOpen = false;
  }

  @override
  void dispose() {
    _ringSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Fajr QR Alarm',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor:
        const Color(0xFF071C2C),
        colorScheme: ColorScheme.fromSeed(
          seedColor:
          const Color(0xFF0F766E),
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}