// lib/ui/fx/fx_nav.dart
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'fx_colors.dart';

/// Менюи поёни шинокунандаи Liquid Glass.
/// Нишондиҳандаи интихоб бо аниматсияи «пружина» мелағжад;
/// тугмаи марказии «Видео» калонтар, мудаввар, дурахшон ва каме болотар аст.
class FxNavBar extends StatefulWidget {
  const FxNavBar({required this.index, required this.onSelect, super.key});
  final int index;
  final ValueChanged<int> onSelect;
  @override
  State<FxNavBar> createState() => _FxNavBarState();
}

class _FxNavBarState extends State<FxNavBar>
    with SingleTickerProviderStateMixin {
  static const videoIndex = 2;
  static const _items = <(IconData, String)>[
    (Icons.home_rounded, 'Асосӣ'),
    (Icons.grid_view_rounded, 'Намунаҳо'),
    (Icons.videocam_rounded, 'Видео'),
    (Icons.chat_bubble_outline_rounded, 'Чатҳо'),
    (Icons.person_outline_rounded, 'Профил'),
  ];

  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      pulse
        ..stop()
        ..value = .5;
    } else if (!pulse.isAnimating) {
      pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  void select(int i) {
    HapticFeedback.selectionClick();
    widget.onSelect(i);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: SizedBox(
            height: 94,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 70,
                  child: _bar(),
                ),
                Positioned(top: 0, child: _videoButton()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _bar() => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Fx.midnight.withValues(alpha: .75),
              Fx.deepSpace.withValues(alpha: .6),
            ],
          ),
          border: Border.all(color: Fx.cyan.withValues(alpha: .4), width: 1.2),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final slot = box.maxWidth / _items.length;
            return Stack(
              children: [
                // Нишондиҳандаи лағжанда (барои ҳама ғайр аз «Видео»).
                AnimatedPositioned(
                  duration: reduceMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  left: slot * widget.index + (slot - 54) / 2,
                  top: 8,
                  width: 54,
                  height: 32,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: widget.index == videoIndex ? 0 : 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Fx.electric,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Fx.electric.withValues(alpha: .6),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, (icon, label)) in _items.indexed)
                      Expanded(
                        child: i == videoIndex
                            ? const SizedBox()
                            : _item(i, icon, label),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _item(int i, IconData icon, String label) {
    final selected = widget.index == i;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => select(i),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 32,
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: const Duration(milliseconds: 250),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? Colors.white : Fx.sky,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : Fx.titanium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoButton() {
    final selected = widget.index == videoIndex;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final p = pulse.value;
        return GestureDetector(
          onTap: () => select(videoIndex),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Fx.electric, Fx.cyan],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: selected ? .9 : .5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Fx.cyan.withValues(alpha: .3 + .35 * p),
                      blurRadius: 16 + 14 * p,
                      spreadRadius: 1 + 2 * p,
                    ),
                  ],
                ),
                child: child,
              ),
              const SizedBox(height: 4),
              Text(
                'Видео',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : Fx.titanium,
                ),
              ),
            ],
          ),
        );
      },
      child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 28),
    );
  }
}
