import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/animal.dart';
import '../models/capture.dart';
import '../models/location.dart';

class StorageService {
  static const String _capturesKey = 'precision_livestock_captures';
  static const String _animalsKey = 'precision_livestock_animals';
  static const String _themeKey = 'precision_livestock_theme';
  static const String _usersKey = 'precision_livestock_users';
  static const String _locationsKey = 'precision_livestock_locations';
  static const String _accessKey = 'precision_livestock_access';
  static const String _authKey = 'precision_livestock_current_user';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Theme ──
  String getTheme() => _prefs.getString(_themeKey) ?? 'dark';

  Future<void> setTheme(String theme) async {
    await _prefs.setString(_themeKey, theme);
  }

  // ── Users ──
  List<AppUser> getUsers() {
    final data = _prefs.getString(_usersKey);
    if (data == null) return [];
    final list = jsonDecode(data) as List;
    return list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveUser(AppUser user) async {
    final users = getUsers();
    users.add(user);
    await _prefs.setString(_usersKey, jsonEncode(users.map((u) => u.toJson()).toList()));
  }

  AppUser? getCurrentUser() {
    final data = _prefs.getString(_authKey);
    if (data == null) return null;
    return AppUser.fromJson(jsonDecode(data) as Map<String, dynamic>);
  }

  Future<void> setCurrentUser(AppUser? user) async {
    if (user != null) {
      await _prefs.setString(_authKey, jsonEncode(user.toJson()));
    } else {
      await _prefs.remove(_authKey);
    }
  }

  // ── Locations ──
  List<FarmLocation> getLocations() {
    final data = _prefs.getString(_locationsKey);
    if (data == null) return [];
    final list = jsonDecode(data) as List;
    return list.map((e) => FarmLocation.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveLocation(FarmLocation loc) async {
    final locs = getLocations();
    final index = locs.indexWhere((l) => l.id == loc.id);
    if (index >= 0) {
      locs[index] = loc;
    } else {
      locs.add(loc);
    }
    await _prefs.setString(_locationsKey, jsonEncode(locs.map((l) => l.toJson()).toList()));
  }

  Future<void> deleteLocation(String id) async {
    final locs = getLocations().where((l) => l.id != id).toList();
    await _prefs.setString(_locationsKey, jsonEncode(locs.map((l) => l.toJson()).toList()));
  }

  List<Map<String, String>> getAccessList() {
    final data = _prefs.getString(_accessKey);
    if (data == null) return [];
    final list = jsonDecode(data) as List;
    return list.map((e) => Map<String, String>.from(e as Map)).toList();
  }

  Future<void> addAccess(String tecnicoId, String locationId) async {
    final access = getAccessList();
    if (!access.any((a) => a['tecnicoId'] == tecnicoId && a['locationId'] == locationId)) {
      access.add({'tecnicoId': tecnicoId, 'locationId': locationId});
      await _prefs.setString(_accessKey, jsonEncode(access));
    }
  }

  List<FarmLocation> getUserLocations(AppUser user) {
    final allLocs = getLocations();
    if (user.role == 'criador') {
      return allLocs.where((l) => l.criadorId == user.id).toList();
    } else {
      final accessIds = getAccessList()
          .where((a) => a['tecnicoId'] == user.id)
          .map((a) => a['locationId'])
          .toList();
      return allLocs.where((l) => accessIds.contains(l.id)).toList();
    }
  }

  // ── Animals ──
  List<Animal> getAnimals() {
    try {
      final data = _prefs.getString(_animalsKey);
      if (data == null) return [];
      final list = jsonDecode(data) as List;
      return list.map((e) => Animal.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  Animal? getAnimalById(String id) {
    final animals = getAnimals();
    try {
      return animals.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAnimal(Animal animal) async {
    try {
      final animals = getAnimals();
      final index = animals.indexWhere((a) => a.id == animal.id);
      if (index >= 0) {
        animals[index] = animal;
      } else {
        animals.add(animal);
      }
      await _prefs.setString(_animalsKey, jsonEncode(animals.map((a) => a.toJson()).toList()));
    } catch (e) {
      // ignore
    }
  }

  // ── Captures ──
  List<Capture> getCaptures() {
    try {
      final data = _prefs.getString(_capturesKey);
      if (data == null) return [];
      final list = jsonDecode(data) as List;
      return list.map((e) => Capture.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> saveCapture(Capture capture) async {
    try {
      final captures = getCaptures();
      captures.add(capture);
      await _prefs.setString(_capturesKey, jsonEncode(captures.map((c) => c.toJson()).toList()));
    } catch (e) {
      // ignore
    }
  }

  int getPendingSyncCount() {
    return getCaptures().where((c) => !c.synced).length;
  }

  List<Capture> getTodaysCaptures() {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day).millisecondsSinceEpoch;
    return getCaptures().where((c) => c.timestamp >= startOfDay).toList();
  }

  Future<void> syncAllCaptures() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    final captures = getCaptures().map((c) => c.copyWith(synced: true)).toList();
    await _prefs.setString(_capturesKey, jsonEncode(captures.map((c) => c.toJson()).toList()));
  }

  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
