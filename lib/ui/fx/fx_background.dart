// lib/ui/fx/fx_background.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'fx_colors.dart';

/// Заминаи зинда: градиенти кайҳонӣ, ду дурахши сапфирии оҳиста ва
/// заррачаҳои кабуди шинокунанда. Ҳангоми «камтар ҳаракат» ором меистад.
class FxBackground extends StatefulWidget {
  const FxBackground({required this.child, super.key});
  final Widget child;
  @override
  State<FxBackground> createState() => _FxBackgroundState();
}

class _FxBackgroundState extends State<FxBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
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
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Fx.midnight, Fx.deepSpace],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: _SpacePainter(controller)),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

class _SpacePainter extends CustomPainter {
  _SpacePainter(this.animation) : super(repaint: animation);
  final Animation<double> animation;

  /// 70 заррача: (x, y, андоза, фаза) — ҳамеша як хел (Random бо тухми собит).
  static final _particles = List.generate(70, (i) {
    final r = Random(i * 31 + 7);
    return (
      r.nextDouble(),
      r.nextDouble(),
      .6 + r.nextDouble() * 1.8,
      r.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final wave = t * 2 * pi;

    void glow(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(
      Offset(
        size.width * (.22 + .08 * sin(wave)),
        size.height * (.22 + .06 * cos(wave)),
      ),
      size.shortestSide * .55,
      Fx.sapphire.withValues(alpha: .38),
    );
    glow(
      Offset(
        size.width * (.82 + .05 * cos(wave)),
        size.height * (.78 + .05 * sin(wave)),
      ),
      size.shortestSide * .5,
      Fx.cyan.withValues(alpha: .10),
    );

    final dot = Paint();
    for (final (x, y, radius, phase) in _particles) {
      final px = x * size.width + sin((t * 3 + phase) * 2 * pi) * 14;
      final py = ((y - t * (.25 + phase * .35)) % 1.0) * size.height;
      final alpha = .15 + .5 * (.5 + .5 * sin((t * 12 + phase) * 2 * pi));
      dot.color = Fx.cyan.withValues(alpha: alpha);
      canvas.drawCircle(Offset(px, py), radius, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _SpacePainter oldDelegate) => false;
}
