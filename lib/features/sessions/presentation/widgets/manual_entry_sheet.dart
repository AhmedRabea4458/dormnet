import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/repositories/sessions_repository.dart';

/// A modal bottom sheet for creating or editing a Manual Historical Usage Entry
/// (MAN-04).
///
/// Call [ManualEntrySheet.showAdd] to open the creation form.
/// Call [ManualEntrySheet.showEdit] to open the edit form pre-filled from an
/// existing manual session.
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
  String? _errorMessage;

  bool get _isEdit => widget.editSession != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editSession;
    if (edit != null) {
      // Pre-fill from existing record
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

      // Determine best unit for download / upload
      final dl = edit.downloadBytes;
      final ul = edit.uploadBytes;
      if (dl >= 1024 * 1024 * 1024) {
        _downloadUnit = 'GB';
        _downloadController.text =
            (dl / (1024 * 1024 * 1024)).toStringAsFixed(3);
      } else {
        _downloadUnit = 'MB';
        _downloadController.text =
            (dl / (1024 * 1024)).toStringAsFixed(2);
      }
      if (ul >= 1024 * 1024 * 1024) {
        _uploadUnit = 'GB';
        _uploadController.text =
            (ul / (1024 * 1024 * 1024)).toStringAsFixed(3);
      } else {
        _uploadUnit = 'MB';
        _uploadController.text =
            (ul / (1024 * 1024)).toStringAsFixed(2);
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Select usage date',
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
      helpText: 'Start time',
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
      helpText: 'End time',
    );
    if (picked != null) setState(() => _endTime = picked);
  }

  DateTime? _combine(DateTime date, TimeOfDay? time) {
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    // Both-or-neither check
    if ((_startTime == null) != (_endTime == null)) {
      setState(() => _errorMessage =
          'Provide both start and end times, or leave both empty.');
      return;
    }

    final startDt = _combine(_selectedDate, _startTime);
    final endDt = _combine(_selectedDate, _endTime);

    if (startDt != null && endDt != null && !endDt.isAfter(startDt)) {
      setState(() => _errorMessage = 'End time must be after start time.');
      return;
    }

    final dlBytes = _toBytes(_downloadController.text, _downloadUnit);
    final ulBytes = _toBytes(_uploadController.text, _uploadUnit);

    if (dlBytes == 0 && ulBytes == 0) {
      setState(() =>
          _errorMessage = 'At least one of download or upload must be non-zero.');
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
        _errorMessage = e.message;
        _saving = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not save entry: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                      child: const Icon(Icons.edit_note_rounded,
                          color: Colors.teal, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _isEdit ? 'Edit Manual Entry' : 'Add Manual Usage',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),

                const SizedBox(height: 4),
                Text(
                  'Record historical usage from before monitoring started. '
                  'Manual entries appear in History and Usage Overview, and are excluded from daily limit alerts.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),

                const SizedBox(height: 20),

                // ── Date ───────────────────────────────────────────────
                _SectionLabel(label: 'Date', required: true),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(AppFormatters.formatCalendarDate(_selectedDate)),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Optional time range ────────────────────────────────
                _SectionLabel(label: 'Time Range (optional)'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _TimePickerButton(
                        label: 'Start',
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
                    const Icon(Icons.arrow_forward_rounded,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TimePickerButton(
                        label: 'End',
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
                    'Time is optional. Provide both start and end times, or leave both blank to record a date only — no time range or duration will be shown.',
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Download ───────────────────────────────────────────
                _SectionLabel(label: 'Download'),
                const SizedBox(height: 6),
                _UsageField(
                  controller: _downloadController,
                  unit: _downloadUnit,
                  onUnitChanged: (u) => setState(() => _downloadUnit = u!),
                ),

                const SizedBox(height: 12),

                // ── Upload ─────────────────────────────────────────────
                _SectionLabel(label: 'Upload'),
                const SizedBox(height: 6),
                _UsageField(
                  controller: _uploadController,
                  unit: _uploadUnit,
                  onUnitChanged: (u) => setState(() => _uploadUnit = u!),
                ),

                const SizedBox(height: 16),

                // ── Network ────────────────────────────────────────────
                _SectionLabel(label: 'Network'),
                const SizedBox(height: 6),
                DropdownButtonFormField<int?>(
                  initialValue: _selectedNetworkId,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.wifi_rounded, size: 18),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Unassigned'),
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
                _SectionLabel(label: 'Notes (optional)'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: 'e.g. "Morning usage before install"',
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),

                // ── Error message ──────────────────────────────────────
                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer
                          .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            size: 16, color: colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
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
                  label: Text(_isEdit ? 'Save Changes' : 'Save Entry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
              child: Icon(Icons.close_rounded,
                  size: 14, color: colorScheme.onSurfaceVariant),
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
  final ValueChanged<String?> onUnitChanged;

  const _UsageField({
    required this.controller,
    required this.unit,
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
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            decoration: InputDecoration(
              hintText: '0',
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
            validator: (v) {
              // Both download and upload may be 0 individually; joint
              // zero check is done in _save() after both are parsed.
              if (v == null || v.trim().isEmpty) return null;
              final d = double.tryParse(v.trim());
              if (d == null || d < 0) return 'Enter a valid non-negative number';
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
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
            items: const [
              DropdownMenuItem(value: 'MB', child: Text('MB')),
              DropdownMenuItem(value: 'GB', child: Text('GB')),
            ],
            onChanged: onUnitChanged,
          ),
        ),
      ],
    );
  }
}
