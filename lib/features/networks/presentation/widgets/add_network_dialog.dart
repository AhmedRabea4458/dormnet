import 'package:flutter/material.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/networks_repository.dart';
import '../cubit/networks_cubit.dart';

class AddNetworkDialog extends StatefulWidget {
  /// Feature state manager: the save goes through
  /// [NetworksCubit.addNetwork], which validates and refreshes the list.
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
  String? _fallbackError;
  bool _isSaving = false;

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
    final name = _textController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorCode = AppErrorCode.networkNameEmpty;
        _errorDetail = null;
        _fallbackError = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorCode = null;
      _errorDetail = null;
      _fallbackError = null;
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
          _errorCode = e.code ?? AppErrorCode.networkDuplicate;
          _errorDetail = e.detail ?? name;
          _fallbackError = e.message;
        });
      }
    } on NetworkValidationException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorCode = e.code ?? AppErrorCode.networkNameEmpty;
          _errorDetail = null;
          _fallbackError = e.message;
        });
      }
    } catch (e) {
      debugPrint('Add network failed: $e');
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorCode = AppErrorCode.networkSaveFailed;
          _errorDetail = null;
          _fallbackError = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final errorText = (_errorCode != null || _fallbackError != null)
        ? localizeAppError(
            l10n,
            _errorCode,
            detail: _errorDetail,
            fallbackMessage: _fallbackError,
          )
        : null;

    return AlertDialog(
      title: Text(l10n.addNetworkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.addNetworkDescription,
            style: const TextStyle(fontSize: 13, color: Colors.grey),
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
              border: const OutlineInputBorder(),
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
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(l10n.commonSave),
        ),
      ],
    );
  }
}
