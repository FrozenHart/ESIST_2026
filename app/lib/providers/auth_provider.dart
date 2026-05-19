import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final StorageService _storage;
  AppUser? _currentUser;

  AuthProvider(this._storage) {
    _currentUser = _storage.getCurrentUser();
  }

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<String?> login(String email, String password) async {
    final users = _storage.getUsers();
    final user = users.where((u) => u.email == email && u.password == password).firstOrNull;
    if (user != null) {
      _currentUser = user;
      await _storage.setCurrentUser(user);
      notifyListeners();
      return null;
    }
    return 'Credenciais inválidas.';
  }

  Future<String?> register(String email, String password, String role) async {
    final users = _storage.getUsers();
    if (users.any((u) => u.email == email)) {
      return 'E-mail já registado.';
    }
    final newUser = AppUser(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      password: password,
      role: role,
    );
    await _storage.saveUser(newUser);
    _currentUser = newUser;
    await _storage.setCurrentUser(newUser);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _currentUser = null;
    await _storage.setCurrentUser(null);
    notifyListeners();
  }
}
