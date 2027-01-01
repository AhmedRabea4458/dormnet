import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/sessions_repository.dart';

/// A modal bottom sheet for creating or editing a Manual Historical Usage Entry
/// (MAN-04).
class ManualEntrySheet extends StatefulWidget {
  final SessionsRepository sessionsRepository;
  final List<Network> networks;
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
      _selectedNetworkId = edit.networkId;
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
  }

  @override
  void dispose() {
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
        _errorCode = AppErrorCode.sessionManualEndAfterStart;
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
      if (!mounted) return;
      setState(() {
        _errorCode = e.code;
        _errorFallback = e.message;
        _saving = false;
      });
    } on SessionRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorCode = e.code ?? AppErrorCode.manualSaveFailed;
        _errorFallback = null;
        _saving = false;
      });
    } catch (e) {
      debugPrint('Manual entry save failed: $e');
      if (!mounted) return;
      setState(() {
        _errorCode = AppErrorCode.manualSaveFailed;
        _errorFallback = null;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final l10n = AppLocalizations.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final errorMessage = (_errorCode != null || _errorFallback != null)
        ? localizeAppError(
            l10n,
            _errorCode,
            fallbackMessage: _errorFallback ?? l10n.manualEntryErrorSaveFailed,
          )
        : null;

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Drag handle ────────────────────────────────────────
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // ── Title ──────────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.edit_note_rounded,
                        color: Colors.teal,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEdit
                            ? l10n.manualEntryEditTitle
                            : l10n.manualEntryAddTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: l10n.commonClose,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),

                const SizedBox(height: 4),
                Text(
                  l10n.manualEntrySubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Date ───────────────────────────────────────────────
                _SectionLabel(label: l10n.fieldDate, required: true),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    AppFormatters.formatCalendarDate(
                      _selectedDate,
                      locale: l10n.localeName,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Optional time range ────────────────────────────────
                _SectionLabel(label: l10n.fieldTimeRangeOptional),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _TimePickerButton(
                        label: l10n.timeStart,
                        time: _startTime,
                        onTap: _pickStartTime,
                        onClear: _startTime != null
                            ? () => setState(() {
                                  _startTime = null;
                                  _endTime = null;
                                })
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isRtl
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TimePickerButton(
                        label: l10n.timeEnd,
                        time: _endTime,
                        onTap: _pickEndTime,
                        onClear: _endTime != null
                            ? () => setState(() {
                                  _endTime = null;
                                  _startTime = null;
                                })
                            : null,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.manualEntryProvideBothTimesHelp,
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Download ───────────────────────────────────────────
                _SectionLabel(label: l10n.fieldDownload),
                const SizedBox(height: 6),
                _UsageField(
                  controller: _downloadController,
                  unit: _downloadUnit,
                  invalidNumberMessage: l10n.manualEntryErrorInvalidNumber,
                  mbLabel: l10n.unitMb,
                  gbLabel: l10n.unitGb,
                  onUnitChanged: (u) => setState(() => _downloadUnit = u!),
                ),

                const SizedBox(height: 12),

                // ── Upload ─────────────────────────────────────────────
                _SectionLabel(label: l10n.fieldUpload),
                const SizedBox(height: 6),
                _UsageField(
                  controller: _uploadController,
                  unit: _uploadUnit,
                  invalidNumberMessage: l10n.manualEntryErrorInvalidNumber,
                  mbLabel: l10n.unitMb,
                  gbLabel: l10n.unitGb,
                  onUnitChanged: (u) => setState(() => _uploadUnit = u!),
                ),

                const SizedBox(height: 16),

                // ── Network ────────────────────────────────────────────
                _SectionLabel(label: l10n.fieldNetwork),
                const SizedBox(height: 6),
                DropdownButtonFormField<int?>(
                  initialValue: _selectedNetworkId,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.wifi_rounded, size: 18),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.unassigned),
                    ),
                    ...widget.networks.map(
                      (n) => DropdownMenuItem<int?>(
                        value: n.id,
                        child: Text(n.name),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedNetworkId = v),
                ),

                const SizedBox(height: 16),

                // ── Notes ──────────────────────────────────────────────
                _SectionLabel(label: l10n.fieldNotesOptional),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: l10n.manualEntryNotesHint,
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),

                // ── Error message ──────────────────────────────────────
                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // ── Save button ────────────────────────────────────────
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(
                    _isEdit
                        ? l10n.manualEntrySaveChanges
                        : l10n.manualEntrySaveEntry,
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

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool required;
  const _SectionLabel({required this.label, this.required = false});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        children: [
          TextSpan(text: label),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}

class _TimePickerButton extends StatelessWidget {
  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _TimePickerButton({
    required this.label,
    required this.time,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final set = time != null;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor:
            set ? colorScheme.primaryContainer.withValues(alpha: 0.2) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: Text(
              set ? time!.format(context) : label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: set ? FontWeight.w600 : FontWeight.w400,
                color: set ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          if (onClear != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onClear,
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UsageField extends StatelessWidget {
  final TextEditingController controller;
  final String unit;
  final String invalidNumberMessage;
  final String mbLabel;
  final String gbLabel;
  final ValueChanged<String?> onUnitChanged;

  const _UsageField({
    required this.controller,
    required this.unit,
    required this.invalidNumberMessage,
    required this.mbLabel,
    required this.gbLabel,
    required this.onUnitChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            decoration: InputDecoration(
              hintText: '0',
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final d = double.tryParse(v.trim());
              if (d == null || d < 0) return invalidNumberMessage;
              return null;
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          child: DropdownButtonFormField<String>(
            initialValue: unit,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
            items: [
              DropdownMenuItem(value: 'MB', child: Text(mbLabel)),
              DropdownMenuItem(value: 'GB', child: Text(gbLabel)),
            ],
            onChanged: onUnitChanged,
          ),
        ),
      ],
    );
  }
}
