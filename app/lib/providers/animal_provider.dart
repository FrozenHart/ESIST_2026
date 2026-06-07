import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../data/repositories/cow_repository.dart';

/// Exposes cows (animals) to the UI. The README requires the UI to read from
/// local storage, so this provider keeps an in-memory cache loaded from the
/// [CowRepository] (SQLite) and refreshes it on every write.
class AnimalProvider extends ChangeNotifier {
  final CowRepository _cows;
  List<Animal> _animals = [];

  AnimalProvider(this._cows) {
    load();
  }

  List<Animal> get animals => List.unmodifiable(_animals);

  Animal? getAnimalById(String id) {
    for (final a in _animals) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> load() async {
    _animals = await _cows.getAllCows();
    notifyListeners();
  }

  Future<void> saveAnimal(Animal animal) async {
    await _cows.saveCow(animal);
    await load();
  }
}
