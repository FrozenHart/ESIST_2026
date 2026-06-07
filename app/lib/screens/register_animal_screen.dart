import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../config/constants.dart';
import '../models/animal.dart';
import '../models/location.dart';
import '../providers/animal_provider.dart';
import '../providers/farm_provider.dart';

class RegisterAnimalScreen extends StatefulWidget {
  const RegisterAnimalScreen({super.key});
  @override
  State<RegisterAnimalScreen> createState() => _RegisterAnimalScreenState();
}

class _RegisterAnimalScreenState extends State<RegisterAnimalScreen> {
  String _purpose = '';
  String _gender = '';
  String _breed = '';
  String _location = '';
  final _newLocController = TextEditingController();

  @override
  void dispose() {
    _newLocController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Default to the user's first farm (locations come from FarmProvider / SQLite).
    final locations = context.read<FarmProvider>().locations;
    if (locations.isNotEmpty && _location.isEmpty) {
      _location = locations.first.name;
    }
  }

  Future<void> _addLocation() async {
    final name = _newLocController.text.trim();
    if (name.isEmpty) return;
    await context.read<FarmProvider>().addLocation(name);
    if (!mounted) return;
    _newLocController.clear();
    // Auto-select the newly created location
    final locations = context.read<FarmProvider>().locations;
    if (locations.isNotEmpty) {
      setState(() => _location = locations.first.name);
    }
  }

  void _handleSave() {
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    if (_purpose.isEmpty || _gender.isEmpty || _breed.isEmpty || _location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, preencha todos os campos.'), behavior: SnackBarBehavior.floating));
      return;
    }
    // Link the cow to its farm (cow.farm_uuid) by the selected location name.
    final farms = context.read<FarmProvider>().locations;
    FarmLocation? farm;
    for (final f in farms) {
      if (f.name == _location) {
        farm = f;
        break;
      }
    }
    final animal = Animal(
      id: animalId,
      purpose: _purpose,
      gender: _gender,
      breed: _breed,
      location: _location,
      farmUuid: farm?.id,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    context.read<AnimalProvider>().saveAnimal(animal);
    Navigator.of(context).pushReplacementNamed('/capture', arguments: animalId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final locations = context.watch<FarmProvider>().locations;

    return Scaffold(
      body: Column(
        children: [
          _header(isDark),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Column(children: [
                    Text('ID DO ANIMAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                    Text(animalId, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                  ])),
                  const SizedBox(height: 24),
                  _label('Objetivo', isDark),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _selCard('Leite', _purpose == 'milk', isDark, isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, () => setState(() => _purpose = 'milk'))),
                    const SizedBox(width: 12),
                    Expanded(child: _selCard('Carne', _purpose == 'meat', isDark, isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, () => setState(() => _purpose = 'meat'))),
                  ]),
                  const SizedBox(height: 20),
                  _label('Género', isDark),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _selCard('Fêmea', _gender == 'fêmea', isDark, isDark ? AppTheme.green400 : AppTheme.green500, () => setState(() => _gender = 'fêmea'))),
                    const SizedBox(width: 12),
                    Expanded(child: _selCard('Macho', _gender == 'macho', isDark, isDark ? AppTheme.green400 : AppTheme.green500, () => setState(() => _gender = 'macho'))),
                  ]),
                  const SizedBox(height: 20),
                  _label('Raça', isDark),
                  const SizedBox(height: 8),
                  _dropdown(isDark, Icons.label, _breed, portugueseBreeds.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(), (v) => setState(() => _breed = v ?? ''), 'Selecione a raça...'),
                  const SizedBox(height: 20),
                  _label('Local de Pasto', isDark),
                  const SizedBox(height: 8),
                  if (locations.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 4),
                      ),
                      child: Column(
                        children: [
                          Text('Nenhum local disponível. Crie um novo:', style: TextStyle(fontSize: 14, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _newLocController,
                            decoration: InputDecoration(
                              hintText: 'Nome do local',
                              prefixIcon: Icon(Icons.location_on, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
                            ),
                            style: TextStyle(color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _addLocation,
                              icon: const Icon(Icons.add_location),
                              label: const Text('Criar Local'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                backgroundColor: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary,
                                foregroundColor: isDark ? const Color(0xFF09090B) : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    _dropdown(isDark, Icons.location_on, _location, locations.map((l) => DropdownMenuItem(value: l.name, child: Text(l.name))).toList(), (v) => setState(() => _location = v ?? ''), null),
                  const SizedBox(height: 32),
                  _saveBtn(isDark),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        GestureDetector(onTap: () => Navigator.of(context).pop(), child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
        const SizedBox(width: 12),
        Text('Registar Novo Animal', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
      ]))),
    );
  }

  Widget _label(String t, bool isDark) => Text(t, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFFD4D4D8) : const Color(0xFF374151)));

  Widget _selCard(String label, bool sel, bool isDark, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: sel ? accent.withValues(alpha: 0.2) : (isDark ? AppTheme.darkSurface : AppTheme.lightSurface),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? accent : (isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder), width: 4),
        ),
        child: Center(child: Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: sel ? accent : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)))),
      ),
    );
  }

  Widget _dropdown(bool isDark, IconData icon, String value, List<DropdownMenuItem<String>> items, ValueChanged<String?> onChanged, String? hint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 4)),
      child: Row(children: [
        Icon(icon, size: 24, color: isDark ? const Color(0xFF71717A) : const Color(0xFF9CA3AF)),
        const SizedBox(width: 12),
        Expanded(child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value.isEmpty ? null : value,
            hint: Text(hint ?? 'Selecione...', style: TextStyle(color: isDark ? const Color(0xFF71717A) : const Color(0xFF9CA3AF))),
            isExpanded: true,
            dropdownColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
            items: items, onChanged: onChanged,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        )),
      ]),
    );
  }

  Widget _saveBtn(bool isDark) {
    final enabled = _purpose.isNotEmpty && _gender.isNotEmpty && _breed.isNotEmpty && _location.isNotEmpty;
    return GestureDetector(
      onTap: enabled ? _handleSave : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.5,
        child: Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 24),
          decoration: BoxDecoration(
            gradient: isDark ? const LinearGradient(colors: [AppTheme.darkPrimary, AppTheme.darkPrimaryDark]) : null,
            color: isDark ? null : AppTheme.lightPrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFFFDE047) : AppTheme.lightPrimaryDark, width: 4),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.save, size: 28, color: isDark ? const Color(0xFF09090B) : Colors.white),
            const SizedBox(width: 12),
            Text('Guardar e Continuar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFF09090B) : Colors.white)),
          ]),
        ),
      ),
    );
  }
}
