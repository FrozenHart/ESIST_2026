import 'package:flutter/material.dart';
import '../models/user.dart';
import '../data/repositories/user_repository.dart';
import '../services/storage_service.dart';

/// Authentication. Credentials live in the SQLite `users` table (via
/// [UserRepository]); the active session is cached in preferences so the app
/// knows on startup whether someone is logged in.
class AuthProvider extends ChangeNotifier {
  final UserRepository _users;
  final StorageService _storage;
  AppUser? _currentUser;

  AuthProvider(this._users, this._storage) {
    _currentUser = _storage.getCurrentUser();
  }

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<String?> login(String email, String password) async {
    final user = await _users.findByCredentials(email, password);
    if (user == null) return 'Credenciais inválidas.';
    _currentUser = user;
    await _storage.setCurrentUser(user);
    notifyListeners();
    return null;
  }

  Future<String?> register(String email, String password, String role) async {
    if (await _users.existsByEmail(email)) {
      return 'E-mail já registado.';
    }
    final created = await _users.createUser(AppUser(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      password: password,
      role: role,
    ));
    _currentUser = created;
    await _storage.setCurrentUser(created);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _currentUser = null;
    await _storage.setCurrentUser(null);
    notifyListeners();
  }
}
