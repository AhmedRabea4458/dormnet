import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../settings/app_settings_controller.dart';
import '../settings/app_settings_scope.dart';
import 'help_page.dart';

class SettingsPage extends StatelessWidget {
  /// Optional callback used by [AppShell] to return to the Dashboard after
  /// replaying the onboarding card.
  final VoidCallback? onOnboardingReplay;

  const SettingsPage({super.key, this.onOnboardingReplay});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller =
        AppSettingsScope.maybeOf(context) ?? AppSettingsController.inMemory();

    final chevronIcon = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
              child: Text(
                l10n.settingsLanguageSection,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                children: [
                  _LanguageOption(
                    label: l10n.settingsLanguageSystem,
                    subtitle: l10n.settingsLanguageSystemSubtitle,
                    selected: controller.languagePreference ==
                        AppLanguagePreference.system,
                    onTap: () => controller
                        .setLanguagePreference(AppLanguagePreference.system),
                  ),
                  const Divider(height: 1),
                  _LanguageOption(
                    label: l10n.settingsLanguageEnglish,
                    selected: controller.languagePreference ==
                        AppLanguagePreference.english,
                    onTap: () => controller
                        .setLanguagePreference(AppLanguagePreference.english),
                  ),
                  const Divider(height: 1),
                  _LanguageOption(
                    label: l10n.settingsLanguageArabic,
                    selected: controller.languagePreference ==
                        AppLanguagePreference.arabic,
                    onTap: () => controller
                        .setLanguagePreference(AppLanguagePreference.arabic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(l10n.settingsHelpEntry),
                    subtitle: Text(l10n.settingsHelpSubtitle),
                    trailing: Icon(chevronIcon),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HelpPage(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.replay_rounded),
                    title: Text(l10n.settingsOnboardingReplay),
                    subtitle: Text(l10n.settingsOnboardingReplaySubtitle),
                    trailing: Icon(chevronIcon),
                    onTap: () async {
                      await controller.resetOnboarding();
                      if (context.mounted) {
                        onOnboardingReplay?.call();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.label,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_unchecked_rounded,
        color: selected ? theme.colorScheme.primary : theme.colorScheme.outline,
      ),
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle!),
      selected: selected,
      onTap: onTap,
    );
  }
}
