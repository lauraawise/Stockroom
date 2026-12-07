import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola preferensi tema (Terang, Gelap, Sistem) dan URL server API.
class AppPreferencesController extends ChangeNotifier {
  static const _themeKey = 'stockroom_theme_mode';
  static const _apiUrlKey = 'stockroom_api_url';

  ThemeMode _themeMode = ThemeMode.light;
  String? _savedApiUrl;

  ThemeMode get themeMode => _themeMode;
  String? get savedApiUrl => _savedApiUrl;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 2));
      final themeIndex = prefs.getInt(_themeKey);
      if (themeIndex != null && themeIndex >= 0 && themeIndex < ThemeMode.values.length) {
        _themeMode = ThemeMode.values[themeIndex];
      }
      _savedApiUrl = prefs.getString(_apiUrlKey);
      notifyListeners();
    } catch (_) {
      // Abaikan kegagalan platform channel saat unit test.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_themeKey, mode.index);
    } catch (_) {}
  }

  Future<void> saveApiUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    _savedApiUrl = cleaned;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_apiUrlKey, cleaned);
    } catch (_) {}
  }
}
