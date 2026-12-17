// lib/ui/fx/fx_hero_chip.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'fx_colors.dart';

/// Микросхемаи шаффоф бо хатҳои платаи электронӣ, ки дар онҳо сигналҳои
/// кабуд ҳаракат мекунанд, ва китоби голографӣ, ки болои он шино мекунад.
class FxHeroChip extends StatefulWidget {
  const FxHeroChip({super.key});
  @override
  State<FxHeroChip> createState() => _FxHeroChipState();
}

class _FxHeroChipState extends State<FxHeroChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      controller
        ..stop()
        ..value = .3;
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight;
      return Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _ChipPainter(controller)),
            ),
          ),
          // Рамзи код дар маркази микросхема.
          Transform.translate(
            offset: Offset(0, h * .12),
            child: const Icon(
              Icons.code_rounded,
              size: 38,
              color: Fx.cyan,
              shadows: [Shadow(color: Fx.cyan, blurRadius: 16)],
            ),
          ),
          // Китоби голографӣ — оҳиста боло-поён шино мекунад.
          AnimatedBuilder(
            animation: controller,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -h * .24 + sin(controller.value * 2 * pi) * 6),
              child: Transform.rotate(
                angle: sin(controller.value * 2 * pi) * .04,
                child: child,
              ),
            ),
            child: Icon(
              Icons.auto_stories_rounded,
              size: 58,
              color: Fx.sky.withValues(alpha: .95),
              shadows: const [Shadow(color: Fx.cyan, blurRadius: 22)],
            ),
          ),
        ],
      );
    },
  );
}

class _ChipPainter extends CustomPainter {
  _ChipPainter(this.animation) : super(repaint: animation);
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final center = Offset(size.width / 2, size.height / 2 + size.height * .12);
    const chip = 92.0;
    final traces = _traces(center, chip / 2);

    // 1. Хатҳои плата.
    final line = Paint()
      ..color = Fx.cyan.withValues(alpha: .22)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final pad = Paint()..color = Fx.cyan.withValues(alpha: .55);
    for (final trace in traces) {
      canvas.drawPath(Path()..addPolygon(trace, false), line);
      canvas.drawCircle(trace.last, 2.2, pad);
    }

    // 2. Сигналҳои ҳаракаткунанда (дурахш + маркази сафед).
    final glow = Paint()
      ..color = Fx.cyan
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final core = Paint()..color = Colors.white;
    for (final (i, trace) in traces.indexed) {
      final p = _along(trace, (t * 1.4 + i * .137) % 1.0);
      canvas.drawCircle(p, 3, glow);
      canvas.drawCircle(p, 1.2, core);
    }

    // 3. Ҳалқаи голографӣ зери китоб.
    final pulse = .5 + .5 * sin(t * 2 * pi);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * .5 - size.height * .2),
        width: 96,
        height: 18,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Fx.cyan.withValues(alpha: .25 + .35 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    // 4. Микросхема: дурахш, шиша, ҳошия, пинҳо ва кристалл.
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: chip, height: chip),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = Fx.cyan.withValues(alpha: .25 + .25 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE60A2A55), Color(0xCC06152B)],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Fx.cyan,
    );
    final pin = Paint()
      ..color = Fx.titanium.withValues(alpha: .8)
      ..strokeWidth = 2;
    for (var k = 0; k < 7; k++) {
      final d = -chip / 2 + 12 + k * (chip - 24) / 6;
      canvas
        ..drawLine(
          center + Offset(d, -chip / 2),
          center + Offset(d, -chip / 2 - 6),
          pin,
        )
        ..drawLine(
          center + Offset(d, chip / 2),
          center + Offset(d, chip / 2 + 6),
          pin,
        )
        ..drawLine(
          center + Offset(-chip / 2, d),
          center + Offset(-chip / 2 - 6, d),
          pin,
        )
        ..drawLine(
          center + Offset(chip / 2, d),
          center + Offset(chip / 2 + 6, d),
          pin,
        );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: chip * .55, height: chip * .55),
        const Radius.circular(8),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Fx.cyan.withValues(alpha: .45),
    );
  }

  /// 16 хат аз чор тарафи микросхема — рост мебароянд, баъд 45° мегарданд.
  List<List<Offset>> _traces(Offset c, double half) {
    final result = <List<Offset>>[];
    final random = Random(11);
    for (var i = 0; i < 16; i++) {
      final side = i % 4;
      final along = -half + 14 + (i ~/ 4) * (half * 2 - 28) / 3;
      final out = 22.0 + random.nextDouble() * 26;
      final turn = 18.0 + random.nextDouble() * 34;
      final sign = random.nextBool() ? 1.0 : -1.0;
      final (Offset dir, Offset perp) = switch (side) {
        0 => (const Offset(1, 0), const Offset(0, 1)),
        1 => (const Offset(-1, 0), const Offset(0, 1)),
        2 => (const Offset(0, -1), const Offset(1, 0)),
        _ => (const Offset(0, 1), const Offset(1, 0)),
      };
      final start = c + dir * (half + 6) + perp * along;
      final bend = start + dir * out;
      final diag = bend + (dir + perp * sign) * (turn * .7);
      final end = diag + dir * (turn * .8);
      result.add([start, bend, diag, end]);
    }
    return result;
  }

  /// Нуқта дар хат бо ҳиссаи [f] (0..1) аз дарозии умумӣ.
  Offset _along(List<Offset> points, double f) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance;
    }
    var left = total * f;
    for (var i = 1; i < points.length; i++) {
      final seg = (points[i] - points[i - 1]).distance;
      if (left <= seg) {
        return Offset.lerp(
          points[i - 1],
          points[i],
          seg == 0 ? 0 : left / seg,
        )!;
      }
      left -= seg;
    }
    return points.last;
  }

  @override
  bool shouldRepaint(covariant _ChipPainter oldDelegate) => false;
}
