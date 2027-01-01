import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../features/networks/data/repositories/networks_repository.dart';
import '../../../../features/sessions/data/repositories/reassignment_repository.dart';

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
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: NetScopeTokens.sheetTopBorderRadius,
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
  String? _error;

  bool get _isNewNetwork => _selectedNetworkId == _newNetworkValue;

  @override
  void initState() {
    super.initState();
    _selectedNetworkId = widget.networks.isNotEmpty
        ? widget.networks.first.id
        : _newNetworkValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_applying) return;

    var targetId = _selectedNetworkId;
    String? targetName;

    if (_isNewNetwork) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        setState(() => _error = 'Enter a name for the new network.');
        return;
      }
      targetName = name;
    } else {
      final network =
          widget.networks.where((n) => n.id == targetId).firstOrNull;
      if (network == null) {
        setState(() => _error = 'Select a saved network.');
        return;
      }
      targetId = network.id;
      targetName = network.name;
    }

    setState(() {
      _applying = true;
      _error = null;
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
      setState(() {
        _applying = false;
        _error = 'A network with this name already exists.';
      });
    } on NetworkValidationException catch (e) {
      setState(() {
        _applying = false;
        _error = e.message;
      });
    } on ReassignmentException catch (e) {
      setState(() {
        _applying = false;
        _error = e.message;
      });
    } catch (e) {
      setState(() {
        _applying = false;
        _error = 'Could not reassign: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final count = widget.sessionIds.length;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          NetScopeTokens.pageHorizontalMargin,
          16,
          NetScopeTokens.pageHorizontalMargin,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.swap_horiz_rounded,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reassign $count ${count == 1 ? 'session' : 'sessions'}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _applying ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Cancel',
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Only the network label changes. Download, upload, total '
                'usage and timestamps stay exactly as measured.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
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
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      n.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    // ignore: deprecated_member_use
                    onChanged: _applying
                        ? null
                        : (value) => setState(() {
                              _selectedNetworkId = value;
                              _error = null;
                            }),
                  ),
                ),

              RadioListTile<int>(
                value: _newNetworkValue,
                // ignore: deprecated_member_use
                groupValue: _selectedNetworkId,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  widget.networks.isEmpty
                      ? 'Create a network'
                      : 'New network…',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                  ),
                ),
                // ignore: deprecated_member_use
                onChanged: _applying
                    ? null
                    : (value) => setState(() {
                          _selectedNetworkId = value;
                          _error = null;
                        }),
              ),

              if (_isNewNetwork) ...[
                const SizedBox(height: 4),
                TextField(
                  controller: _nameController,
                  enabled: !_applying,
                  decoration: InputDecoration(
                    labelText: 'Network name',
                    hintText: 'e.g. Hostel WiFi',
                    errorText: _error,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _apply(),
                ),
              ],

              if (!_isNewNetwork && _error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ],

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _applying ? null : _apply,
                  icon: _applying
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label:
                      Text(_applying ? 'Applying…' : 'Confirm reassignment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
