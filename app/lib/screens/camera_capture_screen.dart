import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/theme.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _useLaser = true;

  void _handleCapture() async {
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file != null && mounted) {
      Navigator.of(context).pushNamed('/review', arguments: {'animalId': animalId, 'imageData': file.path});
    }
  }

  void _handleGallery() async {
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null && mounted) {
      Navigator.of(context).pushNamed('/review', arguments: {'animalId': animalId, 'imageData': file.path});
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animalId = ModalRoute.of(context)!.settings.arguments as String;

    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.arrow_back, size: 28, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                      ),
                    ),
                    Expanded(
                      child: Column(children: [
                        Text('ID do Animal', style: TextStyle(fontSize: 14, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                        Text(animalId, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                      ]),
                    ),
                    const SizedBox(width: 52),
                  ],
                ),
              ),
            ),
          ),

          // Camera preview (demo image)
          Expanded(
            child: Container(
              color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
              child: Center(
                child: Icon(Icons.camera_alt_outlined, size: 80, color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder),
              ),
            ),
          ),

          // Bottom buttons
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              border: Border(top: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 4)),
            ),
            padding: const EdgeInsets.all(16),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  // Scale selector
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _useLaser = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _useLaser ? (isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary) : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.center_focus_strong, size: 20, color: _useLaser ? (isDark ? const Color(0xFF09090B) : Colors.white) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                                  const SizedBox(width: 8),
                                  Text('Lasers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _useLaser ? (isDark ? const Color(0xFF09090B) : Colors.white) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _useLaser = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: !_useLaser ? (isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary) : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.straighten, size: 20, color: !_useLaser ? (isDark ? const Color(0xFF09090B) : Colors.white) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                                  const SizedBox(width: 8),
                                  Text('Régua', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: !_useLaser ? (isDark ? const Color(0xFF09090B) : Colors.white) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary))),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _handleCapture,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      decoration: BoxDecoration(
                        gradient: isDark ? const LinearGradient(colors: [AppTheme.darkPrimary, AppTheme.darkPrimaryDark]) : null,
                        color: isDark ? null : AppTheme.lightPrimary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? const Color(0xFFFDE047) : AppTheme.lightPrimaryDark, width: 4),
                        boxShadow: [BoxShadow(color: (isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary).withValues(alpha: 0.3), blurRadius: 20)],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.circle, size: 48, color: isDark ? const Color(0xFF09090B) : Colors.white),
                          const SizedBox(width: 16),
                          Text('Capturar Foto', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFF09090B) : Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _handleGallery,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppTheme.green400 : AppTheme.green500, width: 4),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image, size: 36, color: isDark ? AppTheme.green400 : AppTheme.green500),
                          const SizedBox(width: 16),
                          Text('Importar da Galeria', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
