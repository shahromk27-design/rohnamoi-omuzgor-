// lib/live/live_card.dart
import 'package:flutter/material.dart';
import 'live_lesson.dart';
import 'zoom_launcher.dart';
import 'live_ui.dart';

/// Нишони сурхи «ЗИНДА» бо нуқтаи дурахшон.
class LiveBadge extends StatefulWidget {
  const LiveBadge({this.label = 'ЗИНДА', this.light = false, super.key});
  final String label;
  final bool light;
  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge> with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: widget.light ? Colors.white : LiveColors.urgent,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: Tween(begin: .3, end: 1.0).animate(pulse),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: widget.light ? LiveColors.urgent : Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          widget.label,
          style: TextStyle(
            color: widget.light ? LiveColors.urgent : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: .4,
          ),
        ),
      ],
    ),
  );
}

/// Корти дарси зинда дар рӯйхат.
class LiveLessonCard extends StatelessWidget {
  const LiveLessonCard({
    required this.lesson,
    required this.now,
    required this.onJoin,
    required this.onOpen,
    this.onStart,
    super.key,
  });
  final LiveLesson lesson;
  final DateTime now;
  final VoidCallback onJoin;
  final VoidCallback onOpen;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final status = lesson.statusAt(now);
    final scheme = Theme.of(context).colorScheme;
    final live = status == LiveStatus.live;
    final ended = status == LiveStatus.ended;
    final tone = live ? LiveTones.red : status == LiveStatus.soon ? LiveTones.amber : LiveTones.blue;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: live ? LiveColors.urgent : scheme.outlineVariant.withValues(alpha: .5),
          width: live ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: tone.bg(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      formatTime(lesson.startsAt),
                      style: TextStyle(fontWeight: FontWeight.w800, color: tone.fg(context)),
                    ),
                    Text(
                      '${lesson.startsAt.day}.${lesson.startsAt.month.toString().padLeft(2, '0')}',
                      style: TextStyle(fontSize: 11.5, color: tone.fg(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (live) ...[const LiveBadge(), const SizedBox(width: 8)],
                        Expanded(
                          child: Text(
                            lesson.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (live)
                          remainingText(lesson.endsAt, now)
                        else if (ended)
                          'Анҷом ёфт'
                        else
                          untilText(lesson.startsAt, now),
                        '${lesson.minutes} дақ',
                        lesson.audience,
                        if (lesson.host.isNotEmpty) lesson.host,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (!ended && onStart != null)
                FilledButton.icon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(backgroundColor: LiveColors.urgent),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(live ? 'Идома' : 'Оғоз'),
                )
              else if (!ended)
                FilledButton.icon(
                  onPressed: onJoin,
                  style: live
                      ? FilledButton.styleFrom(backgroundColor: LiveColors.urgent)
                      : null,
                  icon: const Icon(Icons.videocam_rounded, size: 18),
                  label: Text(live ? 'Ворид шудан' : 'Кушодан'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
