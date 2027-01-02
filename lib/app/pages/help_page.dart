import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Permanent in-app explanation of how NetScope measures, labels, and alerts.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final sections = <(IconData, String, String)>[
      (
        Icons.speed_rounded,
        l10n.helpMeasurementTitle,
        l10n.helpMeasurementBody,
      ),
      (
        Icons.label_outline_rounded,
        l10n.helpLabelsTitle,
        l10n.helpLabelsBody,
      ),
      (
        Icons.receipt_long_outlined,
        l10n.helpRecordTypesTitle,
        l10n.helpRecordTypesBody,
      ),
      (
        Icons.help_outline_rounded,
        l10n.helpUnassignedTitle,
        l10n.helpUnassignedBody,
      ),
      (
        Icons.notifications_none_rounded,
        l10n.helpAlertsTitle,
        l10n.helpAlertsBody,
      ),
      (
        Icons.schedule_rounded,
        l10n.helpAlertsBackgroundTitle,
        l10n.helpAlertsBackgroundBody,
      ),
      (
        Icons.play_circle_outline_rounded,
        l10n.helpMonitoringTitle,
        l10n.helpMonitoringBody,
      ),
      (
        Icons.add_circle_outline_rounded,
        l10n.helpManualTitle,
        l10n.helpManualBody,
      ),
      (
        Icons.bar_chart_rounded,
        l10n.helpOverviewTitle,
        l10n.helpOverviewBody,
      ),
      (
        Icons.shield_outlined,
        l10n.helpPrivacyTitle,
        l10n.helpPrivacyBody,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.helpTitle),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 28),
          children: [
            Text(
              l10n.helpIntro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            for (final (icon, title, body) in sections) ...[
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 20, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
