import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Handles the Android permission needed to write inside the public Documents folder.
class StorageAccess {
  static const publicDir = '/storage/emulated/0/Documents/FeesRegistration';

  static Future<int> _sdk() async => (await DeviceInfoPlugin().androidInfo).version.sdkInt;

  static Future<bool> has() async {
    if (!Platform.isAndroid) return false;
    try {
      final sdk = await _sdk();
      return sdk >= 30
          ? await Permission.manageExternalStorage.isGranted
          : await Permission.storage.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> request() async {
    if (!Platform.isAndroid) return false;
    try {
      final sdk = await _sdk();
      final permission = sdk >= 30 ? Permission.manageExternalStorage : Permission.storage;
      final status = await permission.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }
}
