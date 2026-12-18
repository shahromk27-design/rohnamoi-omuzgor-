// lib/ui/fx/fx_page_shell.dart
import 'package:flutter/material.dart';
import 'fx_background.dart';
import 'fx_colors.dart';
import 'fx_nav.dart';
import 'fx_theme.dart';

/// Қолаби саҳифаҳои Намунаҳо ва Видео: заминаи зинда, мавзӯи шишагӣ
/// ва менюи поёни шинокунанда — мисли «Асосӣ», «Чатҳо» ва «Профил».
class FxPageShell extends StatelessWidget {
  const FxPageShell({
    required this.page,
    required this.onSelectPage,
    required this.child,
    this.maxWidth = 1320,
    super.key,
  });
  final int page;
  final ValueChanged<int> onSelectPage;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Theme(
      data: fxGlassTheme(),
      child: Scaffold(
        backgroundColor: Fx.deepSpace,
        body: FxBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: ListView(
                        key: PageStorageKey<String>('fx_page_$page'),
                        padding: EdgeInsets.fromLTRB(
                          wide ? 32 : 16,
                          wide ? 24 : 16,
                          wide ? 32 : 16,
                          32,
                        ),
                        children: [child],
                      ),
                    ),
                  ),
                ),
                FxNavBar(index: page, onSelect: onSelectPage),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
