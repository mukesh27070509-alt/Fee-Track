import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore extends ChangeNotifier {
  SharedPreferences? _prefs;

  ThemeMode themeMode = ThemeMode.system;
  String currency = '₹';
  int cycleMonths = 1;
  bool useAppStorage = false;

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    final t = p.getInt('theme') ?? 0;
    themeMode = ThemeMode.values[t >= 0 && t < ThemeMode.values.length ? t : 0];
    currency = p.getString('currency') ?? '₹';
    cycleMonths = p.getInt('cycle') ?? 1;
    useAppStorage = p.getBool('app_storage') ?? false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    await _prefs?.setInt('theme', m.index);
  }

  Future<void> setCurrency(String c) async {
    currency = c;
    notifyListeners();
    await _prefs?.setString('currency', c);
  }

  Future<void> setCycle(int months) async {
    cycleMonths = months;
    notifyListeners();
    await _prefs?.setInt('cycle', months);
  }

  Future<void> setUseAppStorage(bool v) async {
    useAppStorage = v;
    await _prefs?.setBool('app_storage', v);
  }
}
