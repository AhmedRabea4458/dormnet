import 'package:flutter/material.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/networks_repository.dart';
import '../cubit/networks_cubit.dart';

class AddNetworkDialog extends StatefulWidget {
  final NetworksCubit networksCubit;
  final String? initialName;

  const AddNetworkDialog({
    super.key,
    required this.networksCubit,
    this.initialName,
  });

  @override
  State<AddNetworkDialog> createState() => _AddNetworkDialogState();
}

class _AddNetworkDialogState extends State<AddNetworkDialog> {
  late final TextEditingController _textController;
  AppErrorCode? _errorCode;
  String? _errorDetail;
  String? _errorFallback;
  bool _isSaving = false;

  void _clearError() {
    _errorCode = null;
    _errorDetail = null;
    _errorFallback = null;
  }

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialName ?? '');
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    final name = _textController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorCode = AppErrorCode.networkNameEmpty;
        _errorDetail = null;
        _errorFallback = l10n.errorNetworkNameEmpty;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _clearError();
    });

    try {
      final created = await widget.networksCubit.addNetwork(name);
      if (mounted) {
        Navigator.of(context).pop(created);
      }
    } on DuplicateNetworkException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorCode = e.code;
          _errorDetail = e.detail ?? name;
          _errorFallback = l10n.errorNetworkDuplicate(e.detail ?? name);
        });
      }
    } on NetworkValidationException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorCode = e.code;
          _errorDetail = null;
          _errorFallback = l10n.addNetworkSaveFailed;
        });
      }
    } catch (e) {
      debugPrint('Add network failed: $e');
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorCode = AppErrorCode.networkSaveFailed;
          _errorDetail = null;
          _errorFallback = l10n.addNetworkSaveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final errorText = (_errorCode != null ||
            _errorDetail != null ||
            _errorFallback != null)
        ? localizeAppError(
            l10n,
            _errorCode,
            detail: _errorDetail,
            fallbackMessage: _errorFallback,
          )
        : null;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.addNetworkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.addNetworkDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            autofocus: true,
            enabled: !_isSaving,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.addNetworkNameLabel,
              hintText: l10n.addNetworkNameHint,
              errorText: errorText,
            ),
            onSubmitted: (_) => _handleSave(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _handleSave,
          child: _isSaving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.onPrimary,
                  ),
                )
              : Text(l10n.commonSave),
        ),
      ],
    );
  }
}
