// lib/ui/home_parts.dart
import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Қисмҳои хурди саҳифаи асосӣ: сарлавҳа, корти рақам, корти амал ва банер.

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    this.action,
    this.actionLabel = 'Ҳама',
    super.key,
  });
  final String text;
  final VoidCallback? action;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
        ),
        if (action != null)
          TextButton.icon(
            onPressed: action,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: Text(actionLabel),
          ),
      ],
    ),
  );
}

/// Корти рақам (масалан «Ҳуҷҷатҳои ман: 24»).
class StatCard extends StatelessWidget {
  const StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final String label, value;
  final Tone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tone.bg(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: tone.fg(context), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.2,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Корти амали зуд: нишона, ном ва тавзеҳ.
class ActionCard extends StatelessWidget {
  const ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final String title, subtitle;
  final Tone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: tone.bg(context).withValues(alpha: .5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tone.bg(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: tone.fg(context), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Банери саломомадид бо доираҳои ороишӣ.
class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({
    required this.onTemplates,
    required this.onNewLesson,
    super.key,
  });
  final VoidCallback onTemplates;
  final VoidCallback onNewLesson;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _banner(box.maxWidth < 480));

  Widget _banner(bool compact) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Container(
      color: AppColors.navy,
      child: Stack(
        children: [
          Positioned(right: -40, top: -50, child: _circle(180, .10)),
          Positioned(right: 70, bottom: -70, child: _circle(140, .08)),
          if (!compact)
            Positioned(
              right: 34,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: AppColors.gold,
                    size: 42,
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 20, compact ? 22 : 140, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Роҳнамои омӯзгор',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ҳамаи ҳуҷҷатҳои корӣ дар як ҷо',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Намунаро интихоб кунед, пур кунед ва бо як пахш нигоҳ доред.',
                  style: TextStyle(color: AppColors.sky, fontSize: 13.5),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: onTemplates,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: const Color(0xff412402),
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.grid_view_rounded, size: 18),
                      label: const Text('Намунаҳо'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onNewLesson,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x66FFFFFF)),
                        minimumSize: const Size(0, 42),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Конспекти нав'),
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

  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}
