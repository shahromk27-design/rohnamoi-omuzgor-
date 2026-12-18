// lib/namuna/admin/admin_support_tab.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../chat/chat_files.dart';
import '../../chat/chat_models.dart';
import '../../chat/support_service.dart';
import '../../open_in_office.dart';
import '../../ui/chat/attach_sheet.dart' show allowedExtensions, maxAttachmentBytes;
import '../../ui/app_theme.dart';
import '../../ui/common.dart';
import '../namuna_cards.dart';

/// Ҷадвали «Мушовир»: саволҳои омӯзгорон ба маъмурият.
class AdminSupportTab extends StatelessWidget {
  const AdminSupportTab({required this.threads, super.key});
  final List<SupportThread> threads;

  @override
  Widget build(BuildContext context) {
    if (threads.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Ҳоло савол нест. Вақте ки омӯзгор ба «Мушовир» менависад, дар ин ҷо пайдо мешавад.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final t in threads)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SupportThreadPage(teacher: t.teacher),
                ),
              ),
              leading: CircleAvatar(
                backgroundColor: Tones.teal.bg(context),
                child: Text(
                  t.name.characters.first.toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Tones.teal.fg(context),
                  ),
                ),
              ),
              title: Text(
                [t.name, if (t.school.isNotEmpty) t.school].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${t.last.fromAdmin ? 'Шумо: ' : ''}${t.last.preview}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    shortDate(t.last.time),
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (t.unread > 0) ...[
                    const SizedBox(height: 4),
                    Badge(label: Text('${t.unread}')),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Саҳифаи «Мушовир» барои маъмурият (аз Чатҳо кушода мешавад).
class SupportInboxPage extends StatelessWidget {
  const SupportInboxPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Мушовир · саволҳои омӯзгорон')),
    body: StreamBuilder<List<SupportThread>>(
      stream: SupportService.watchThreads(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Пайваст нашуд. Интернетро санҷед.'));
        }
        final data = snap.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: AdminSupportTab(threads: data),
          ),
        );
      },
    ),
  );
}

/// Гуфтугӯ бо як омӯзгор: паёмҳо ва ҷавоб.
class SupportThreadPage extends StatefulWidget {
  const SupportThreadPage({required this.teacher, super.key});
  final String teacher;
  @override
  State<SupportThreadPage> createState() => _SupportThreadPageState();
}

class _SupportThreadPageState extends State<SupportThreadPage> {
  final input = TextEditingController();
  late final Stream<List<SupportThread>> stream = SupportService.watchThreads();
  bool sending = false;

  /// Охирин паёме, ки барояш «хонда шуд» фиристода шуд.
  int _markedUpTo = -1;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send({ChatAttachment? file}) async {
    final text = input.text.trim();
    if ((text.isEmpty && file == null) || sending) return;
    setState(() => sending = true);
    await runAction(context, () async {
      await SupportService.reply(widget.teacher, text, file: file);
      input.clear();
    });
    if (mounted) setState(() => sending = false);
  }

  /// Файл аз компютер (Word, Excel, PDF, расм) ба омӯзгор.
  Future<void> attach() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: true,
    );
    final f = result?.files.firstOrNull;
    final bytes = f?.bytes;
    if (f == null || bytes == null || !mounted) return;
    if (bytes.length > maxAttachmentBytes) {
      message(context, 'Файл аз 20 МБ калон аст.');
      return;
    }
    await send(file: ChatAttachment(f.name, bytes));
  }

  Future<void> openFile(ChatAttachment file) => runAction(context, () async {
    final bytes = await ChatFiles.bytesOf(file);
    final opened = await openInOffice(file.name, bytes);
    if (mounted && !opened) message(context, 'Файл боргирӣ шуд.');
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<List<SupportThread>>(
    stream: stream,
    builder: (context, snap) {
      final thread = snap.data
          ?.where((t) => t.teacher == widget.teacher)
          .firstOrNull;
      if (thread != null &&
          thread.unread > 0 &&
          _markedUpTo != thread.last.id) {
        _markedUpTo = thread.last.id;
        SupportService.markReadByAdmin(widget.teacher).catchError((Object _) {});
      }
      final messages = thread?.messages ?? const <SupportMessage>[];
      return Scaffold(
        appBar: AppBar(
          title: Text(
            thread == null
                ? 'Гуфтугӯ'
                : [
                    thread.name,
                    if (thread.school.isNotEmpty) thread.school,
                  ].join(' · '),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, i) =>
                    _bubble(context, messages[messages.length - 1 - i]),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Файл аз компютер',
                      onPressed: sending ? null : attach,
                      icon: const Icon(Icons.attach_file_rounded),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: TextField(
                        controller: input,
                        minLines: 1,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          hintText: 'Ҷавоб ба омӯзгор…',
                        ),
                        onSubmitted: (_) => send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Фиристодан',
                      onPressed: sending ? null : () => send(),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _bubble(BuildContext context, SupportMessage m) {
    final mine = m.fromAdmin;
    final tone = mine ? Tones.blue : Tones.teal;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: tone.bg(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.senderName,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tone.fg(context),
              ),
            ),
            const SizedBox(height: 2),
            if (m.file case final file?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ActionChip(
                  avatar: const Icon(Icons.attach_file_rounded, size: 18),
                  label: Text('${file.name} · ${file.sizeText}'),
                  onPressed: () => openFile(file),
                ),
              ),
            if (m.body.isNotEmpty)
              SelectableText(m.body, style: TextStyle(color: tone.fg(context))),
            const SizedBox(height: 4),
            Text(
              '${shortDate(m.time)}${mine ? (m.readByTeacher ? ' · хонда шуд' : ' · фиристода шуд') : ''}',
              style: TextStyle(fontSize: 11, color: tone.fg(context)),
            ),
          ],
        ),
      ),
    );
  }
}
