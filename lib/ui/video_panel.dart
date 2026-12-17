// lib/ui/video_panel.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data.dart';
import 'ai_panel.dart';
import 'common.dart';
import 'dialogs.dart';

class VideoPanel extends StatefulWidget {
  const VideoPanel(this.store, {super.key});
  final Workspace store;
  @override
  State<VideoPanel> createState() => _VideoPanelState();
}

class _VideoPanelState extends State<VideoPanel> {
  final zoom = TextEditingController();
  final host = TextEditingController(text: 'https://meet.jit.si');
  final room = TextEditingController();
  bool busy = false;
  Uri? invitation;
  @override
  void dispose() {
    zoom.dispose();
    host.dispose();
    room.dispose();
    super.dispose();
  }

  Uri classroom() {
    final origin = Uri.tryParse(host.text.trim());
    if (origin == null ||
        origin.scheme != 'https' ||
        origin.host.isEmpty ||
        origin.userInfo.isNotEmpty ||
        origin.pathSegments.where((s) => s.isNotEmpty).isNotEmpty ||
        origin.hasQuery ||
        origin.hasFragment) {
      throw const FormatException(
        'Суроғаи асосии HTTPS-и сервери видеоро ворид кунед.',
      );
    }
    final name = room.text.trim().isNotEmpty
        ? room.text.trim()
        : 'Rohnamoi-${Record.create(12, '', '', {}).id}';
    if (!RegExp(r'^[a-zA-Z0-9_-]{4,100}$').hasMatch(name)) {
      throw const FormatException(
        'Рамзи дарс бояд 4–100 ҳарфи лотинӣ, рақам, - ё _ дошта бошад.',
      );
    }
    room.text = name;
    return origin.replace(pathSegments: [name]);
  }

  Future<void> createZoom() async {
    if (busy) return;
    if (widget.store.endpoint.isEmpty) {
      message(context, 'Аввал серверро дар Танзимот пайваст кунед.');
      return;
    }
    final topic = await ask(context, 'Эҷоди ҷаласаи Zoom', 'Мавзӯъ');
    if (topic == null || topic.trim().isEmpty || !mounted) return;
    final token = await ask(
      context,
      'Эҷоди ҷаласаи Zoom',
      'Рамзи сервер',
      secret: true,
    );
    if (token == null || token.isEmpty || !mounted) return;
    setState(() => busy = true);
    await runAction(context, () async {
      final data = await backend(widget.store, '/api/zoom', token, {
        'topic': topic.trim(),
      });
      final join = zoomLink(data['join_url'] as String);
      final start = zoomLink(data['start_url'] as String);
      if (!mounted) return;
      setState(() => invitation = join);
      zoom.text = join.toString();
      if (await confirm(
            context,
            'Ҷаласаи Zoom омода аст',
            'Ҳамчун мизбон ҷаласаро ҳозир оғоз мекунед?',
          ) &&
          mounted) {
        await openLink(start);
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      heading('Видеоонлайн'),
      const SizedBox(height: 12),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('Дарси видеоӣ'),
            const SizedBox(height: 10),
            const Text(
              'Бо пайванди Jitsi дар браузер дарс кушоед. Омӯзгор метавонад дар сервери интихобшуда ба ҳисоб ниёз дошта бошад.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: host,
              decoration: const InputDecoration(labelText: 'Сервери Jitsi'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: room,
              decoration: const InputDecoration(
                labelText: 'Рамзи дарс',
                hintText: 'Барои сохтани рамз холӣ монед',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => runAction(context, () async {
                    final link = classroom();
                    setState(() => invitation = link);
                    await openLink(link);
                  }),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Кушодани дарс'),
                ),
                OutlinedButton(
                  onPressed: () => runAction(context, () async {
                    final link = classroom();
                    setState(() => invitation = link);
                  }),
                  child: const Text('Омода кардани даъват'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('Zoom'),
            const SizedBox(height: 10),
            TextField(
              controller: zoom,
              decoration: const InputDecoration(
                labelText: 'Рақами ҷаласа ё пайванди Zoom',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => runAction(context, () async {
                    final link = zoomLink(zoom.text);
                    setState(() => invitation = link);
                    await openLink(link);
                  }),
                  child: const Text('Пайвастан ба Zoom'),
                ),
                OutlinedButton(
                  onPressed: busy ? null : createZoom,
                  child: const Text('Эҷоди ҷаласаи Zoom'),
                ),
                OutlinedButton(
                  onPressed: () => runAction(context, () async {
                    final link = zoomLink(zoom.text);
                    setState(() => invitation = link);
                  }),
                  child: const Text('Омода кардани даъват'),
                ),
              ],
            ),
          ],
        ),
      ),
      if (invitation != null) ...[
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('Пайванди даъват'),
              SelectableText(invitation.toString()),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: invitation.toString()),
                      );
                      if (context.mounted) {
                        message(context, 'Пайванд нусхабардорӣ шуд.');
                      }
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Нусха'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        shareDialog(context, 'Даъват ба дарс\n$invitation'),
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('WhatsApp'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
