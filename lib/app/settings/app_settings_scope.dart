import 'package:flutter/material.dart';

import 'app_settings_controller.dart';

/// Exposes [AppSettingsController] to screens such as Settings and Dashboard.
class AppSettingsScope extends InheritedNotifier<AppSettingsController> {
  const AppSettingsScope({
    super.key,
    required AppSettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppSettingsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppSettingsScope>()
        ?.notifier;
  }

  static AppSettingsController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No AppSettingsScope found in context');
    return controller!;
  }
}
