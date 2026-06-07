import 'dart:math';
import 'package:flutter/material.dart';
import '../models/location.dart';
import '../models/user.dart';
import '../data/repositories/farm_repository.dart';

/// Exposes the current user's farms ("locais de exploração") and access codes to
/// the UI, backed by the [FarmRepository] (SQLite). Bound to the auth session via
/// [bindUser] so the list reloads automatically on login/logout.
class FarmProvider extends ChangeNotifier {
  final FarmRepository _farms;
  AppUser? _user;
  List<FarmLocation> _locations = [];

  FarmProvider(this._farms);

  List<FarmLocation> get locations => List.unmodifiable(_locations);

  /// Called by the auth proxy whenever the session changes.
  void bindUser(AppUser? user) {
    if (user?.id == _user?.id) return;
    _user = user;
    load();
  }

  Future<void> load() async {
    final user = _user;
    _locations = user == null ? [] : await _farms.getFarmsForUser(user);
    notifyListeners();
  }

  Future<void> addLocation(String name) async {
    final user = _user;
    if (user == null) return;
    await _farms.saveFarm(FarmLocation(
      id: 'loc-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      criadorId: user.id,
      accessCode: _generateAccessCode(),
    ));
    await load();
  }

  Future<void> renameLocation(FarmLocation loc, String name) async {
    await _farms.saveFarm(loc.copyWith(name: name));
    await load();
  }

  Future<void> deleteLocation(String id) async {
    await _farms.deleteFarm(id);
    await load();
  }

  /// Adds the current técnico to a farm by its access code. Returns false if the
  /// code matches no farm.
  Future<bool> addAccessByCode(String code) async {
    final user = _user;
    if (user == null) return false;
    final farm = await _farms.findByAccessCode(code);
    if (farm == null) return false;
    await _farms.grantAccess(farm.id, user.id);
    await load();
    return true;
  }

  String _generateAccessCode() => Random()
      .nextInt(1000000)
      .toRadixString(36)
      .toUpperCase()
      .padLeft(6, '0')
      .substring(0, 6);
}
