import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../watchlist_controller.dart';

Future<void> showCreateWatchlistDialog(
  BuildContext context,
  WatchlistController controller,
) async {
  await _showNameDialog(
    context: context,
    title: 'New Watchlist',
    confirmLabel: 'Create',
    initialValue: '',
    onSubmit: controller.createWatchlist,
  );
}

Future<void> showRenameWatchlistDialog(
  BuildContext context,
  WatchlistController controller, {
  required String watchlistId,
  required String currentName,
}) async {
  await _showNameDialog(
    context: context,
    title: 'Rename Watchlist',
    confirmLabel: 'Save',
    initialValue: currentName,
    onSubmit: (name) => controller.renameWatchlist(watchlistId, name),
  );
}

Future<void> showDeleteWatchlistDialog(
  BuildContext context,
  WatchlistController controller, {
  required String watchlistId,
  required String name,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Delete Watchlist?'),
      content: Text(
        'Remove "$name" and its stock list? Your holdings and orders are not affected.',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.loss),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    controller.deleteWatchlist(watchlistId);
  }
}

Future<void> _showNameDialog({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  required String initialValue,
  required WatchlistActionResult Function(String name) onSubmit,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => _WatchlistNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialValue: initialValue,
      onSubmit: onSubmit,
    ),
  );
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialValue,
    required this.onSubmit,
  });

  final String title;
  final String confirmLabel;
  final String initialValue;
  final WatchlistActionResult Function(String name) onSubmit;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _textController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    final res = widget.onSubmit(_textController.text);
    if (res.success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _errorText = res.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: TextField(
        controller: _textController,
        autofocus: true,
        maxLength: WatchlistController.maxNameLength,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        decoration: InputDecoration(
          labelText: 'Watchlist name',
          hintText: 'e.g. Banking Leaders',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
