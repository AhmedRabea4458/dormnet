import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_shell.dart';
import 'app/service_locator.dart';
import 'app/settings/app_settings_controller.dart';
import 'app/settings/app_settings_scope.dart';
import 'core/theme/netscope_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/networks/data/repositories/networks_repository.dart';
import 'features/sessions/data/repositories/sessions_repository.dart';
import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsController = await AppSettingsController.load();
  configureDependencies(settingsController: settingsController);
  unawaited(getIt<ThemeModeController>().load());
  runApp(DormNetApp(settingsController: settingsController));
}

class DormNetApp extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;
  final ThemeModeController? themeController;
  final AppSettingsController? settingsController;

  const DormNetApp({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
    this.themeController,
    this.settingsController,
  });

  @override
  State<DormNetApp> createState() => _DormNetAppState();
}

class _DormNetAppState extends State<DormNetApp> {
  late ThemeModeController _themeController;
  late AppSettingsController _settingsController;

  @override
  void initState() {
    super.initState();
    _settingsController = widget.settingsController ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : AppSettingsController.inMemory());
    configureDependencies(settingsController: _settingsController);
    _themeController = widget.themeController ?? getIt<ThemeModeController>();
    if (!_themeController.isLoaded) {
      unawaited(_themeController.load());
    }
  }

  @override
  void didUpdateWidget(covariant DormNetApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.themeController != oldWidget.themeController) {
      _themeController = widget.themeController ?? getIt<ThemeModeController>();
      if (!_themeController.isLoaded) {
        unawaited(_themeController.load());
      }
    }
    if (widget.settingsController != oldWidget.settingsController &&
        widget.settingsController != null) {
      _settingsController = widget.settingsController!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      controller: _settingsController,
      child: ListenableBuilder(
        listenable: Listenable.merge([_themeController, _settingsController]),
        builder: (context, _) {
          return MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: NetScopeTheme.light(),
            darkTheme: NetScopeTheme.dark(),
            themeMode: _themeController.themeMode,
            locale: _settingsController.explicitLocale,
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            localeListResolutionCallback: (locales, supportedLocales) {
              final explicit = _settingsController.explicitLocale;
              if (explicit != null) return explicit;
              if (locales != null) {
                for (final locale in locales) {
                  if (locale.languageCode == 'ar') return const Locale('ar');
                  if (locale.languageCode == 'en') return const Locale('en');
                }
              }
              return const Locale('en');
            },
            builder: (context, child) {
              final overlay = NetScopeTheme.systemOverlayStyleFor(
                Theme.of(context).colorScheme,
              );
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlay,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AppShell(
              networksRepository: widget.networksRepository,
              sessionsRepository: widget.sessionsRepository,
            ),
          );
        },
      ),
    );
  }
}
