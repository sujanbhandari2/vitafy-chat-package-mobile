import 'package:flutter/material.dart';

class MessengerDeleteMessageDialog extends StatefulWidget {
  const MessengerDeleteMessageDialog({
    super.key,
    required this.onDeleteConfirmed,
  });

  final Future<void> Function() onDeleteConfirmed;

  @override
  State<MessengerDeleteMessageDialog> createState() =>
      MessengerDeleteMessageDialogState();
}

class MessengerDeleteMessageDialogState
    extends State<MessengerDeleteMessageDialog> {
  bool _deleting = false;

  Future<void> _onDeletePressed() async {
    setState(() => _deleting = true);
    try {
      await widget.onDeleteConfirmed();
      if (!mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _deleting = false);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Could not delete the message.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'Are you sure you want to delete this message? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: _deleting
                ? null
                : () => Navigator.of(context, rootNavigator: true).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: _deleting ? null : _onDeletePressed,
            child: _deleting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onError,
                    ),
                  )
                : const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
