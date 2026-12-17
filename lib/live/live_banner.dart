// lib/live/live_banner.dart
import 'package:flutter/material.dart';
import 'live_card.dart';
import 'live_lesson.dart';
import 'zoom_launcher.dart';
import 'live_ui.dart';

/// Банери саҳифаи асосӣ: дарси ҳозир зинда ё дарсе, ки дар 60 дақиқа оғоз мешавад.
LiveLesson? featuredLesson(List<LiveLesson> lessons, DateTime now) {
  for (final l in lessons) {
    if (l.statusAt(now) == LiveStatus.live) return l;
  }
  for (final l in lessons) {
    final s = l.statusAt(now);
    if ((s == LiveStatus.soon || s == LiveStatus.upcoming) &&
        l.startsAt.difference(now).inMinutes <= 60) {
      return l;
    }
  }
  return null;
}

class LiveBanner extends StatelessWidget {
  const LiveBanner({required this.lesson, required this.onJoin, required this.onOpen, super.key});
  final LiveLesson lesson;
  final VoidCallback onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final live = lesson.statusAt(now) == LiveStatus.live;
    final color = live ? LiveColors.urgent : LiveColors.navy;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.videocam_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (live)
                          const LiveBadge(light: true)
                        else
                          const Text(
                            'Ба наздикӣ',
                            style: TextStyle(color: LiveColors.gold, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            live ? remainingText(lesson.endsAt, now) : untilText(lesson.startsAt, now),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      [formatTime(lesson.startsAt), lesson.audience, if (lesson.host.isNotEmpty) lesson.host].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: onJoin,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: color,
                  minimumSize: const Size(0, 40),
                ),
                child: Text(live ? 'Ворид шудан' : 'Кушодан'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
