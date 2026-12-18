// lib/live/zoom_guide.dart
import 'package:flutter/material.dart';
import 'live_ui.dart';

/// Дастури кӯтоҳ: имкониятҳои Zoom барои баранда ва иштирокчӣ.
class ZoomGuide extends StatelessWidget {
  const ZoomGuide({required this.forHost, super.key});
  final bool forHost;

  static const _host = <(IconData, String, String)>[
    (Icons.back_hand_outlined, 'Дасти баланд', 'Дар «Participants» дастҳои баландро мебинед. Иштирокчиро бо ном интихоб кунед.'),
    (Icons.mic_none_rounded, 'Сухан додан', 'Дар паҳлӯи ном «More» → «Ask to Unmute» ва «Ask to Start Video». Иштирокчӣ розигӣ медиҳад ва ҳама ӯро мебинанд ва мешунаванд.'),
    (Icons.mic_off_outlined, 'Сухан гирифтан', '«Mute» — микрофони ӯро хомӯш мекунад. «Mute All» — ҳамаро якбора.'),
    (Icons.push_pin_outlined, 'Ба ҳама нишон додан', '«Spotlight Video» — видеои сухангӯ барои ҳама калон мешавад.'),
    (Icons.screen_share_outlined, 'Намоиши экран', '«Share Screen» — презентатсия, ҳуҷҷат ё тахтаи сафед.'),
    (Icons.chat_bubble_outline_rounded, 'Чат ва саволҳо', '«Chat» — саволҳои хаттӣ. Ҷавобҳоро бо овоз диҳед.'),
    (Icons.meeting_room_outlined, 'Утоқи интизорӣ', '«Waiting Room» — танҳо касонеро, ки шумо иҷозат медиҳед, ворид кунед.'),
    (Icons.lock_outline_rounded, 'Қулф кардан', '«Security» → «Lock Meeting» — баъд аз оғози дарс касе нав ворид намешавад.'),
    (Icons.timer_outlined, '40 дақиқа', 'Нақшаи ройгони Zoom ҳар вохӯриро то 40 дақиқа нигоҳ медорад. Баъд метавонед вохӯрии навро кушоед.'),
  ];

  static const _guest = <(IconData, String, String)>[
    (Icons.back_hand_outlined, 'Савол доред?', '«Reactions» → «Raise Hand». Баранда шуморо мебинад.'),
    (Icons.mic_none_rounded, 'Вақте ба шумо сухан доданд', 'Паёми «Unmute?» меояд → «Unmute». Барои видео → «Start Video».'),
    (Icons.chat_bubble_outline_rounded, 'Чат', '«Chat» — саволи хаттӣ ба ҳама ё ба баранда.'),
    (Icons.volume_off_outlined, 'Одоб', 'Вақте сухан намегӯед, микрофонро хомӯш нигоҳ доред.'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = forHost ? _host : _guest;
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        key: PageStorageKey<String>('zoom_guide_${forHost ? 'host' : 'guest'}'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: LiveTones.purple.bg(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.tips_and_updates_outlined, color: LiveTones.purple.fg(context)),
        ),
        title: Text(
          forHost ? 'Дастури баранда дар Zoom' : 'Дастури иштирокчӣ дар Zoom',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(forHost ? 'Чӣ тавр сухан додан ва идора кардан' : 'Чӣ тавр савол додан ва ҷавоб гуфтан'),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          for (final (icon, title, text) in items)
            ListTile(
              dense: true,
              leading: Icon(icon, color: LiveTones.purple.fg(context)),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(text),
            ),
        ],
      ),
    );
  }
}
