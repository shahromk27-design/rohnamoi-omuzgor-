// lib/ui/chat/chat_style.dart
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../fx/fx_colors.dart';

/// Услубҳои умумии чат (торик, Liquid Glass).
const chatTitle = TextStyle(
  color: Fx.crystal,
  fontSize: 15,
  fontWeight: FontWeight.w800,
);
const chatMuted = TextStyle(color: Fx.titanium, fontSize: 12.5);

/// Майдони воридкунии торик.
InputDecoration fxInput({
  String? label,
  String? hint,
  IconData? icon,
  String? error,
}) => InputDecoration(
  labelText: label,
  hintText: hint,
  errorText: error,
  prefixIcon: icon == null ? null : Icon(icon, color: Fx.cyan, size: 20),
  labelStyle: const TextStyle(color: Fx.titanium),
  hintStyle: TextStyle(color: Fx.titanium.withValues(alpha: .7)),
  filled: true,
  fillColor: Colors.white.withValues(alpha: .05),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: Fx.cyan.withValues(alpha: .3)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Fx.cyan, width: 1.4),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Color(0xffFF6B6B)),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Color(0xffFF6B6B), width: 1.4),
  ),
);

/// Тирезаи торик (барои гурӯҳи нав, аъзоён ва ғайра).
class FxDialog extends StatelessWidget {
  const FxDialog({
    required this.title,
    required this.child,
    this.actions = const [],
    super.key,
  });
  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xff0A1D38),
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(26),
      side: BorderSide(color: Fx.cyan.withValues(alpha: .4)),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Fx.crystal,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Бастан',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Fx.titanium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(child: child),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Тугмаи асосии кабуд.
ButtonStyle fxPrimary() => FilledButton.styleFrom(
  backgroundColor: Fx.electric,
  foregroundColor: Colors.white,
  shape: const StadiumBorder(),
  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
);

/// Аватари чат: квадрати ранга бо нишона ё доираи ҳарфҳо (барои чати шахсӣ).
class ChatAvatar extends StatelessWidget {
  const ChatAvatar(this.chat, {this.size = 46, super.key});
  final Chat chat;
  final double size;

  @override
  Widget build(BuildContext context) {
    final person = chat.kind == ChatKind.direct && chat.members.isNotEmpty;
    final online = person && chat.members.first.online;
    final glow = chat.kind == ChatKind.ai;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: person ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: person ? null : BorderRadius.circular(size * .3),
              gradient: person
                  ? const LinearGradient(colors: [Fx.sapphire, Fx.cyan])
                  : LinearGradient(
                      colors: [
                        chat.color.withValues(alpha: .35),
                        chat.color.withValues(alpha: .12),
                      ],
                    ),
              border: Border.all(color: chat.color.withValues(alpha: .5)),
              boxShadow: glow
                  ? [
                      BoxShadow(
                        color: Fx.cyan.withValues(alpha: .55),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: person
                  ? Text(
                      chat.members.first.initials,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: size * .34,
                      ),
                    )
                  : Icon(chat.icon, color: chat.color, size: size * .5),
            ),
          ),
          if (online)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: size * .28,
                height: size * .28,
                decoration: BoxDecoration(
                  color: Fx.emerald,
                  shape: BoxShape.circle,
                  border: Border.all(color: Fx.midnight, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Вақти кӯтоҳ: «14:05», «Дирӯз», «12.12».
String shortTime(DateTime t) {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return '${two(t.hour)}:${two(t.minute)}';
  if (diff == 1) return 'Дирӯз';
  return '${two(t.day)}.${two(t.month)}';
}

String clockTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Сарлавҳаи рӯз дар гуфтугӯ: «Имрӯз», «Дирӯз», «12 декабр».
String dayLabel(DateTime t) {
  const months = [
    'январ',
    'феврал',
    'март',
    'апрел',
    'май',
    'июн',
    'июл',
    'август',
    'сентябр',
    'октябр',
    'ноябр',
    'декабр',
  ];
  final now = DateTime.now();
  final diff = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(t.year, t.month, t.day)).inDays;
  if (diff == 0) return 'Имрӯз';
  if (diff == 1) return 'Дирӯз';
  return '${t.day} ${months[t.month - 1]}${t.year == now.year ? '' : ' ${t.year}'}';
}

/// Нишонаи «Намуна» барои маълумоти намунавӣ.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});
  @override
  Widget build(BuildContext context) => Tooltip(
    message:
        'Маълумоти намунавӣ — пас аз пайвастшавӣ ба Supabase воқеӣ мешавад',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Fx.gold.withValues(alpha: .15),
        border: Border.all(color: Fx.gold.withValues(alpha: .5)),
      ),
      child: const Text(
        'Намуна',
        style: TextStyle(
          color: Fx.gold,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// Тугмаи капсулаи торик (ба ҷои ActionChip, ки ранги мавзӯи равшанро мегирад).
/// Матн ҳамеша равшан ва замина шаффофи ранга — дар заминаи торик хуб дида мешавад.
class FxPill extends StatelessWidget {
  const FxPill({
    required this.label,
    required this.onTap,
    this.icon,
    this.accent = Fx.cyan,
    super.key,
  });
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      hoverColor: accent.withValues(alpha: .18),
      splashColor: accent.withValues(alpha: .25),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: accent.withValues(alpha: .12),
          border: Border.all(color: accent.withValues(alpha: .6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Fx.crystal,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
