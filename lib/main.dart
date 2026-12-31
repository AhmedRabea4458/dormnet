import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_shell.dart';
import 'app/service_locator.dart';
import 'core/theme/netscope_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/networks/data/repositories/networks_repository.dart';
import 'features/sessions/data/repositories/sessions_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  unawaited(getIt<ThemeModeController>().load());
  runApp(const DormNetApp());
}

class DormNetApp extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;
  final ThemeModeController? themeController;

  const DormNetApp({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
    this.themeController,
  });

  @override
  State<DormNetApp> createState() => _DormNetAppState();
}

class _DormNetAppState extends State<DormNetApp> {
  late ThemeModeController _themeController;

  @override
  void initState() {
    super.initState();
    configureDependencies();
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
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'NetScope',
          debugShowCheckedModeBanner: false,
          theme: NetScopeTheme.light(),
          darkTheme: NetScopeTheme.dark(),
          themeMode: _themeController.themeMode,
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
    );
  }
}
