// lib/live/live_ui.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class LiveColors {
  static const navy = Color(0xff0C447C);
  static const blue = Color(0xff185FA5);
  static const sky = Color(0xffB5D4F4);
  static const gold = Color(0xffFAC775);
  static const urgent = Color(0xffA32D2D);
}

class LiveTone {
  const LiveTone(this.light, this.lightFg, this.dark, this.darkFg);
  final Color light, lightFg, dark, darkFg;
  bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  Color bg(BuildContext c) => _dark(c) ? dark : light;
  Color fg(BuildContext c) => _dark(c) ? darkFg : lightFg;
}

class LiveTones {
  static const blue = LiveTone(Color(0xffE6F1FB), Color(0xff185FA5), Color(0xff0C2F52), Color(0xff85B7EB));
  static const teal = LiveTone(Color(0xffE1F5EE), Color(0xff0F6E56), Color(0xff0A3A2E), Color(0xff5DCAA5));
  static const amber = LiveTone(Color(0xffFAEEDA), Color(0xff854F0B), Color(0xff3E2A08), Color(0xffEF9F27));
  static const purple = LiveTone(Color(0xffEEEDFE), Color(0xff534AB7), Color(0xff28245A), Color(0xffAFA9EC));
  static const red = LiveTone(Color(0xffFCEBEB), Color(0xffA32D2D), Color(0xff4A1616), Color(0xffF09595));
}

const liveMonthNames = [
  'Январ', 'Феврал', 'Март', 'Апрел', 'Май', 'Июн',
  'Июл', 'Август', 'Сентябр', 'Октябр', 'Ноябр', 'Декабр',
];

void liveMessage(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<void> liveRun(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } on FormatException catch (error) {
    if (context.mounted) liveMessage(context, error.message);
  } catch (_) {
    if (context.mounted) liveMessage(context, 'Амал иҷро нашуд. Интернет ё маълумотро санҷед.');
  }
}

Future<void> liveOpenLink(Uri uri) async {
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank')) {
    throw const FormatException('Кушодани пайванд имкон надошт.');
  }
}

Future<bool> liveConfirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Бекор')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ҳа')),
        ],
      ),
    ) ??
    false;

/// Матнро ба WhatsApp мефиристад (рақам ихтиёрӣ: бе рақам WhatsApp худаш интихоб мепурсад).
Future<void> liveShareWhatsApp(BuildContext context, String text) async {
  final phone = TextEditingController();
  final send = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Фиристодан ба WhatsApp'),
      content: TextField(
        controller: phone,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(
          labelText: 'Рақам (ихтиёрӣ)',
          hintText: '992901234567',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Бекор')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Фиристодан')),
      ],
    ),
  );
  final digits = phone.text.replaceAll(RegExp(r'\D'), '');
  phone.dispose();
  if (send != true || !context.mounted) return;
  final uri = Uri.https('wa.me', digits.isEmpty ? '/' : '/$digits', {'text': text});
  await liveRun(context, () => liveOpenLink(uri));
}

class LiveCenteredList extends StatelessWidget {
  const LiveCenteredList({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(padding: const EdgeInsets.all(16), children: children),
      ),
    ),
  );
}
