// lib/live/live_details.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'live_card.dart';
import 'live_lesson.dart';
import 'zoom_guide.dart';
import 'zoom_launcher.dart';
import 'live_ui.dart';

/// Варақаи поёнӣ бо маълумоти пурраи дарс, даъват ва амалҳо.
Future<void> showLiveDetails(
  BuildContext context, {
  required LiveLesson lesson,
  required bool canManage,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  VoidCallback? onStart,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) => _LiveDetails(
    lesson: lesson,
    canManage: canManage,
    onEdit: onEdit,
    onDelete: onDelete,
    onStart: onStart,
  ),
);

class _LiveDetails extends StatelessWidget {
  const _LiveDetails({
    required this.lesson,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
    this.onStart,
  });
  final LiveLesson lesson;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = lesson.statusAt(now);
    final zoom = lesson.zoom;
    final scheme = Theme.of(context).colorScheme;
    final invite = lesson.inviteText(formatLiveDate);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .75,
      maxChildSize: .95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              if (status == LiveStatus.live) ...[const LiveBadge(), const SizedBox(width: 8)],
              if (status == LiveStatus.ended)
                Text('Анҷом ёфт', style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 6),
          Text(lesson.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          _info(context, Icons.event_rounded, formatLiveDate(lesson.startsAt)),
          _info(
            context,
            Icons.timer_outlined,
            status == LiveStatus.live
                ? '${lesson.minutes} дақиқа · ${remainingText(lesson.endsAt, now)}'
                : status == LiveStatus.ended
                ? '${lesson.minutes} дақиқа'
                : '${lesson.minutes} дақиқа · ${untilText(lesson.startsAt, now)}',
          ),
          _info(context, Icons.groups_rounded, lesson.audience),
          if (lesson.host.isNotEmpty) _info(context, Icons.person_rounded, lesson.host),
          if (lesson.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(lesson.description, style: const TextStyle(height: 1.5)),
          ],
          if (zoom != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LiveTones.blue.bg(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _copyRow(context, 'ID-и вохӯрӣ', zoom.prettyId, zoom.id),
                  if (lesson.passcode.isNotEmpty)
                    _copyRow(context, 'Рамз', lesson.passcode, lesson.passcode),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (status != LiveStatus.ended && onStart != null) ...[
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onStart!();
              },
              style: FilledButton.styleFrom(backgroundColor: LiveColors.urgent),
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: Text(status == LiveStatus.live ? 'Идома додан ҳамчун баранда' : 'Оғози дарс (баранда)'),
            ),
            const SizedBox(height: 10),
          ],
          if (status != LiveStatus.ended && zoom != null && onStart == null)
            FilledButton.icon(
              onPressed: () => liveRun(context, () => openZoom(zoom)),
              style: status == LiveStatus.live
                  ? FilledButton.styleFrom(backgroundColor: LiveColors.urgent)
                  : null,
              icon: const Icon(Icons.videocam_rounded),
              label: Text(status == LiveStatus.live ? 'Ворид шудан ба дарс' : 'Кушодан дар Zoom'),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: invite));
                    if (context.mounted) liveMessage(context, 'Даъват нусха шуд');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Нусхаи даъват'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => liveShareWhatsApp(context, invite),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => liveRun(context, openZoomDownload),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Zoom насб нест? Зеркашӣ кардан'),
          ),
          const SizedBox(height: 12),
          ZoomGuide(forHost: canManage),
          if (canManage) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Таҳрир'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: LiveColors.urgent),
                    onPressed: () async {
                      final ok = await liveConfirm(context, 'Нест кардан', '«${lesson.title}» нест карда шавад?');
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        onDelete();
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Нест кардан'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _info(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );

  Widget _copyRow(BuildContext context, String label, String shown, String value) => Row(
    children: [
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '$label: ', style: TextStyle(color: LiveTones.blue.fg(context))),
              TextSpan(
                text: shown,
                style: TextStyle(color: LiveTones.blue.fg(context), fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
      IconButton(
        tooltip: 'Нусха',
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: value));
          if (context.mounted) liveMessage(context, '$label нусха шуд');
        },
        icon: Icon(Icons.copy_rounded, size: 18, color: LiveTones.blue.fg(context)),
      ),
    ],
  );
}
