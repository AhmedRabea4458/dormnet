import 'package:flutter/material.dart';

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
  String? _errorText;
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
        _errorText = 'Network name cannot be empty.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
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
          _errorText = e.message;
        });
      }
    } on NetworkValidationException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = e.message;
        });
      }
    } catch (e) {
      debugPrint('Add network failed: $e');
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Could not save the network. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      scrollable: true,
      title: Text(AppLocalizations.of(context).addNetworkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter a name to identify this network profile (e.g. Dorm WiFi, Library).',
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
              labelText: 'Network Name',
              hintText: 'e.g. Dorm WiFi',
              errorText: _errorText,
            ),
            onSubmitted: (_) => _handleSave(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context).commonCancel),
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
              : Text(AppLocalizations.of(context).commonSave),
        ),
      ],
    );
  }
}
