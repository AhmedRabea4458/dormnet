import 'package:get_it/get_it.dart';

import '../core/database/app_database.dart';
import '../core/services/usage_sync_coordinator.dart';
import '../core/services/wifi_traffic_service.dart';
import '../core/theme/theme_mode_controller.dart';
import '../core/theme/theme_mode_storage.dart';
import '../features/alerts/data/datasources/alert_delivery_local_datasource.dart';
import '../features/alerts/data/datasources/alert_settings_local_datasource.dart';
import '../features/alerts/data/repositories/alert_settings_repository.dart';
import '../features/alerts/data/services/daily_usage_alert_notifier.dart';
import '../features/alerts/domain/usecases/calculate_daily_usage.dart';
import '../features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import '../features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import '../features/analytics/data/datasources/analytics_local_datasource.dart';
import '../features/analytics/data/repositories/analytics_repository_impl.dart';
import '../features/analytics/domain/repositories/analytics_repository.dart';
import '../features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import '../features/analytics/presentation/cubit/usage_overview_cubit.dart';
import '../features/monitoring/data/datasources/monitoring_data_source.dart';
import '../features/monitoring/data/datasources/monitoring_native_data_source.dart';
import '../features/monitoring/data/repositories/monitoring_repository_impl.dart';
import '../features/monitoring/domain/repositories/monitoring_repository.dart';
import '../features/monitoring/presentation/cubit/monitoring_cubit.dart';
import '../features/networks/data/datasources/networks_local_datasource.dart';
import '../features/networks/data/datasources/networks_native_datasource.dart';
import '../features/networks/data/repositories/networks_repository.dart';
import '../features/networks/presentation/cubit/networks_cubit.dart';
import '../features/sessions/data/datasources/sessions_local_datasource.dart';
import '../features/sessions/data/datasources/sessions_native_datasource.dart';
import '../features/sessions/data/repositories/reassignment_repository.dart';
import '../features/sessions/data/repositories/sessions_repository.dart';
import '../features/sessions/presentation/cubit/sessions_cubit.dart';
import 'settings/app_settings_controller.dart';

/// Central service locator for the application features.
final getIt = GetIt.instance;

/// Registers every shared dependency.
void configureDependencies({AppSettingsController? settingsController}) {
  if (!getIt.isRegistered<AppSettingsController>()) {
    getIt.registerSingleton<AppSettingsController>(
      settingsController ?? AppSettingsController.inMemory(),
    );
  }
  if (!getIt.isRegistered<ThemeModeStorage>()) {
    getIt.registerLazySingleton<ThemeModeStorage>(
      NativePrefsThemeModeStorage.new,
    );
  }
  if (!getIt.isRegistered<ThemeModeController>()) {
    getIt.registerLazySingleton<ThemeModeController>(
      () => ThemeModeController(storage: getIt<ThemeModeStorage>()),
    );
  }

  if (getIt.isRegistered<SessionsRepository>()) return;

  // ── Services & data sources ────────────────────────────────────────────
  getIt.registerLazySingleton<WifiTrafficService>(WifiTrafficService.new);
  getIt.registerLazySingleton<MonitoringDataSource>(
    () => MonitoringDataSourceImpl(wifiTrafficService: getIt()),
  );

  getIt.registerLazySingleton<NetworksLocalDataSource>(
    () => NetworksLocalDataSource(AppDatabase.instance),
  );

  getIt.registerLazySingleton<NetworksNativeDataSource>(
    () => NetworksNativeDataSource(getIt()),
  );

  getIt.registerLazySingleton<AnalyticsLocalDataSource>(
    () => AnalyticsLocalDataSource(AppDatabase.instance),
  );

  getIt.registerLazySingleton<AlertSettingsLocalDataSource>(
    () => AlertSettingsLocalDataSource(AppDatabase.instance),
  );

  getIt.registerLazySingleton<AlertDeliveryLocalDataSource>(
    () => AlertDeliveryLocalDataSource(AppDatabase.instance),
  );

  getIt.registerLazySingleton<DailyUsageAlertNotifier>(
    NativeDailyUsageAlertNotifier.new,
  );

  getIt.registerLazySingleton<SessionsLocalDataSource>(
    () => SessionsLocalDataSource(AppDatabase.instance),
  );

  getIt.registerLazySingleton<SessionsNativeDataSource>(
    () => SessionsNativeDataSource(getIt()),
  );

  // ── Repositories ───────────────────────────────────────────────────────
  getIt.registerLazySingleton<MonitoringRepository>(
    () => MonitoringRepositoryImpl(dataSource: getIt()),
  );
  getIt.registerLazySingleton<SessionsRepository>(
    () => SessionsRepository(
      localDataSource: getIt<SessionsLocalDataSource>(),
      nativeDataSource: getIt<SessionsNativeDataSource>(),
    ),
  );
  getIt.registerLazySingleton<ReassignmentRepository>(
    () => ReassignmentRepository(
      localDataSource: getIt<SessionsLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<AnalyticsRepository>(
    () => AnalyticsRepositoryImpl(dataSource: getIt<AnalyticsLocalDataSource>()),
  );
  getIt.registerLazySingleton<AlertSettingsRepository>(
    () => AlertSettingsRepository(
      localDataSource: getIt<AlertSettingsLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<DailyUsageCalculator>(
    () => DailyUsageCalculator(
      analyticsLocalDataSource: getIt<AnalyticsLocalDataSource>(),
      settingsRepository: getIt<AlertSettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<DailyUsageAlertEngine>(
    () => DailyUsageAlertEngine(
      settingsRepository: getIt<AlertSettingsRepository>(),
      calculator: getIt<DailyUsageCalculator>(),
      deliveryStore: getIt<AlertDeliveryLocalDataSource>(),
      notifier: getIt<DailyUsageAlertNotifier>(),
      localeResolver: () => getIt<AppSettingsController>().resolvedLocale,
    ),
  );
  getIt.registerLazySingleton<UsageSyncCoordinator>(
    () => UsageSyncCoordinator(
      sessionsRepository: getIt<SessionsRepository>(),
      alertEngine: getIt<DailyUsageAlertEngine>(),
    ),
  );
  getIt.registerLazySingleton<NetworksRepository>(
    () => NetworksRepository(
      getIt<NetworksLocalDataSource>(),
      getIt<NetworksNativeDataSource>(),
    ),
  );

  // ── Cubits (one instance per screen, created on demand) ────────────────
  getIt.registerFactory<MonitoringCubit>(
    () => MonitoringCubit(
      repository: getIt(),
      sessionsRepository: getIt(),
      alertEngine: getIt<DailyUsageAlertEngine>(),
      syncCoordinator: getIt<UsageSyncCoordinator>(),
    ),
  );
  getIt.registerFactory<NetworksCubit>(
    () => NetworksCubit(repository: getIt()),
  );
  getIt.registerFactory<SessionsCubit>(
    () => SessionsCubit(
      sessionsRepository: getIt(),
      networksRepository: getIt(),
      reassignmentRepository: getIt(),
      alertEngine: getIt<DailyUsageAlertEngine>(),
      syncCoordinator: getIt<UsageSyncCoordinator>(),
    ),
  );
  getIt.registerFactory<UsageOverviewCubit>(
    () => UsageOverviewCubit(repository: getIt()),
  );
  getIt.registerFactory<UsageAnalysisCubit>(
    () => UsageAnalysisCubit(repository: getIt()),
  );
  getIt.registerFactory<DailyAlertsCubit>(
    () => DailyAlertsCubit(
      settingsRepository: getIt<AlertSettingsRepository>(),
      calculator: getIt<DailyUsageCalculator>(),
      notifier: getIt<DailyUsageAlertNotifier>(),
      deliveryStore: getIt<AlertDeliveryLocalDataSource>(),
      alertEngine: getIt<DailyUsageAlertEngine>(),
    ),
  );
}
