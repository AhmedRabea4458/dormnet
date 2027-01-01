import 'package:flutter/material.dart';

import 'app/app_shell.dart';
import 'app/service_locator.dart';
import 'app/settings/app_settings_controller.dart';
import 'app/settings/app_settings_scope.dart';
import 'features/networks/data/repositories/networks_repository.dart';
import 'features/sessions/data/repositories/sessions_repository.dart';
import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsController = await AppSettingsController.load();
  configureDependencies(settingsController: settingsController);
  runApp(DormNetApp(settingsController: settingsController));
}

class DormNetApp extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;
  final AppSettingsController? settingsController;

  const DormNetApp({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
    this.settingsController,
  });

  @override
  State<DormNetApp> createState() => _DormNetAppState();
}

class _DormNetAppState extends State<DormNetApp> {
  late final AppSettingsController _settingsController;

  @override
  void initState() {
    super.initState();
    _settingsController = widget.settingsController ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : AppSettingsController.inMemory());
    configureDependencies(settingsController: _settingsController);
  }

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      controller: _settingsController,
      child: ListenableBuilder(
        listenable: _settingsController,
        builder: (context, _) {
          return MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorSchemeSeed: Colors.indigo,
              useMaterial3: true,
            ),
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
