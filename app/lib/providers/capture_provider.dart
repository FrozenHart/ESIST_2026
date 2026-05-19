import 'package:flutter/material.dart';
import '../models/capture.dart';
import '../services/storage_service.dart';

class CaptureProvider extends ChangeNotifier {
  final StorageService _storage;

  CaptureProvider(this._storage);

  List<Capture> get captures => _storage.getCaptures();
  int get pendingSyncCount => _storage.getPendingSyncCount();
  List<Capture> get todaysCaptures => _storage.getTodaysCaptures();

  List<Capture> getCapturesForAnimal(String animalId) {
    return captures.where((c) => c.animalId == animalId).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<void> saveCapture(Capture capture) async {
    await _storage.saveCapture(capture);
    notifyListeners();
  }

  Future<void> syncAll() async {
    await _storage.syncAllCaptures();
    notifyListeners();
  }
}
