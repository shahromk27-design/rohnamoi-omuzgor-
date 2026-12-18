// lib/ui/fx/fx_glass.dart
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'fx_colors.dart';

/// Корти Liquid Glass: хираи замина (blur), шишаи шаффоф, ҳошияи кабуди борик.
/// Ҳангоми бурдани муш — каме боло мебарояд ва дурахш мекунад;
/// ҳангоми пахш — каме хурд мешавад (мисли тугмаи воқеӣ).
class FxGlass extends StatefulWidget {
  const FxGlass({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.radius = 22,
    super.key,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;
  @override
  State<FxGlass> createState() => _FxGlassState();
}

class _FxGlassState extends State<FxGlass> {
  bool hover = false;
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final radius = BorderRadius.circular(widget.radius);
    final active = hover && widget.onTap != null;
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = pressed = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => pressed = true),
        onTapCancel: () => setState(() => pressed = false),
        onTapUp: (_) => setState(() => pressed = false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: pressed && !still ? .97 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(
              0,
              active && !still ? -3 : 0,
              0,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: active
                      ? Fx.cyan.withValues(alpha: .22)
                      : Colors.black.withValues(alpha: .28),
                  blurRadius: active ? 26 : 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: widget.padding,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: active ? .16 : .11),
                        Colors.white.withValues(alpha: .03),
                      ],
                    ),
                    border: Border.all(
                      color: Fx.cyan.withValues(alpha: active ? .6 : .22),
                      width: 1.2,
                    ),
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Рақам, ки аз 0 то қимати воқеӣ «давида» меояд.
class FxCounter extends StatelessWidget {
  const FxCounter(this.value, {required this.style, super.key});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: reduceMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 1100),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Text('${v.round()}', style: style),
  );
}

/// Занги огоҳӣ: агар хабар бошад, ҳар чанд сония меҷунбад.
class FxBell extends StatefulWidget {
  const FxBell({required this.active, required this.onTap, super.key});
  final bool active;
  final VoidCallback onTap;
  @override
  State<FxBell> createState() => _FxBellState();
}

class _FxBellState extends State<FxBell> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant FxBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.active && !reduceMotion(context)) {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Хабарҳо',
    onPressed: widget.onTap,
    icon: AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = controller.value;
        // Танҳо дар 20%-и аввали ҳар давр меҷунбад, баъд ором.
        final angle = t < .2 ? sin(t / .2 * pi * 6) * .35 * (1 - t / .2) : 0.0;
        return Transform.rotate(
          angle: angle,
          alignment: Alignment.topCenter,
          child: child,
        );
      },
      child: Badge(
        isLabelVisible: widget.active,
        smallSize: 8,
        backgroundColor: Fx.gold,
        child: const Icon(Icons.notifications_none_rounded, color: Fx.crystal),
      ),
    ),
  );
}

/// Логои дурахшон: нишонаи «</>» бо нури равон ва номи барнома.
class FxLogo extends StatefulWidget {
  const FxLogo(this.name, {super.key});
  final String name;
  @override
  State<FxLogo> createState() => _FxLogoState();
}

class _FxLogoState extends State<FxLogo> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      // Логотипи МТИТР (assets/logo.png)
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Fx.cyan.withValues(alpha: .45), blurRadius: 14),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/logo.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            return ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment(-1 + t * 4 - 1.5, 0),
                end: Alignment(1 + t * 4 - 1.5, 0),
                colors: const [Fx.cyan, Colors.white, Fx.cyan],
                stops: const [.35, .5, .65],
              ).createShader(rect),
              child: Text(
                widget.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
