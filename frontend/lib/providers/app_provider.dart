import 'package:flutter/material.dart';
import '../core/api_service.dart';

class AppProvider extends ChangeNotifier {
  Map<String, dynamic>? user;
  bool isLoading = true;
  bool isAuthenticated = false;
  bool isUnlocked = false;
  ThemeMode themeMode = ThemeMode.light;

  Future<void> init() async {
    final token = await ApiService.getToken();
    if (token != null) {
      try {
        final data = await ApiService.get('/auth/me');
        user = data['user'];
        isAuthenticated = true;
        _applyTheme(user?['themeMode']);
      } catch (_) {
        await ApiService.clearToken();
        isAuthenticated = false;
      }
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final data = await ApiService.post('/auth/login', {'email': email, 'password': password});
    await ApiService.saveToken(data['token']);
    user = data['user'];
    isAuthenticated = true;
    isUnlocked = true;
    _applyTheme(user?['themeMode']);
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    final data = await ApiService.post('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    });
    await ApiService.saveToken(data['token']);
    user = data['user'];
    isAuthenticated = true;
    isUnlocked = true;
    _applyTheme(user?['themeMode']);
    notifyListeners();
  }

  void unlockApp() {
    isUnlocked = true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    final next = themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    themeMode = next;
    notifyListeners();
    if (isAuthenticated) {
      try {
        await ApiService.put('/user/profile', {
          'themeMode': next == ThemeMode.dark ? 'dark' : 'light',
        });
      } catch (_) {}
    }
  }

  Future<void> logout() async {
    await ApiService.clearToken();
    user = null;
    isAuthenticated = false;
    isUnlocked = false;
    notifyListeners();
  }

  void _applyTheme(String? mode) {
    if (mode == 'dark') {
      themeMode = ThemeMode.dark;
    } else if (mode == 'light') {
      themeMode = ThemeMode.light;
    }
  }
}