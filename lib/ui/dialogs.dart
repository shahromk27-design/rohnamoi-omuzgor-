// lib/ui/dialogs.dart
import 'package:flutter/material.dart';
import '../data.dart';
import 'common.dart';

Future<String?> ask(
  BuildContext context,
  String title,
  String label, {
  String initial = '',
  bool secret = false,
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(title, label, initial, secret),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.label, this.initial, this.secret);
  final String title, label, initial;
  final bool secret;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: controller,
      autofocus: true,
      obscureText: widget.secret,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (_) => Navigator.pop(context, controller.text),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Бекор кардан'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, controller.text),
        child: const Text('Идома'),
      ),
    ],
  );
}

Future<bool> confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Бекор кардан'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Тасдиқ'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> shareDialog(BuildContext context, String content) async {
  final phone = await ask(context, 'WhatsApp', 'Рақами байналмилалии гиранда');
  if (phone == null || !context.mounted) return;
  final edit = await ask(
    context,
    'Матни WhatsApp',
    'Матни ирсолшаванда',
    initial: content,
  );
  if (edit == null || !context.mounted) return;
  await runAction(context, () async {
    final link = whatsappLink(phone, edit);
    await openLink(link);
  });
}
