import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../services/storage_service.dart';

class AnimalProvider extends ChangeNotifier {
  final StorageService _storage;

  AnimalProvider(this._storage);

  List<Animal> get animals => _storage.getAnimals();

  Animal? getAnimalById(String id) => _storage.getAnimalById(id);

  Future<void> saveAnimal(Animal animal) async {
    await _storage.saveAnimal(animal);
    notifyListeners();
  }
}
