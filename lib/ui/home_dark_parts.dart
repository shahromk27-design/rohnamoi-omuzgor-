// lib/ui/home_dark_parts.dart
import 'package:flutter/material.dart';
import 'fx/fx_colors.dart';
import 'fx/fx_glass.dart';
import 'fx/fx_hero_chip.dart';
import 'fx/fx_text.dart';

/// Қисмҳои саҳифаи асосии RAVSHAN: сарлавҳаҳо, кортҳо ва банер.
/// Аниматсияҳо дар ҷузвдони fx/ ҷойгиранд.
class Dark {
  static const text = Fx.crystal;
  static const muted = Fx.titanium;
  static const cyan = Fx.cyan;
  static const blue = Fx.electric;
  static const sky = Fx.sky;
  static const teal = Fx.emerald;
  static const amber = Fx.gold;
  static const purple = Fx.purple;
  static const pink = Fx.pink;
}

class DarkHeading extends StatelessWidget {
  const DarkHeading(this.text, {this.onAll, super.key});
  final String text;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Fx.cyan, Fx.electric],
            ),
            boxShadow: [
              BoxShadow(color: Fx.cyan.withValues(alpha: .6), blurRadius: 8),
            ],
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Dark.text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (onAll != null)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onAll,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                'Ҳама ›',
                style: TextStyle(color: Dark.cyan, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Нишонаи ранга дар квадрати шишагин бо дурахши нарм.
class DarkIcon extends StatelessWidget {
  const DarkIcon(this.icon, this.color, {this.size = 40, super.key});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .3),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: .32), color.withValues(alpha: .10)],
      ),
      border: Border.all(color: color.withValues(alpha: .35)),
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: .25), blurRadius: 12),
      ],
    ),
    child: Icon(
      icon,
      color: color,
      size: size * .52,
      shadows: [Shadow(color: color, blurRadius: 8)],
    ),
  );
}

/// Корти рақам бо ҳисобкунаки давон.
class DarkStat extends StatelessWidget {
  const DarkStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final Color color;
  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => FxGlass(
    onTap: onTap,
    radius: 20,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: [
        DarkIcon(icon, color, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FxCounter(
                value,
                style: const TextStyle(
                  color: Dark.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Dark.muted,
                  fontSize: 11.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Корти амали зуд.
class DarkAction extends StatelessWidget {
  const DarkAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FxGlass(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkIcon(icon, color),
        const Spacer(),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Dark.text,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Dark.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// Сатри рӯйхат: нишона, ном, тавзеҳ ва «›».
class DarkTile extends StatelessWidget {
  const DarkTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FxGlass(
      onTap: onTap,
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DarkIcon(icon, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Dark.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Dark.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Dark.muted),
        ],
      ),
    ),
  );
}

/// Банери боло: матн ва тугмаҳо дар чап, микросхемаи аниматсионӣ дар рост.
class DarkHero extends StatelessWidget {
  const DarkHero({
    required this.onTemplates,
    required this.onNewLesson,
    super.key,
  });
  final VoidCallback onTemplates, onNewLesson;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final art = box.maxWidth >= 600;
      return FxGlass(
        radius: 28,
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 220),
          child: Stack(
            children: [
              if (art)
                const Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 300,
                  child: FxHeroChip(),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(26, 22, art ? 300 : 26, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'РОҲНАМОИ ОМӮЗГОР',
                      style: TextStyle(
                        color: Dark.cyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const FxGradientText(
                      'Ҳамаи ҳуҷҷатҳои корӣ дар як ҷо',
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Намунаро интихоб кунед, пур кунед ва бо як пахш нигоҳ доред.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Dark.muted, fontSize: 13.5),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: onTemplates,
                          style: FilledButton.styleFrom(
                            backgroundColor: Dark.blue,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            elevation: 6,
                            shadowColor: Dark.blue,
                          ),
                          child: const Text('Намунаҳо'),
                        ),
                        OutlinedButton(
                          onPressed: onNewLesson,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Dark.cyan.withValues(alpha: .6),
                            ),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                          ),
                          child: const Text('+ Конспекти нав'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
