import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../settings/app_settings_controller.dart';

/// Lightweight, dismissible first-launch intro card shown above the Dashboard.
///
/// It does not block monitoring: both Skip and Finish persist completion and
/// remove the card immediately.
class OnboardingCard extends StatelessWidget {
  final AppSettingsController controller;

  const OnboardingCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final points = [
      l10n.onboardingPoint1,
      l10n.onboardingPoint2,
      l10n.onboardingPoint3,
    ];

    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.onboardingTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final point in points)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point,
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: controller.completeOnboarding,
                  child: Text(l10n.onboardingSkip),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: controller.completeOnboarding,
                  child: Text(l10n.onboardingFinish),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
