// lib/live/live_view.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'live_card.dart';
import 'live_details.dart';
import 'live_editor.dart';
import 'live_lesson.dart';
import 'live_store.dart';
import 'zoom_guide.dart';
import 'zoom_launcher.dart';
import 'live_ui.dart';

/// Ҷадвали «Видеозанг»: дарсҳои зинда, ворид шудан бо пайванд ва эҷоди дарс.
class LiveView extends StatefulWidget {
  const LiveView({
    required this.store,
    required this.lessons,
    required this.canCreate,
    required this.hostName,
    super.key,
  });
  final LiveStore store;
  final List<LiveLesson> lessons;
  final bool canCreate;
  final String hostName;
  @override
  State<LiveView> createState() => _LiveViewState();
}

class _LiveViewState extends State<LiveView> {
  final joinLink = TextEditingController();
  final joinCode = TextEditingController();
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    joinLink.dispose();
    joinCode.dispose();
    super.dispose();
  }

  Future<void> create([LiveLesson? lesson]) => Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => LiveEditor(store: widget.store, lesson: lesson, hostName: widget.hostName),
    ),
  );

  void open(LiveLesson lesson) => showLiveDetails(
    context,
    lesson: lesson,
    canManage: widget.canCreate,
    onEdit: () => create(lesson),
    onDelete: () => liveRun(context, () => widget.store.remove(lesson.id, auto: lesson.isAuto)),
    onStart: widget.canCreate && lesson.isAuto ? () => startAsHost(lesson) : null,
  );

  Future<void> startAsHost(LiveLesson lesson) => liveRun(context, () async {
    final url = await widget.store.startUrl(lesson.id);
    await openZoomStart(url);
  });

  Future<void> join(LiveLesson lesson) => liveRun(context, () async {
    final z = lesson.zoom;
    if (z == null) throw const FormatException('Пайванди Zoom-и ин дарс нодуруст аст.');
    await openZoom(z);
  });

  Future<void> joinByLink() => liveRun(context, () async {
    final z = parseZoom(joinLink.text, passcode: joinCode.text);
    if (z == null) {
      throw const FormatException('Пайванди Zoom ё рақами вохӯриро (9–11 рақам) дуруст ворид кунед.');
    }
    await openZoom(z);
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final live = widget.lessons.where((l) => l.statusAt(now) == LiveStatus.live).toList();
    final upcoming = widget.lessons
        .where((l) => const [LiveStatus.upcoming, LiveStatus.soon].contains(l.statusAt(now)))
        .toList();
    final ended = widget.lessons.where((l) => l.statusAt(now) == LiveStatus.ended).toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Дарсҳои зинда', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            ),
            if (widget.canCreate)
              FilledButton.icon(
                onPressed: () => create(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Дарси нав'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Видео тавассути Zoom кушода мешавад. Дастурро дар поён бинед.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (!widget.store.isCloud) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LiveTones.amber.bg(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.cloud_off_rounded, color: LiveTones.amber.fg(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ҳолати санҷишӣ: дарсҳо танҳо дар ҳамин дастгоҳ нигоҳ дошта мешаванд. Барои фиристодан ба ҳама, бо Supabase ворид шавед.',
                    style: TextStyle(color: LiveTones.amber.fg(context), fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (live.isNotEmpty) ...[
          _title('Ҳозир зинда', live.length),
          for (final l in live)
            LiveLessonCard(
              lesson: l,
              now: now,
              onJoin: () => join(l),
              onOpen: () => open(l),
              onStart: widget.canCreate && l.isAuto ? () => startAsHost(l) : null,
            ),
          const SizedBox(height: 8),
        ],
        _title('Дарсҳои оянда', upcoming.length),
        if (upcoming.isEmpty)
          _empty(context)
        else
          for (final l in upcoming)
            LiveLessonCard(
              lesson: l,
              now: now,
              onJoin: () => join(l),
              onOpen: () => open(l),
              onStart: widget.canCreate && l.isAuto ? () => startAsHost(l) : null,
            ),
        const SizedBox(height: 16),
        _joinBox(context),
        const SizedBox(height: 16),
        ZoomGuide(forHost: widget.canCreate),
        if (ended.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ExpansionTile(
              key: const PageStorageKey<String>('live_ended_list'),
              shape: const Border(),
              collapsedShape: const Border(),
              leading: const Icon(Icons.history_rounded),
              title: Text('Гузашта (${ended.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
              children: [
                for (final l in ended.take(10))
                  ListTile(
                    title: Text(l.title),
                    subtitle: Text(formatLiveDate(l.startsAt)),
                    onTap: () => open(l),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _title(String text, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      count > 0 ? '$text ($count)' : text,
      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
    ),
  );

  Widget _empty(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: LiveTones.blue.bg(context), shape: BoxShape.circle),
            child: Icon(Icons.videocam_outlined, size: 30, color: LiveTones.blue.fg(context)),
          ),
          const SizedBox(height: 10),
          const Text('Дарси наздик нест', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            widget.canCreate
                ? 'Тугмаи «Дарси нав»-ро пахш кунед ва пайванди Zoom-ро гузоред.'
                : 'Вақте маъмурият дарси зинда эълон кунад, он дар ин ҷо ва дар саҳифаи асосӣ пайдо мешавад.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    ),
  );

  Widget _joinBox(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Ворид шудан бо пайванд ё рамз', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            'Агар пайванди Zoom-ро дар WhatsApp ё SMS гирифта бошед.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final linkField = TextField(
                controller: joinLink,
                decoration: const InputDecoration(
                  hintText: 'Пайванд ё ID: 812 3456 7890',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              );
              final codeField = TextField(
                controller: joinCode,
                decoration: const InputDecoration(hintText: 'Рамз', prefixIcon: Icon(Icons.key_rounded)),
              );
              final button = FilledButton.icon(
                onPressed: joinByLink,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Ворид шудан'),
              );
              if (box.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [linkField, const SizedBox(height: 10), codeField, const SizedBox(height: 10), button],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 3, child: linkField),
                  const SizedBox(width: 10),
                  Expanded(child: codeField),
                  const SizedBox(width: 10),
                  button,
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
