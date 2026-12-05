import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'blocs/garage/garage_bloc.dart';
import 'blocs/garage/garage_event.dart';
import 'blocs/history/history_bloc.dart';
import 'blocs/history/history_event.dart';
import 'blocs/profile/profile_bloc.dart';
import 'blocs/profile/profile_event.dart';
import 'blocs/reminders/reminders_bloc.dart';
import 'blocs/reminders/reminders_event.dart';
import 'core/auth/auth_scope.dart';
import 'core/config/app_config.dart';
import 'core/routes/app_routes.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crashlytics_service.dart';
import 'core/services/firestore_rest_client.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/firebase_auth_rest_repository.dart';
import 'data/repositories/firestore_maintenance_repository.dart';
import 'data/repositories/firestore_reminders_repository.dart';
import 'data/repositories/firestore_settings_repository.dart';
import 'data/repositories/firestore_vehicles_repository.dart';
import 'data/repositories/maintenance_repository.dart';
import 'data/repositories/reminders_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/storage_repository.dart';
import 'data/repositories/vehicles_repository.dart';

Future<void> main(List<String> args) async {
  await runAutoLogApp(args);
}

/// Ініціалізує конфігурацію середовища та запускає застосунок AutoLog.
Future<void> runAutoLogApp(
  List<String> args, {
  String defaultEnv = 'dev',
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.configure(defaultEnv: defaultEnv);

  if (AppConfig.enableLogging) {
    debugPrint(
      '[AppConfig] env=${AppConfig.appEnv}, '
      'name=${AppConfig.appName}, '
      'apiBaseUrl=${AppConfig.apiBaseUrl}, '
      'banner=${AppConfig.showEnvBanner}',
    );
  }

  CrashlyticsService.instance.initialize();

  final AuthRepository authRepository = FirebaseAuthRestRepository();
  await authRepository.initialize();

  final authController = AuthController(repository: authRepository);

  if (authRepository.isAuthenticated && authRepository.currentUser != null) {
    final user = authRepository.currentUser!;
    await AnalyticsService.instance.recordAudienceLogin(
      userId: user.uid,
      email: user.email,
      displayName: user.displayName,
      method: 'saved_session',
    );
  }

  await AnalyticsService.instance.logEvent(
    name: 'app_open',
    parameters: {
      'platform': 'linux',
      'is_authenticated': authRepository.isAuthenticated,
      if (authRepository.currentUser != null) ...{
        'user_id': authRepository.currentUser!.uid,
        'email': authRepository.currentUser!.email,
      },
    },
  );

  const envRoute = String.fromEnvironment('route');
  String? cliRoute;
  for (int i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg.startsWith('--route=')) {
      cliRoute = arg.substring('--route='.length);
    } else if (arg == '--route' && i + 1 < args.length) {
      cliRoute = args[i + 1];
    } else if (arg.startsWith('/')) {
      cliRoute = arg;
    }
  }

  final platformRoute =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final effectivePlatformRoute =
      (platformRoute != '/' && platformRoute.isNotEmpty) ? platformRoute : null;

  // Якщо користувач уже увійшов — відкриваємо home, інакше екран логіну
  final defaultStartRoute = authRepository.isAuthenticated
      ? AppRoutes.home
      : AppRoutes.login;

  final resolvedRoute = envRoute.isNotEmpty
      ? envRoute
      : (cliRoute ?? effectivePlatformRoute ?? defaultStartRoute);

  // Створюємо всі репозиторії в main() — поза деревом віджетів,
  // щоб уникнути помилки "Tried to listen to an InheritedWidget in a
  // life-cycle that will never be called again"
  final firestoreClient = FirestoreRestClient(authRepository: authRepository);
  final vehiclesRepository = FirestoreVehiclesRepository(client: firestoreClient);
  final maintenanceRepository = FirestoreMaintenanceRepository(client: firestoreClient);
  final settingsRepository = FirestoreSettingsRepository(client: firestoreClient);
  final remindersRepository = FirestoreRemindersRepository(client: firestoreClient);
  final storageRepository = SupabaseStorageRepository();

  runApp(
    AuthScope(
      repository: authRepository,
      controller: authController,
      child: AutoLogApp(
        initialRoute: resolvedRoute,
        vehiclesRepository: vehiclesRepository,
        maintenanceRepository: maintenanceRepository,
        settingsRepository: settingsRepository,
        remindersRepository: remindersRepository,
        authRepository: authRepository,
        storageRepository: storageRepository,
      ),
    ),
  );
}

class AutoLogApp extends StatelessWidget {
  final String initialRoute;
  final VehiclesRepository vehiclesRepository;
  final MaintenanceRepository maintenanceRepository;
  final SettingsRepository settingsRepository;
  final RemindersRepository? remindersRepository;
  final AuthRepository authRepository;
  final StorageRepository? storageRepository;

  const AutoLogApp({
    super.key,
    this.initialRoute = AppRoutes.login,
    required this.vehiclesRepository,
    required this.maintenanceRepository,
    required this.settingsRepository,
    this.remindersRepository,
    required this.authRepository,
    this.storageRepository,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedStorage = storageRepository ?? SupabaseStorageRepository();
    final resolvedReminders = remindersRepository ?? LocalRemindersRepository();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<StorageRepository>.value(value: resolvedStorage),
      ],
      child: MultiBlocProvider(
      providers: [
        BlocProvider<GarageBloc>(
          create: (_) => GarageBloc(
            vehiclesRepository: vehiclesRepository,
          )..add(const LoadVehicles()),
        ),
        BlocProvider<HistoryBloc>(
          create: (_) => HistoryBloc(
            maintenanceRepository: maintenanceRepository,
          )..add(const LoadRecords()),
        ),
        BlocProvider<ProfileBloc>(
          create: (_) => ProfileBloc(
            authRepository: authRepository,
            settingsRepository: settingsRepository,
          )..add(const LoadProfile()),
        ),
        BlocProvider<RemindersBloc>(
          create: (_) => RemindersBloc(
            remindersRepository: resolvedReminders,
          )..add(const LoadReminders()),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConfig.appName,
        theme: AppTheme.lightTheme,
        initialRoute: initialRoute,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        onGenerateInitialRoutes: (String initialRouteName) {
          return [
            AppRoutes.onGenerateRoute(RouteSettings(name: initialRouteName)),
          ];
        },
        builder: (context, child) {
          final content = child ?? const SizedBox.shrink();
          if (!AppConfig.showEnvBanner) {
            return content;
          }
          return Banner(
            message: AppConfig.appEnv.toUpperCase(),
            location: BannerLocation.topEnd,
            color: const Color(0xFFD97706),
            child: content,
          );
        },
      ),
      ),
    );
  }
}
