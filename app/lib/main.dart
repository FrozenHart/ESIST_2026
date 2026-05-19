import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/theme.dart';
import 'services/storage_service.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/animal_provider.dart';
import 'providers/capture_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/animal_identification_screen.dart';
import 'screens/camera_capture_screen.dart';
import 'screens/landmark_review_screen.dart';
import 'screens/register_animal_screen.dart';
import 'screens/animal_list_screen.dart';
import 'screens/animal_profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  await storage.init();
  runApp(PrecisionLivestockApp(storage: storage));
}

class PrecisionLivestockApp extends StatelessWidget {
  final StorageService storage;
  const PrecisionLivestockApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        ChangeNotifierProvider(create: (_) => ThemeProvider(storage)),
        ChangeNotifierProvider(create: (_) => AuthProvider(storage)),
        ChangeNotifierProvider(create: (_) => AnimalProvider(storage)),
        ChangeNotifierProvider(create: (_) => CaptureProvider(storage)),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Pecuária Precisão',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: themeProvider.themeMode,
            initialRoute: context.read<AuthProvider>().isLoggedIn ? '/' : '/auth',
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/auth':
                  return MaterialPageRoute(builder: (_) => const AuthScreen());
                case '/':
                  return MaterialPageRoute(builder: (_) => const _ProtectedRoute(child: DashboardScreen()));
                case '/identify':
                  return MaterialPageRoute(builder: (_) => const _ProtectedRoute(child: AnimalIdentificationScreen()));
                case '/register':
                  return MaterialPageRoute(builder: (_) => _ProtectedRoute(child: const RegisterAnimalScreen()), settings: settings);
                case '/capture':
                  return MaterialPageRoute(builder: (_) => _ProtectedRoute(child: const CameraCaptureScreen()), settings: settings);
                case '/review':
                  return MaterialPageRoute(builder: (_) => _ProtectedRoute(child: const LandmarkReviewScreen()), settings: settings);
                case '/animals':
                  return MaterialPageRoute(builder: (_) => const _ProtectedRoute(child: AnimalListScreen()));
                case '/animal':
                  return MaterialPageRoute(builder: (_) => _ProtectedRoute(child: const AnimalProfileScreen()), settings: settings);
                case '/settings':
                  return MaterialPageRoute(builder: (_) => const _ProtectedRoute(child: SettingsScreen()));
                case '/profile':
                  return MaterialPageRoute(builder: (_) => const _ProtectedRoute(child: ProfileScreen()));
                default:
                  return MaterialPageRoute(builder: (_) => const AuthScreen());
              }
            },
          );
        },
      ),
    );
  }
}

class _ProtectedRoute extends StatelessWidget {
  final Widget child;
  const _ProtectedRoute({required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushNamedAndRemoveUntil('/auth', (_) => false);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return child;
  }
}
