import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../features/networks/data/repositories/networks_repository.dart';
import '../../../../features/sessions/data/repositories/reassignment_repository.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Outcome of a successful reassignment, used for the "Undo" snackbar.
class ReassignResult {
  final int operationId;
  final int networkId;
  final String networkName;
  final int sessionCount;

  const ReassignResult({
    required this.operationId,
    required this.networkId,
    required this.networkName,
    required this.sessionCount,
  });
}

/// Bottom sheet that moves Unassigned sessions to an existing or brand-new
/// network, after an explicit confirmation.
Future<ReassignResult?> showReassignSheet(
  BuildContext context, {
  required List<int> sessionIds,
  required List<Network> networks,
  required NetworksRepository networksRepo,
  required ReassignmentRepository reassignmentRepo,
}) {
  return showModalBottomSheet<ReassignResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ReassignSheet(
      sessionIds: sessionIds,
      networks: networks,
      networksRepo: networksRepo,
      reassignmentRepo: reassignmentRepo,
    ),
  );
}

class _ReassignSheet extends StatefulWidget {
  final List<int> sessionIds;
  final List<Network> networks;
  final NetworksRepository networksRepo;
  final ReassignmentRepository reassignmentRepo;

  const _ReassignSheet({
    required this.sessionIds,
    required this.networks,
    required this.networksRepo,
    required this.reassignmentRepo,
  });

  @override
  State<_ReassignSheet> createState() => _ReassignSheetState();
}

class _ReassignSheetState extends State<_ReassignSheet> {
  static const _newNetworkValue = -1;

  int? _selectedNetworkId;
  final _nameController = TextEditingController();
  bool _applying = false;
  AppErrorCode? _errorCode;
  String? _errorFallback;

  bool get _isNewNetwork => _selectedNetworkId == _newNetworkValue;

  @override
  void initState() {
    super.initState();
    _selectedNetworkId =
        widget.networks.isNotEmpty ? widget.networks.first.id : _newNetworkValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_applying) return;
    final l10n = AppLocalizations.of(context);

    var targetId = _selectedNetworkId;
    String? targetName;

    if (_isNewNetwork) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        setState(() {
          _errorCode = null;
          _errorFallback = l10n.reassignErrorNameRequired;
        });
        return;
      }
      targetName = name;
    } else {
      final network =
          widget.networks.where((n) => n.id == targetId).firstOrNull;
      if (network == null) {
        setState(() {
          _errorCode = null;
          _errorFallback = l10n.reassignErrorSelectSaved;
        });
        return;
      }
      targetId = network.id;
      targetName = network.name;
    }

    setState(() {
      _applying = true;
      _errorCode = null;
      _errorFallback = null;
    });

    try {
      if (_isNewNetwork) {
        final created = await widget.networksRepo.addNetwork(targetName);
        targetId = created.id;
        targetName = created.name;
      }

      final operationId = await widget.reassignmentRepo.reassignSessions(
        sessionIds: widget.sessionIds,
        targetNetworkId: targetId!,
      );

      if (!mounted) return;
      Navigator.of(context).pop(
        ReassignResult(
          operationId: operationId,
          networkId: targetId,
          networkName: targetName,
          sessionCount: widget.sessionIds.length,
        ),
      );
    } on DuplicateNetworkException {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _errorCode = null;
        _errorFallback = AppLocalizations.of(context).reassignErrorDuplicate;
      });
    } on NetworkValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _errorCode = e.code;
        _errorFallback = e.message;
      });
    } on ReassignmentException catch (e) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _errorCode = e.code;
        _errorFallback = e.message;
      });
    } catch (e) {
      debugPrint('Reassignment failed: $e');
      if (!mounted) return;
      setState(() {
        _applying = false;
        _errorCode = AppErrorCode.reassignFailed;
        _errorFallback = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final count = widget.sessionIds.length;
    final errorText = (_errorCode != null || _errorFallback != null)
        ? localizeAppError(
            l10n,
            _errorCode,
            fallbackMessage: _errorFallback ?? l10n.reassignFailed,
          )
        : null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          20,
          16,
          20,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.swap_horiz_rounded, color: Colors.teal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.reassignTitle(count),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _applying ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: l10n.commonCancel,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.reassignSubtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.hintColor,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),

              if (widget.networks.isNotEmpty)
                ...widget.networks.map(
                  (n) => RadioListTile<int>(
                    value: n.id,
                    // ignore: deprecated_member_use
                    groupValue: _selectedNetworkId,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(n.name, style: const TextStyle(fontSize: 14)),
                    // ignore: deprecated_member_use
                    onChanged: _applying
                        ? null
                        : (value) => setState(() {
                              _selectedNetworkId = value;
                              _errorCode = null;
                              _errorFallback = null;
                            }),
                  ),
                ),

              RadioListTile<int>(
                value: _newNetworkValue,
                // ignore: deprecated_member_use
                groupValue: _selectedNetworkId,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.networks.isEmpty
                      ? l10n.reassignCreateNetwork
                      : l10n.reassignNewNetwork,
                  style: const TextStyle(fontSize: 14),
                ),
                // ignore: deprecated_member_use
                onChanged: _applying
                    ? null
                    : (value) => setState(() {
                          _selectedNetworkId = value;
                          _errorCode = null;
                          _errorFallback = null;
                        }),
              ),

              if (_isNewNetwork) ...[
                const SizedBox(height: 4),
                TextField(
                  controller: _nameController,
                  enabled: !_applying,
                  decoration: InputDecoration(
                    labelText: l10n.reassignNetworkNameLabel,
                    hintText: l10n.reassignNetworkNameHint,
                    errorText: errorText,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _apply(),
                ),
              ],

              if (!_isNewNetwork && errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorText,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _applying ? null : _apply,
                  icon: _applying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _applying ? l10n.reassignApplying : l10n.reassignConfirm,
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
