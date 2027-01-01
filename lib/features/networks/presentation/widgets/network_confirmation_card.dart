import 'package:flutter/material.dart';

import '../../../../core/theme/netscope_design_system.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/wifi_detection.dart';

class NetworkConfirmationCard extends StatelessWidget {
  const NetworkConfirmationCard({
    super.key,
    required this.detection,
    required this.isBusy,
    required this.onConfirm,
    required this.onKeepUnassigned,
  });

  final WifiDetection detection;
  final bool isBusy;
  final VoidCallback onConfirm;
  final VoidCallback onKeepUnassigned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.netScopeColors;
    final matched = detection.matchedNetwork;
    final title =
        matched != null ? 'Saved network detected' : 'New network detected';

    final description = matched != null
        ? '“${detection.ssid}” matches your saved profile “${matched.name}”. '
            'Use it for this session? Traffic measured so far stays Unassigned.'
        : '“${detection.ssid}” is not saved yet. Add it and use it for this '
            'session? Traffic measured so far stays Unassigned.';

    return NetScopeCard(
      backgroundColor: semantic.warningContainer.withValues(alpha: 0.55),
      borderColor: semantic.warning.withValues(alpha: 0.45),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notification_important_rounded,
                size: 20,
                color: semantic.warning,
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: semantic.onWarningContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NetScopeTokens.spaceSm),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: semantic.onWarningContainer,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: NetScopeTokens.spaceSm,
            runSpacing: NetScopeTokens.spaceXs,
            children: [
              TextButton(
                onPressed: isBusy ? null : onKeepUnassigned,
                child: Text(AppLocalizations.of(context).keepUnassigned),
              ),
              FilledButton(
                onPressed: isBusy ? null : onConfirm,
                child: Text(
                  matched != null ? 'Use “${matched.name}”' : 'Add & use',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
