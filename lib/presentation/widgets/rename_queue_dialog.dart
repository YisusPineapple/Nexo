import 'package:flutter/material.dart';

/// Displays a rename dialog that owns its [TextEditingController] lifecycle so
/// disposal only runs after the route exit animation completes.
Future<String?> showRenameQueueDialog(
  BuildContext context, {
  required String initialText,
  String hintText = 'Custom name (blank for default)',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _RenameQueueDialog(
      initialText: initialText,
      hintText: hintText,
    ),
  );
}

class _RenameQueueDialog extends StatefulWidget {
  const _RenameQueueDialog({
    required this.initialText,
    required this.hintText,
  });

  final String initialText;
  final String hintText;

  @override
  State<_RenameQueueDialog> createState() => _RenameQueueDialogState();
}

class _RenameQueueDialogState extends State<_RenameQueueDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename Queue'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: widget.hintText,
        ),
        onSubmitted: (val) => Navigator.pop(context, val),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
