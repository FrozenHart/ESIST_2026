import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/theme.dart';
import 'config/api_config.dart';
import 'services/storage_service.dart';
import 'data/local/app_database.dart';
import 'data/migration.dart';
import 'data/remote/api_client.dart';
import 'data/remote/mock_api_client.dart';
import 'data/remote/http_api_client.dart';
import 'data/repositories/user_repository.dart';
import 'data/repositories/farm_repository.dart';
import 'data/repositories/cow_repository.dart';
import 'data/repositories/record_repository.dart';
import 'data/sync/sqflite_local_store.dart';
import 'data/sync/sync_service.dart';
import 'data/seeder.dart';
import 'providers/theme_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/animal_provider.dart';
import 'providers/capture_provider.dart';
import 'providers/farm_provider.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preferences + sync checkpoint.
  final storage = StorageService();
  await storage.init();

  // Local SQLite database (mirrors the cloud schema — README §Local Database).
  final database = await AppDatabase.open();
  // Bring any data saved by the pre-SQLite app into the new tables (runs once).
  await migrateLegacyPrefs(database.db, storage);

  // Seed with realistic data when launched with `--dart-define=seed=true`
  // Runs at most once — guarded by a SharedPreferences flag.
  const seedEnabled = bool.fromEnvironment('seed', defaultValue: false);
  if (seedEnabled) {
    final seeded = storage.prefs.getBool('db_seeded') ?? false;
    if (!seeded) {
      await DatabaseSeeder.seed(database.db, storage);
      await storage.prefs.setBool('db_seeded', true);
    }
  }

  final db = database.db;
  final userRepo = UserRepository(db);
  final farmRepo = FarmRepository(db);
  final cowRepo = CowRepository(db);
  final recordRepo = RecordRepository(db);

  // Backend connection (README §Backend Connection). No server yet → mock cloud.
  final ApiClient apiClient =
      ApiConfig.useMockApi ? MockApiClient() : HttpApiClient(ApiConfig.baseUrl);
  final syncService = SyncService(
    store: SqfliteLocalStore(db),
    api: apiClient,
    checkpoint: storage,
  );

  runApp(PrecisionLivestockApp(
    storage: storage,
    database: database,
    userRepo: userRepo,
    farmRepo: farmRepo,
    cowRepo: cowRepo,
    recordRepo: recordRepo,
    syncService: syncService,
  ));
}

class PrecisionLivestockApp extends StatelessWidget {
  final StorageService storage;
  final AppDatabase database;
  final UserRepository userRepo;
  final FarmRepository farmRepo;
  final CowRepository cowRepo;
  final RecordRepository recordRepo;
  final SyncService syncService;

  const PrecisionLivestockApp({
    super.key,
    required this.storage,
    required this.database,
    required this.userRepo,
    required this.farmRepo,
    required this.cowRepo,
    required this.recordRepo,
    required this.syncService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<AppDatabase>.value(value: database),
        ChangeNotifierProvider(create: (_) => ThemeProvider(storage)),
        ChangeNotifierProvider(create: (_) => AuthProvider(userRepo, storage)),
        ChangeNotifierProvider(create: (_) => AnimalProvider(cowRepo)),
        ChangeNotifierProvider(create: (_) => CaptureProvider(recordRepo, syncService)),
        // Farms depend on who is logged in — reload when the session changes.
        ChangeNotifierProxyProvider<AuthProvider, FarmProvider>(
          create: (_) => FarmProvider(farmRepo),
          update: (_, auth, previous) =>
              (previous ?? FarmProvider(farmRepo))..bindUser(auth.currentUser),
        ),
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
