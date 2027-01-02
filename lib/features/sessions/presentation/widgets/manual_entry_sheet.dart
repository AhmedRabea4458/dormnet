import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/sessions_repository.dart';

/// Modal bottom sheet for creating or editing a Manual Historical Usage Entry
/// (MAN-04).
class ManualEntrySheet extends StatefulWidget {
  final SessionsRepository sessionsRepository;
  final List<Network> networks;

  /// When non-null, the sheet is in edit mode and [editSession] is the record
  /// being edited.
  final Session? editSession;

  const ManualEntrySheet({
    super.key,
    required this.sessionsRepository,
    required this.networks,
    this.editSession,
  });

  static Future<bool> showAdd(
    BuildContext context, {
    required SessionsRepository sessionsRepository,
    required List<Network> networks,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.sheetTopBorderRadius,
      ),
      builder: (_) => ManualEntrySheet(
        sessionsRepository: sessionsRepository,
        networks: networks,
      ),
    );
    return result ?? false;
  }

  static Future<bool> showEdit(
    BuildContext context, {
    required SessionsRepository sessionsRepository,
    required List<Network> networks,
    required Session editSession,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.sheetTopBorderRadius,
      ),
      builder: (_) => ManualEntrySheet(
        sessionsRepository: sessionsRepository,
        networks: networks,
        editSession: editSession,
      ),
    );
    return result ?? false;
  }

  @override
  State<ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends State<ManualEntrySheet> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  final _downloadController = TextEditingController();
  final _uploadController = TextEditingController();
  String _downloadUnit = 'MB';
  String _uploadUnit = 'MB';

  /// null means Unassigned
  int? _selectedNetworkId;

  final _notesController = TextEditingController();

  bool _saving = false;
  AppErrorCode? _errorCode;
  String? _errorFallback;

  bool get _isEdit => widget.editSession != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editSession;
    if (edit != null) {
      _selectedDate = edit.startTime.toLocal();
      if (edit.hasExactTimestamps &&
          edit.startTime != edit.endTime &&
          edit.durationSeconds > 0) {
        final local = edit.startTime.toLocal();
        _startTime = TimeOfDay(hour: local.hour, minute: local.minute);
        final localEnd = edit.endTime.toLocal();
        _endTime = TimeOfDay(hour: localEnd.hour, minute: localEnd.minute);
      }
      _selectedNetworkId = widget.networks.any((n) => n.id == edit.networkId)
          ? edit.networkId
          : null;
      _notesController.text = edit.notes ?? '';

      final dl = edit.downloadBytes;
      final ul = edit.uploadBytes;
      if (dl >= 1024 * 1024 * 1024) {
        _downloadUnit = 'GB';
        _downloadController.text =
            (dl / (1024 * 1024 * 1024)).toStringAsFixed(3);
      } else {
        _downloadUnit = 'MB';
        _downloadController.text = (dl / (1024 * 1024)).toStringAsFixed(2);
      }
      if (ul >= 1024 * 1024 * 1024) {
        _uploadUnit = 'GB';
        _uploadController.text =
            (ul / (1024 * 1024 * 1024)).toStringAsFixed(3);
      } else {
        _uploadUnit = 'MB';
        _uploadController.text = (ul / (1024 * 1024)).toStringAsFixed(2);
      }
    } else {
      _selectedDate = DateTime.now();
    }
    _notesController.addListener(_onNotesChanged);
  }

  void _onNotesChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notesController.removeListener(_onNotesChanged);
    _downloadController.dispose();
    _uploadController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int _toBytes(String text, String unit) {
    final val = double.tryParse(text.trim()) ?? 0.0;
    return unit == 'GB'
        ? (val * 1024 * 1024 * 1024).round()
        : (val * 1024 * 1024).round();
  }

  Future<void> _pickDate() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: l10n.datePickerUsageDateHelp,
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickStartTime() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
      helpText: l10n.timePickerStartHelp,
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
      helpText: l10n.timePickerEndHelp,
    );
    if (picked != null) setState(() => _endTime = picked);
  }

  DateTime? _combine(DateTime date, TimeOfDay? time) {
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _errorCode = null;
      _errorFallback = null;
    });

    if (!_formKey.currentState!.validate()) return;

    if ((_startTime == null) != (_endTime == null)) {
      setState(() {
        _errorCode = null;
        _errorFallback = l10n.manualEntryErrorBothTimes;
      });
      return;
    }

    final startDt = _combine(_selectedDate, _startTime);
    final endDt = _combine(_selectedDate, _endTime);

    if (startDt != null && endDt != null && !endDt.isAfter(startDt)) {
      setState(() {
        _errorCode = null;
        _errorFallback = l10n.manualEntryErrorEndAfterStart;
      });
      return;
    }

    final dlBytes = _toBytes(_downloadController.text, _downloadUnit);
    final ulBytes = _toBytes(_uploadController.text, _uploadUnit);

    if (dlBytes == 0 && ulBytes == 0) {
      setState(() {
        _errorCode = null;
        _errorFallback = l10n.manualEntryErrorAtLeastOne;
      });
      return;
    }

    setState(() => _saving = true);
    try {
      final notes = _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim();

      if (_isEdit) {
        await widget.sessionsRepository.updateManualEntry(
          id: widget.editSession!.id,
          date: _selectedDate,
          startTime: startDt,
          endTime: endDt,
          downloadBytes: dlBytes,
          uploadBytes: ulBytes,
          networkId: _selectedNetworkId,
          notes: notes,
        );
      } else {
        await widget.sessionsRepository.createManualEntry(
          date: _selectedDate,
          startTime: startDt,
          endTime: endDt,
          downloadBytes: dlBytes,
          uploadBytes: ulBytes,
          networkId: _selectedNetworkId,
          notes: notes,
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } on SessionValidationException catch (e) {
      setState(() {
        _errorCode = e.code;
        _errorFallback = l10n.manualEntryErrorSaveFailed;
        _saving = false;
      });
    } on SessionRepositoryException catch (e) {
      setState(() {
        _errorCode = e.code ?? AppErrorCode.manualSaveFailed;
        _errorFallback = l10n.manualEntryErrorSaveFailed;
        _saving = false;
      });
    } catch (_) {
      setState(() {
        _errorCode = AppErrorCode.manualSaveFailed;
        _errorFallback = l10n.manualEntryErrorSaveFailed;
        _saving = false;
      });
    }
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    String? hintText,
    TextStyle? hintStyle,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final fill = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;

    return InputDecoration(
      filled: true,
      fillColor: fill,
      hintText: hintText,
      hintStyle: hintStyle,
      counterText: '',
      contentPadding: contentPadding ??
          const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final mediaQuery = MediaQuery.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fieldFill = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;

    final validNetworkValue =
        widget.networks.any((n) => n.id == _selectedNetworkId)
            ? _selectedNetworkId
            : null;

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header Bar ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
                  child: Row(
                    children: [
                      Tooltip(
                        message: l10n.commonClose,
                        child: InkResponse(
                          onTap: _saving
                              ? null
                              : () => Navigator.of(context).pop(false),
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
                                  Icons.close_rounded,
                                  size: 18,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isEdit
                              ? l10n.manualEntryEditTitle
                              : l10n.manualEntryAddTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.manualEntrySubtitleExtended,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.38,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ── Date * ────────────────────────────────────────
                      _FieldLabel(label: l10n.fieldDate, requiredField: true),
                      const SizedBox(height: 6),
                      Material(
                        color: fieldFill,
                        shape: RoundedRectangleBorder(
                          borderRadius: NetScopeTokens.inputBorderRadius,
                          side: BorderSide(
                            color: colorScheme.outlineVariant,
                            width: NetScopeTokens.hairlineBorderWidth,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _saving ? null : _pickDate,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: NetScopeTokens.minTouchTarget,
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 17,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      AppFormatters.formatDate(
                                        _selectedDate,
                                        locale: locale,
                                      ),
                                      style:
                                          theme.textTheme.bodyLarge?.copyWith(
                                        fontSize: 14,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ── Time Range (optional) ─────────────────────────
                      _FieldLabel(label: l10n.fieldTimeRangeOptional),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _TimeInputField(
                              placeholder: l10n.manualEntryStartPlaceholder,
                              time: _startTime,
                              fillColor: fieldFill,
                              onTap: _saving ? null : _pickStartTime,
                              onClear: (_startTime != null && !_saving)
                                  ? () => setState(() {
                                        _startTime = null;
                                        _endTime = null;
                                      })
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TimeInputField(
                              placeholder: l10n.manualEntryEndPlaceholder,
                              time: _endTime,
                              fillColor: fieldFill,
                              onTap: _saving ? null : _pickEndTime,
                              onClear: (_endTime != null && !_saving)
                                  ? () => setState(() {
                                        _endTime = null;
                                        _startTime = null;
                                      })
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.manualEntryTimesHelperExtended,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ── Download ──────────────────────────────────────
                      _FieldLabel(label: l10n.fieldDownload),
                      const SizedBox(height: 6),
                      _TrafficAmountRow(
                        controller: _downloadController,
                        unit: _downloadUnit,
                        enabled: !_saving,
                        decoration: _fieldDecoration(context, hintText: '0'),
                        unitDecoration: _fieldDecoration(
                          context,
                          contentPadding:
                              const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                        ),
                        onUnitChanged: (u) {
                          if (u != null) setState(() => _downloadUnit = u);
                        },
                      ),

                      const SizedBox(height: 14),

                      // ── Upload ────────────────────────────────────────
                      _FieldLabel(label: l10n.fieldUpload),
                      const SizedBox(height: 6),
                      _TrafficAmountRow(
                        controller: _uploadController,
                        unit: _uploadUnit,
                        enabled: !_saving,
                        decoration: _fieldDecoration(context, hintText: '0'),
                        unitDecoration: _fieldDecoration(
                          context,
                          contentPadding:
                              const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                        ),
                        onUnitChanged: (u) {
                          if (u != null) setState(() => _uploadUnit = u);
                        },
                      ),

                      const SizedBox(height: 14),

                      // ── Network ───────────────────────────────────────
                      _FieldLabel(label: l10n.fieldNetwork),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int?>(
                        initialValue: validNetworkValue,
                        isExpanded: true,
                        dropdownColor: colorScheme.surfaceContainerLowest,
                        borderRadius: NetScopeTokens.inputBorderRadius,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        decoration: _fieldDecoration(context),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(l10n.unassigned),
                          ),
                          ...widget.networks.map(
                            (n) => DropdownMenuItem<int?>(
                              value: n.id,
                              child: Text(
                                n.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (v) => setState(() => _selectedNetworkId = v),
                      ),

                      const SizedBox(height: 14),

                      // ── Notes (optional) ──────────────────────────────
                      _FieldLabel(label: l10n.fieldNotesOptional),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesController,
                        enabled: !_saving,
                        minLines: 3,
                        maxLines: 4,
                        maxLength: 200,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 14,
                        ),
                        decoration: _fieldDecoration(
                          context,
                          hintText: l10n.manualEntryNotesHint,
                          hintStyle: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          '${AppFormatters.formatInt(_notesController.text.length, locale: locale)}/${AppFormatters.formatInt(200, locale: locale)}',
                          style: textStyles.monoSm.copyWith(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),

                      // ── Validation Error Banner ───────────────────────
                      if (_errorCode != null || _errorFallback != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer.withValues(
                              alpha: 0.6,
                            ),
                            borderRadius: NetScopeTokens.chipBorderRadius,
                            border: Border.all(
                              color: colorScheme.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 17,
                                color: colorScheme.error,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  localizeAppError(
                                    l10n,
                                    _errorCode,
                                    fallbackMessage: _errorFallback,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // ── Save Action ───────────────────────────────────
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          _isEdit
                              ? l10n.manualEntrySaveChanges
                              : l10n.manualEntrySaveEntry,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool requiredField;

  const _FieldLabel({
    required this.label,
    this.requiredField = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return RichText(
      text: TextSpan(
        style: theme.textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        children: [
          TextSpan(text: label),
          if (requiredField)
            TextSpan(
              text: ' *',
              style: TextStyle(color: colorScheme.onSurface),
            ),
        ],
      ),
    );
  }
}

class _TimeInputField extends StatelessWidget {
  final String placeholder;
  final TimeOfDay? time;
  final Color fillColor;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const _TimeInputField({
    required this.placeholder,
    required this.time,
    required this.fillColor,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textStyles = context.netScopeTextStyles;
    final isSet = time != null;

    return Material(
      color: fillColor,
      shape: RoundedRectangleBorder(
        borderRadius: NetScopeTokens.inputBorderRadius,
        side: BorderSide(
          color: isSet ? colorScheme.primary : colorScheme.outlineVariant,
          width: NetScopeTokens.hairlineBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NetScopeTokens.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isSet ? time!.format(context) : placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.monoSm.copyWith(
                      fontSize: 12,
                      fontWeight: isSet ? FontWeight.w600 : FontWeight.w400,
                      color: isSet
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.85,
                            ),
                    ),
                  ),
                ),
                if (onClear != null) ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClear,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrafficAmountRow extends StatelessWidget {
  final TextEditingController controller;
  final String unit;
  final bool enabled;
  final InputDecoration decoration;
  final InputDecoration unitDecoration;
  final ValueChanged<String?> onUnitChanged;

  const _TrafficAmountRow({
    required this.controller,
    required this.unit,
    required this.enabled,
    required this.decoration,
    required this.unitDecoration,
    required this.onUnitChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            style: textStyles.monoMd.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            decoration: decoration,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final d = double.tryParse(v.trim());
              if (d == null || d < 0) {
                return l10n.manualEntryErrorInvalidNumber;
              }
              return null;
            },
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 92,
          child: DropdownButtonFormField<String>(
            initialValue: unit,
            dropdownColor: colorScheme.surfaceContainerLowest,
            borderRadius: NetScopeTokens.inputBorderRadius,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
            decoration: unitDecoration,
            items: [
              DropdownMenuItem(value: 'MB', child: Text(l10n.unitMb)),
              DropdownMenuItem(value: 'GB', child: Text(l10n.unitGb)),
            ],
            onChanged: enabled ? onUnitChanged : null,
          ),
        ),
      ],
    );
  }
}
