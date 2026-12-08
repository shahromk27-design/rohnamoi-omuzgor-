// lib/ui/home_view.dart
import 'package:flutter/material.dart';
import '../data.dart';
import 'calendar_panel.dart';
import 'common.dart';
import 'dialogs.dart';

/// Мундариҷаи ҷадвали «Асосӣ»: банер, тугмаҳои зуд, ҳуҷҷати охирин, видео ва тақвим.
class HomeView extends StatelessWidget {
  const HomeView({
    required this.store,
    required this.wide,
    required this.onOpenSection,
    required this.onNewLesson,
    required this.onEditRecord,
    required this.onGoto,
    required this.onReports,
    super.key,
  });
  final Workspace store;
  final bool wide;
  final Future<void> Function(int id) onOpenSection;
  final VoidCallback onNewLesson;
  final void Function(Record record) onEditRecord;
  final void Function(int page) onGoto;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final main = [
      banner(),
      const SizedBox(height: 15),
      Row(
        children: [
          Expanded(child: heading('Бахшҳои асосӣ')),
          TextButton(
            onPressed: () => onGoto(1),
            child: const Text('Ҳамаи бахшҳо'),
          ),
        ],
      ),
      const SizedBox(height: 7),
      quickGrid(),
      const SizedBox(height: 20),
      heading('Ҳуҷҷатҳои охирин'),
      const SizedBox(height: 8),
      recent(context),
    ];
    final extras = [
      videoCard(context),
      const SizedBox(height: 14),
      CalendarPanel(store, onOpen: () => onOpenSection(12)),
    ];
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...main, const SizedBox(height: 14), ...extras],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: main,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: extras,
          ),
        ),
      ],
    );
  }

  Widget banner() => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/classroom.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xff111215),
                  const Color(0xff111215).withValues(alpha: .91),
                  const Color(0xff111215).withValues(alpha: .12),
                ],
                stops: const [0, .46, 1],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            wide ? 30 : 18,
            wide ? 44 : 25,
            12,
            wide ? 44 : 25,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Панели омӯзгор',
                style: TextStyle(
                  fontSize: wide ? 42 : 29,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              if (wide)
                const Text(
                  'Нақшаҳо, ҳуҷҷатҳо ва дарсҳо',
                  style: TextStyle(color: Color(0xffe1e0e3), fontSize: 18),
                ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: onNewLesson,
                    icon: const Icon(Icons.add),
                    label: const Text('Сохтани конспект'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onGoto(2),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Оғози дарс'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: const Color(0xdd212126),
                      side: const BorderSide(color: gold),
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget quickGrid() => LayoutBuilder(
    builder: (context, box) {
      final count = wide ? 3 : 2;
      const gap = 9.0;
      final width = (box.maxWidth - gap * (count - 1)) / count;
      final items = <(IconData, String, VoidCallback)>[
        (Icons.description_outlined, 'Нақша-конспект', () => onOpenSection(7)),
        (Icons.folder_outlined, 'Ҳуҷҷатҳо', () => onOpenSection(8)),
        (Icons.bar_chart_rounded, 'Ҳисоботҳо', onReports),
        (Icons.calendar_month_outlined, 'Тақвим', () => onOpenSection(12)),
        (Icons.quiz_outlined, 'Тестҳо', () => onOpenSection(33)),
        (Icons.menu_book_rounded, 'Китобхона', () => onOpenSection(25)),
        (Icons.code, 'Python', () => onOpenSection(34)),
        (Icons.videocam_outlined, 'Видеоонлайн', () => onGoto(2)),
        (Icons.auto_awesome, 'Зеҳни сунъӣ', () => onGoto(3)),
      ];
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (icon, label, tap) in items)
            quick(context, width, icon, label, tap),
        ],
      );
    },
  );

  Widget quick(
    BuildContext context,
    double width,
    IconData icon,
    String label,
    VoidCallback tap,
  ) => SizedBox(
    width: width,
    child: Panel(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: accent(context), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (width > 175) const Icon(Icons.chevron_right, size: 16),
            ],
          ),
        ),
      ),
    ),
  );

  Widget recent(BuildContext context) {
    final item = store.records.firstOrNull;
    if (item == null) {
      return const Panel(
        child: Text('Ҳуҷҷатҳои захирашуда дар ин ҷо пайдо мешаванд.'),
      );
    }
    return Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.description_outlined, color: blue),
        title: Text(item.title),
        onTap: () => onEditRecord(item),
        trailing: IconButton(
          tooltip: 'Мубодила дар WhatsApp',
          icon: const Icon(Icons.chat_outlined, color: Color(0xff35b966)),
          onPressed: () => shareDialog(context, item.asText()),
        ),
      ),
    );
  }

  Widget videoCard(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.videocam_outlined, color: accent(context)),
            const SizedBox(width: 8),
            Expanded(child: heading('Видеоонлайн')),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Дарси дохилӣ ё пайвастшавӣ ба Zoom'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => onGoto(2), child: const Text('Кушодан')),
      ],
    ),
  );
}
