import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/repositories/sessions_repository.dart';
import 'manual_entry_sheet.dart';
import 'session_card.dart';

class SessionDetailsSheet extends StatelessWidget {
  final SessionWithNetwork item;
  final SessionsRepository? sessionsRepository;
  final List<Network> networks;

  const SessionDetailsSheet({
    super.key,
    required this.item,
    this.sessionsRepository,
    this.networks = const [],
  });

  static Future<bool> show(
    BuildContext context,
    SessionWithNetwork item, {
    SessionsRepository? sessionsRepository,
    List<Network> networks = const [],
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.sheetTopBorderRadius,
      ),
      builder: (ctx) => SessionDetailsSheet(
        item: item,
        sessionsRepository: sessionsRepository,
        networks: networks,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final isDark = theme.brightness == Brightness.dark;

    final s = item.session;
    final duration = Duration(seconds: s.durationSeconds);
    final isUnassigned = s.networkId == null;
    final showTimes = item.hasExactTimestamps && s.durationSeconds > 0;
    final classificationLabel = isUnassigned ? l10n.unassigned : item.networkName;

    final (recordTypeLabel, recordTypeColor) = item.isManual
        ? (l10n.recordTypeManualEntry, semantic.analytics)
        : item.isRecovered
            ? (l10n.recordTypeRecoveredSession, colorScheme.tertiary)
            : (l10n.recordTypeMeasuredSession, semantic.monitoring);

    final cardFill = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;
    final insetFill = isDark
        ? colorScheme.surfaceContainer
        : colorScheme.surfaceContainerLow;

    final canEditOrDelete = item.isManual && sessionsRepository != null;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top Sheet Header Bar ──────────────────────────────────────
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
              child: Row(
                children: [
                  _CircularSheetIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: l10n.commonBack,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.sessionDetailsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: NetScopeTokens.spaceSm),
                  SessionCard.buildRecordTypePill(context, item),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),

            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                NetScopeTokens.pageHorizontalMargin,
                16,
                NetScopeTokens.pageHorizontalMargin,
                20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Recovered Interruption Notice (REL-05) ──────────────
                  if (item.isRecovered) ...[
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.warningContainer,
                        borderRadius: NetScopeTokens.innerCardBorderRadius,
                        border: Border.all(
                          color: semantic.warning.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: semantic.onWarningContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.recoveredNotice,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantic.onWarningContainer,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // ── Card 1: Total Usage + Network Chip + Down/Up Tiles ──
                  NetScopeCard(
                    backgroundColor: cardFill,
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.totalUsage,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      AppFormatters.formatBytes(
                                        s.totalBytes,
                                        locale: locale,
                                      ),
                                      style:
                                          textStyles.displayLgMobile.copyWith(
                                        fontSize: 28,
                                        color: semantic.analytics,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.bytesValue(
                                      AppFormatters.formatInt(
                                        s.totalBytes,
                                        locale: locale,
                                      ),
                                    ),
                                    style: textStyles.monoSm.copyWith(
                                      fontSize: 10.5,
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: NetScopeTokens.spaceSm),
                            _DetailsNetworkChip(
                              label: classificationLabel,
                              isUnassigned: isUnassigned,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _DetailsDirectionTile(
                                label: l10n.metricDownload,
                                formattedValue: AppFormatters.formatBytes(
                                  s.downloadBytes,
                                  locale: locale,
                                ),
                                rawBytesText: l10n.bytesValue(
                                  AppFormatters.formatInt(
                                    s.downloadBytes,
                                    locale: locale,
                                  ),
                                ),
                                valueColor: semantic.download,
                                backgroundColor: insetFill,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DetailsDirectionTile(
                                label: l10n.metricUpload,
                                formattedValue: AppFormatters.formatBytes(
                                  s.uploadBytes,
                                  locale: locale,
                                ),
                                rawBytesText: l10n.bytesValue(
                                  AppFormatters.formatInt(
                                    s.uploadBytes,
                                    locale: locale,
                                  ),
                                ),
                                valueColor: semantic.upload,
                                backgroundColor: insetFill,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Card 2: Structured 5-Row Metadata Card ──────────────
                  NetScopeCard(
                    backgroundColor: cardFill,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _MetadataTableRow(
                          label: l10n.fieldDate,
                          value: AppFormatters.formatDate(
                            s.startTime,
                            locale: locale,
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        _MetadataTableRow(
                          label: l10n.sessionTimeRangeLabel,
                          value: showTimes
                              ? '${AppFormatters.formatTime(s.startTime, locale: locale)} – '
                                  '${AppFormatters.formatTime(s.endTime, locale: locale)}'
                              : l10n.notRecorded,
                          useMono: showTimes,
                        ),
                        Divider(
                          height: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        _MetadataTableRow(
                          label: l10n.metricDuration,
                          value: showTimes
                              ? AppFormatters.formatDuration(
                                  duration,
                                  locale: locale,
                                )
                              : l10n.unknownDuration,
                          useMono: showTimes,
                        ),
                        Divider(
                          height: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        _MetadataTableRow(
                          label: l10n.sessionNetworkClassificationLabel,
                          value: classificationLabel,
                        ),
                        Divider(
                          height: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        _MetadataTableRow(
                          label: l10n.sessionRecordTypeLabel,
                          value: recordTypeLabel,
                          valueColor: recordTypeColor,
                        ),
                      ],
                    ),
                  ),

                  // ── Card 3: Notes (when present) ────────────────────────
                  if (item.notes != null && item.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    NetScopeCard(
                      backgroundColor: cardFill,
                      padding: const EdgeInsetsDirectional.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.sessionNotesLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.notes!,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 14,
                              color: colorScheme.onSurface,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // ── Policy Footnote ─────────────────────────────────────
                  Text(
                    l10n.sessionPolicyFootnote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.38,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Bottom Actions ──────────────────────────────────────
                  if (canEditOrDelete)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final nav = Navigator.of(context);
                              final edited = await ManualEntrySheet.showEdit(
                                context,
                                sessionsRepository: sessionsRepository!,
                                networks: networks,
                                editSession: s,
                              );
                              if (edited) nav.pop(true);
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: cardFill,
                              foregroundColor: colorScheme.onSurface,
                              minimumSize: NetScopeTokens.minTouchTargetSize,
                              side: BorderSide(
                                color: colorScheme.outlineVariant,
                                width: NetScopeTokens.hairlineBorderWidth,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: NetScopeTokens.buttonBorderRadius,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: Text(l10n.commonEdit),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _confirmDelete(context, sessionsRepository!),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isDark
                                  ? colorScheme.errorContainer
                                  : colorScheme.errorContainer.withValues(
                                      alpha: 0.72,
                                    ),
                              foregroundColor: colorScheme.onErrorContainer,
                              minimumSize: NetScopeTokens.minTouchTargetSize,
                              side: BorderSide(
                                color: isDark
                                    ? colorScheme.error.withValues(alpha: 0.5)
                                    : colorScheme.error.withValues(alpha: 0.35),
                                width: NetScopeTokens.hairlineBorderWidth,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: NetScopeTokens.buttonBorderRadius,
                              ),
                            ),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: isDark
                                  ? colorScheme.onErrorContainer
                                  : colorScheme.error,
                            ),
                            label: Text(
                              l10n.commonDelete,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.commonClose),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SessionsRepository repo,
  ) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final deletedMsg = l10n.entryDeleted;
    final deleteFailedMsg = l10n.deleteEntryFailed;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dialogL10n = AppLocalizations.of(ctx);
        return AlertDialog(
          title: Text(dialogL10n.deleteEntryTitle),
          content: Text(dialogL10n.deleteEntryBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(dialogL10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                dialogL10n.commonDelete,
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await repo.deleteManualEntry(item.session.id);
      nav.pop(true);
      messenger.showSnackBar(
        SnackBar(content: Text(deletedMsg)),
      );
    } catch (e) {
      debugPrint('Delete failed: $e');
      messenger.showSnackBar(
        SnackBar(content: Text(deleteFailedMsg)),
      );
    }
  }
}

class _CircularSheetIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _CircularSheetIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onPressed,
        radius: 22,
        child: SizedBox(
          width: NetScopeTokens.minTouchTarget,
          height: NetScopeTokens.minTouchTarget,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.outlineVariant,
                  width: NetScopeTokens.hairlineBorderWidth,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 18,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsNetworkChip extends StatelessWidget {
  final String label;
  final bool isUnassigned;

  const _DetailsNetworkChip({
    required this.label,
    required this.isUnassigned,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark
              ? colorScheme.surfaceContainer
              : colorScheme.surfaceContainerLowest,
          borderRadius: NetScopeTokens.chipBorderRadius,
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 9,
            vertical: 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isUnassigned
                    ? Icons.help_outline_rounded
                    : Icons.wifi_rounded,
                size: 14,
                color: isUnassigned
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.primary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailsDirectionTile extends StatelessWidget {
  final String label;
  final String formattedValue;
  final String rawBytesText;
  final Color valueColor;
  final Color backgroundColor;

  const _DetailsDirectionTile({
    required this.label,
    required this.formattedValue,
    required this.rawBytesText,
    required this.valueColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;

    return NetScopeCard.inset(
      backgroundColor: backgroundColor,
      showBorder: true,
      borderColor: colorScheme.outlineVariant.withValues(alpha: 0.4),
      padding: const EdgeInsetsDirectional.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              formattedValue,
              style: textStyles.monoLg.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rawBytesText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyles.monoSm.copyWith(
              fontSize: 10,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataTableRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool useMono;

  const _MetadataTableRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.useMono = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;

    final valueStyle = useMono
        ? textStyles.monoMd.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor ?? colorScheme.onSurface,
          )
        : theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor ?? colorScheme.onSurface,
          );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: NetScopeTokens.spaceSm),
          Expanded(
            flex: 6,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: valueStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
