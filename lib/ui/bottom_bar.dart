// lib/ui/bottom_bar.dart
import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Менюи поён: Асосӣ, Намунаҳо, Видеозанг (тугмаи марказӣ), Чатҳо, Профил.
class BottomBar extends StatelessWidget {
  const BottomBar({
    required this.index,
    required this.onSelect,
    this.chatBadge = 0,
    super.key,
  });
  final int index;
  final ValueChanged<int> onSelect;
  final int chatBadge;

  static const videoIndex = 2;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SizedBox(
              height: 72,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _item(
                    context,
                    0,
                    Icons.home_outlined,
                    Icons.home_rounded,
                    'Асосӣ',
                  ),
                  _item(
                    context,
                    1,
                    Icons.grid_view_outlined,
                    Icons.grid_view_rounded,
                    'Намунаҳо',
                  ),
                  Expanded(child: _video(context)),
                  _item(
                    context,
                    3,
                    Icons.chat_bubble_outline_rounded,
                    Icons.chat_bubble_rounded,
                    'Чатҳо',
                    badge: chatBadge,
                  ),
                  _item(
                    context,
                    4,
                    Icons.person_outline_rounded,
                    Icons.person_rounded,
                    'Профил',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    int i,
    IconData icon,
    IconData active,
    String label, {
    int badge = 0,
  }) {
    final selected = index == i;
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(i),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary.withValues(alpha: .12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(selected ? active : icon, color: color, size: 24),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _video(BuildContext context) {
    final selected = index == videoIndex;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => onSelect(videoIndex),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Transform.translate(
            offset: const Offset(0, -14),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: selected ? AppColors.blue : AppColors.navy,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: .3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.videocam_rounded,
                color: AppColors.gold,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
