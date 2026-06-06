import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class ThemeProvider extends ChangeNotifier {
  final StorageService _storage;
  late bool _isDark;

  ThemeProvider(this._storage) {
    _isDark = _storage.getTheme() == 'dark';
  }

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    await _storage.setTheme(_isDark ? 'dark' : 'light');
    notifyListeners();
  }
}
