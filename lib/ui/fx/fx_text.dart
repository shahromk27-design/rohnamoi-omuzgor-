// lib/ui/fx/fx_text.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'fx_colors.dart';

/// Матни ҳаракаткунанда: ҳарф ба ҳарф навишта мешавад (мисли мошинка),
/// курсори дурахшон дорад ва баъд аз навишта шудан нури ранга аз болояш мегузарад.
class FxTypewriter extends StatefulWidget {
  const FxTypewriter(this.text, {required this.style, super.key});
  final String text;
  final TextStyle style;
  @override
  State<FxTypewriter> createState() => _FxTypewriterState();
}

class _FxTypewriterState extends State<FxTypewriter>
    with TickerProviderStateMixin {
  late final AnimationController typing = AnimationController(vsync: this);
  late final AnimationController shine = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  late final AnimationController caret = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  bool still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = reduceMotion(context);
    if (still) {
      typing.value = 1;
      return;
    }
    if (typing.value == 0 && !typing.isAnimating) _start();
  }

  @override
  void didUpdateWidget(covariant FxTypewriter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && !still) _start();
  }

  void _start() {
    final length = widget.text.characters.length;
    typing.duration = Duration(milliseconds: 300 + length * 45);
    caret.repeat(reverse: true);
    typing.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      shine.repeat();
      // Курсор пас аз 2 сония нопадид мешавад.
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) caret.stop();
      });
    });
  }

  @override
  void dispose() {
    typing.dispose();
    shine.dispose();
    caret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([typing, shine, caret]),
    builder: (context, _) {
      final chars = widget.text.characters;
      final shown = chars
          .take((chars.length * Curves.easeOut.transform(typing.value)).round())
          .toString();
      final showCaret = !still && (typing.isAnimating || caret.isAnimating);
      final s = shine.value;
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment(-3 + s * 6, 0),
          end: Alignment(-1 + s * 6, 0),
          colors: const [Fx.crystal, Fx.cyan, Fx.crystal],
          stops: const [.3, .5, .7],
          tileMode: TileMode.clamp,
        ).createShader(rect),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: shown),
              if (showCaret)
                TextSpan(
                  text: '▍',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: caret.value),
                  ),
                ),
            ],
          ),
          style: widget.style.copyWith(color: Colors.white),
        ),
      );
    },
  );
}

/// Сана ва соати зинда дар капсулаи шишагин (ҳар дақиқа нав мешавад).
class FxClockPill extends StatefulWidget {
  const FxClockPill({required this.dateText, super.key});
  final String dateText;
  @override
  State<FxClockPill> createState() => _FxClockPillState();
}

class _FxClockPillState extends State<FxClockPill> {
  late DateTime now = DateTime.now();
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: Colors.white.withValues(alpha: .06),
        border: Border.all(color: Fx.cyan.withValues(alpha: .3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 15, color: Fx.cyan),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.dateText,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Fx.titanium,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: Fx.cyan.withValues(alpha: .35),
          ),
          const Icon(Icons.schedule_rounded, size: 15, color: Fx.cyan),
          const SizedBox(width: 6),
          Text(
            '${two(now.hour)}:${two(now.minute)}',
            style: const TextStyle(
              color: Fx.crystal,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Матни градиентӣ (масалан, сарлавҳаи банер).
class FxGradientText extends StatelessWidget {
  const FxGradientText(
    this.text, {
    required this.style,
    this.maxLines,
    super.key,
  });
  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (rect) => const LinearGradient(
      colors: [Fx.crystal, Color(0xffBFEFFF), Fx.cyan],
    ).createShader(rect),
    child: Text(
      text,
      maxLines: maxLines,
      style: style.copyWith(color: Colors.white),
    ),
  );
}
