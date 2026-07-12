import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  PermissionService._();

  static Future<void>
  requestAlarmPermissions() async {
    if (!Platform.isAndroid) {
      return;
    }

    if (!await Permission.notification.isGranted) {
      await Permission.notification.request();
    }

    if (!await Permission
        .scheduleExactAlarm.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  static Future<bool>
  requestCameraPermission() async {
    final PermissionStatus status =
    await Permission.camera.request();

    return status.isGranted;
  }

  static Future<bool>
  requestActivityRecognitionPermission() async {
    if (!Platform.isAndroid) {
      return true;
    }

    final PermissionStatus status =
    await Permission.activityRecognition.request();

    return status.isGranted;
  }

  static Future<bool>
  isCameraPermissionGranted() {
    return Permission.camera.isGranted;
  }

  static Future<bool>
  isNotificationPermissionGranted() {
    return Permission.notification.isGranted;
  }

  static Future<bool>
  isExactAlarmPermissionGranted() {
    return Permission.scheduleExactAlarm.isGranted;
  }

  static Future<bool>
  isActivityRecognitionGranted() {
    return Permission.activityRecognition.isGranted;
  }

  static Future<bool>
  openSettings() {
    return openAppSettings();
  }
}