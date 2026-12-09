import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/services/watchlist_rules.dart';

/// Create/rename dialog with live inline validation. Returns the entered
/// name, or null if cancelled.
class WatchlistNameDialog extends StatefulWidget {
  const WatchlistNameDialog({
    super.key,
    required this.title,
    required this.existing,
    this.initialName = '',
    this.excludingId,
  });

  final String title;
  final List<Watchlist> existing;
  final String initialName;
  final String? excludingId;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<Watchlist> existing,
    String initialName = '',
    String? excludingId,
  }) =>
      showDialog<String>(
        context: context,
        builder: (_) => WatchlistNameDialog(
          title: title,
          existing: existing,
          initialName: initialName,
          excludingId: excludingId,
        ),
      );

  @override
  State<WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<WatchlistNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName)
    ..selection =
        TextSelection(baseOffset: 0, extentOffset: widget.initialName.length);
  String? _error;
  bool _touched = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate() => WatchlistRules.nameError(
      _controller.text, widget.existing,
      excludingId: widget.excludingId);

  void _submit() {
    final error = _validate();
    if (error != null) {
      setState(() {
        _touched = true;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: WatchlistRules.maxNameLength,
        textCapitalization: TextCapitalization.words,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.allow(
              RegExp(AppConfig.watchlistNameAllowedChars)),
        ],
        decoration: InputDecoration(
          labelText: AppStrings.watchlistNameLabel,
          errorText: _touched ? _error : null,
        ),
        onChanged: (_) => setState(() {
          _touched = true;
          _error = _validate();
        }),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
            onPressed: _submit, child: const Text(AppStrings.save)),
      ],
    );
  }
}
