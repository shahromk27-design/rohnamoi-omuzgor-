// lib/live/live_editor.dart
import 'package:flutter/material.dart';
import 'live_lesson.dart';
import 'live_store.dart';
import 'zoom_launcher.dart';
import 'live_ui.dart';

/// Эҷод ё таҳрири дарси зинда (барои admin ва директор).
class LiveEditor extends StatefulWidget {
  const LiveEditor({required this.store, this.lesson, this.hostName = '', super.key});
  final LiveStore store;
  final LiveLesson? lesson;
  final String hostName;
  @override
  State<LiveEditor> createState() => _LiveEditorState();
}

const audiences = ['Ҳама', 'Омӯзгорон', 'Хонандагон', 'Маъмурият', 'Волидайн'];
const durations = [30, 40, 45, 60, 90];

/// Танзимоти Zoom: (калид, ном, тавзеҳ, пешфарз).
const zoomOptions = <(String, String, String, bool)>[
  ('waiting_room', 'Утоқи интизорӣ', 'Иштирокчиён то иҷозати баранда интизор мешаванд', true),
  ('join_before_host', 'Ворид шудан пеш аз баранда', 'Иштирокчиён метавонанд пеш аз шумо ворид шаванд', false),
  ('mute_upon_entry', 'Микрофон хомӯш ҳангоми ворид', 'Ҳама бо микрофони хомӯш ворид мешаванд', true),
  ('host_video', 'Видеои баранда', 'Камераи шумо ҳангоми оғоз кушода мешавад', true),
  ('participant_video', 'Видеои иштирокчиён', 'Камераи иштирокчиён ҳангоми ворид кушода мешавад', false),
  ('local_recording', 'Сабти худкор', 'Дарс дар компютери баранда сабт мешавад', false),
];

class _LiveEditorState extends State<LiveEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.lesson?.title ?? '');
  late final description = TextEditingController(text: widget.lesson?.description ?? '');
  late final link = TextEditingController(text: widget.lesson?.zoomLink ?? '');
  late final passcode = TextEditingController(text: widget.lesson?.passcode ?? '');
  late final host = TextEditingController(text: widget.lesson?.host ?? widget.hostName);
  late DateTime start = widget.lesson?.startsAt ?? _nextSlot();
  late int minutes = widget.lesson?.minutes ?? 40;
  late String audience = widget.lesson?.audience ?? 'Ҳама';
  bool saving = false;
  late bool auto = widget.store.canAuto && (widget.lesson == null || widget.lesson!.isAuto);
  late final Map<String, bool> zoomSettings = {
    for (final (key, _, _, def) in zoomOptions)
      key: widget.lesson?.settings[key] is bool ? widget.lesson!.settings[key] as bool : def,
  };

  static DateTime _nextSlot() {
    final n = DateTime.now().add(const Duration(minutes: 30));
    return DateTime(n.year, n.month, n.day, n.hour, n.minute < 30 ? 30 : 0)
        .add(Duration(hours: n.minute < 30 ? 0 : 1));
  }

  @override
  void dispose() {
    for (final c in [title, description, link, passcode, host]) {
      c.dispose();
    }
    super.dispose();
  }

  ZoomInfo? get zoom => parseZoom(link.text, passcode: passcode.text);

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: start.isBefore(now) ? now : start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d != null) setState(() => start = DateTime(d.year, d.month, d.day, start.hour, start.minute));
  }

  Future<void> pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) setState(() => start = DateTime(start.year, start.month, start.day, t.hour, t.minute));
  }

  LiveLesson _draft() => LiveLesson(
    id: widget.lesson?.id ?? LiveStore.newId(),
    title: title.text.trim(),
    description: description.text.trim(),
    zoomLink: widget.lesson?.zoomLink ?? '',
    passcode: widget.lesson?.passcode ?? '',
    startsAt: start,
    minutes: minutes,
    audience: audience,
    host: host.text.trim(),
    zoomMeetingId: widget.lesson?.zoomMeetingId ?? '',
    settings: Map<String, dynamic>.from(zoomSettings),
  );

  Future<void> saveAuto({bool startNow = false}) async {
    if (!form.currentState!.validate()) return;
    if (startNow) start = DateTime.now();
    setState(() => saving = true);
    await liveRun(context, () async {
      final draft = _draft();
      if (widget.lesson == null) {
        final created = await widget.store.createAuto(draft);
        if (startNow) {
          final url = await widget.store.startUrl(created.id);
          await openZoomStart(url);
        }
      } else {
        await widget.store.updateAuto(draft);
      }
      if (mounted) Navigator.pop(context, true);
    });
    if (mounted) setState(() => saving = false);
  }

  Future<void> save() async {
    if (auto) return saveAuto();
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    await liveRun(context, () async {
      final base = widget.lesson ??
          LiveLesson(
            id: LiveStore.newId(),
            title: '',
            description: '',
            zoomLink: '',
            passcode: '',
            startsAt: start,
            minutes: minutes,
            audience: audience,
            host: '',
          );
      await widget.store.save(
        base.copyWith(
          title: title.text.trim(),
          description: description.text.trim(),
          zoomLink: link.text.trim(),
          passcode: passcode.text.trim(),
          startsAt: start,
          minutes: minutes,
          audience: audience,
          host: host.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    });
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson == null ? 'Дарси зиндаи нав' : 'Таҳрири дарс')),
      body: Form(
        key: form,
        child: LiveCenteredList(
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Дар бораи дарс'),
                    TextFormField(
                      controller: title,
                      decoration: const InputDecoration(labelText: 'Номи дарс', hintText: 'Масалан: Шӯрои омӯзгорон'),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Номи дарсро нависед' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: description,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Тавсиф (ихтиёрӣ)', hintText: 'Мавзӯъ, рӯзнома, чиро омода кунанд'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: host,
                      decoration: const InputDecoration(labelText: 'Баранда', hintText: 'Ном ва насаб'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Вохӯрии Zoom'),
                    if (widget.store.canAuto && widget.lesson == null)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: auto,
                        onChanged: (v) => setState(() => auto = v),
                        title: const Text(
                          'Сохтани худкор дар Zoom',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Барнома вохӯриро худаш месозад: пайванд ва рамз лозим нест'),
                      ),
                    if (auto) ...[
                      if (widget.lesson?.isAuto ?? false)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Вохӯрии Zoom: ${widget.lesson!.zoom?.prettyId ?? widget.lesson!.zoomMeetingId}',
                            style: TextStyle(color: LiveTones.teal.fg(context), fontWeight: FontWeight.w700),
                          ),
                        ),
                      for (final (key, name, hint, _) in zoomOptions)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          value: zoomSettings[key] ?? false,
                          onChanged: (v) => setState(() => zoomSettings[key] = v),
                          title: Text(name),
                          subtitle: Text(hint),
                        ),
                    ] else ...[
                    Text(
                      'Дар Zoom вохӯрӣ созед ва пайванди онро дар ин ҷо гузоред. Ё рақами вохӯрӣ ва рамзро нависед.',
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => liveRun(
                          context,
                          () => liveOpenLink(Uri.parse('https://zoom.us/meeting/schedule')),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Сохтани вохӯрӣ дар Zoom'),
                      ),
                    ),
                    TextFormField(
                      controller: link,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Пайванди Zoom ё рақами вохӯрӣ',
                        hintText: 'https://us05web.zoom.us/j/812... ё 812 3456 7890',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                      validator: (_) => zoom == null ? 'Пайванд ё рақами дурусти Zoom нест' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passcode,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Рамзи вохӯрӣ (Passcode)',
                        prefixIcon: Icon(Icons.key_rounded),
                      ),
                    ),
                    if (zoom case final z?) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: LiveTones.teal.bg(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_rounded, color: LiveTones.teal.fg(context)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ID: ${z.prettyId}${passcode.text.trim().isNotEmpty ? '  ·  Рамз: ${passcode.text.trim()}' : ''}',
                                style: TextStyle(color: LiveTones.teal.fg(context), fontWeight: FontWeight.w700),
                              ),
                            ),
                            TextButton(
                              onPressed: () => liveRun(context, () => openZoom(z)),
                              child: const Text('Санҷиш'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Вақт'),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: pickDate,
                            icon: const Icon(Icons.event_rounded),
                            label: Text('${start.day} ${liveMonthNames[start.month - 1].toLowerCase()} ${start.year}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: pickTime,
                            icon: const Icon(Icons.schedule_rounded),
                            label: Text(formatTime(start)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('Давомнокӣ', style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in durations)
                          ChoiceChip(
                            label: Text('$m дақ'),
                            selected: minutes == m,
                            onSelected: (_) => setState(() => minutes = m),
                          ),
                      ],
                    ),
                    if (minutes > 40) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Дар нақшаи ройгони Zoom вохӯрӣ баъд аз 40 дақиқа қатъ мешавад.',
                        style: TextStyle(color: LiveTones.amber.fg(context), fontSize: 12.5),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text('Барои кӣ', style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in audiences)
                          ChoiceChip(
                            label: Text(a),
                            selected: audience == a,
                            onSelected: (_) => setState(() => audience = a),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (auto && widget.lesson == null) ...[
              FilledButton.icon(
                onPressed: saving ? null : () => saveAuto(startNow: true),
                style: FilledButton.styleFrom(backgroundColor: LiveColors.urgent),
                icon: const Icon(Icons.videocam_rounded),
                label: const Text('Ҳозир оғоз кардан'),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              onPressed: saving ? null : save,
              icon: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.campaign_rounded),
              label: Text(
                widget.lesson != null
                    ? 'Нигоҳ доштан'
                    : auto
                    ? 'Ба нақша гузоштан'
                    : 'Нашр кардан',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.store.isCloud
                  ? 'Баъд аз нашр дарс дар саҳифаи асосии ҳамаи корбарон пайдо мешавад.'
                  : 'Supabase пайваст нест: дарс танҳо дар ҳамин дастгоҳ нигоҳ дошта мешавад.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
  );
}
