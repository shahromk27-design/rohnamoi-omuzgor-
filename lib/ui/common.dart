// lib/ui/common.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Рангҳо, номи моҳу рӯзҳо ва виҷетҳои умумӣ, ки дар ҳама саҳифаҳо истифода мешаванд.
const blue = Color(0xff1677ff);
const gold = Color(0xffe7c27c);
const holidayRed = Color(0xffe5484d);

const dayNames = ['Дш', 'Сш', 'Чш', 'Пш', 'Ҷм', 'Шн', 'Як'];
const monthNames = [
  'Январ',
  'Феврал',
  'Март',
  'Апрел',
  'Май',
  'Июн',
  'Июл',
  'Август',
  'Сентябр',
  'Октябр',
  'Ноябр',
  'Декабр',
];

void message(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<void> runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on FormatException catch (error) {
    if (context.mounted) message(context, error.message);
  } catch (_) {
    if (context.mounted) {
      message(context, 'Амал иҷро нашуд. Файл ё танзимотро санҷед.');
    }
  }
}

Future<void> openLink(Uri uri) async {
  if (!await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  )) {
    throw const FormatException('Кушодани пайванд имкон надошт.');
  }
}

class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: .65),
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

class CenteredList extends StatelessWidget {
  const CenteredList({required this.children, super.key});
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

Color accent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? gold
    : const Color(0xff795416);

Widget heading(String text) => Text(
  text,
  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
);

IconData iconFor(int id) => switch (id) {
  7 => Icons.description_outlined,
  8 => Icons.folder_outlined,
  9 || 19 || 35 => Icons.bar_chart_rounded,
  12 => Icons.calendar_month_outlined,
  22 => Icons.email_outlined,
  25 => Icons.menu_book,
  30 || 31 || 32 => Icons.computer_rounded,
  33 => Icons.quiz_outlined,
  34 => Icons.code,
  37 => Icons.edit_document,
  _ => Icons.article_outlined,
};
