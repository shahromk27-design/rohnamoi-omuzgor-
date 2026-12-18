// lib/main.dart
import 'package:flutter/material.dart';
import 'cloud/auth_service.dart';
import 'cloud/supabase_config.dart';
import 'data.dart';
import 'ui/fx/fx_theme.dart';
import 'ui/dashboard.dart';
import 'ui/login_page.dart';

/// Нуқтаи оғози барнома: маълумот, феҳристи бахшҳо ва Supabase-ро бор карда,
/// барномаро мекушояд.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final (workspace, sections) = await (Workspace.open(), Section.load()).wait;
    var cloud = false;
    if (supabaseConfigured) {
      try {
        await initSupabase();
        cloud = true;
      } catch (_) {
        cloud = false;
      }
    }
    runApp(Guide(workspace, sections, cloud: cloud));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Боркунии маълумот имкон надошт.')),
        ),
      ),
    );
  }
}

class Guide extends StatefulWidget {
  const Guide(this.workspace, this.sections, {required this.cloud, super.key});
  final Workspace workspace;
  final List<Section> sections;

  /// true — Supabase пайваст аст ва воридшавӣ ҳатмист.
  /// false — калидҳо гузошта нашудаанд; барнома дар ҳолати локалӣ кор мекунад.
  final bool cloud;

  @override
  State<Guide> createState() => _GuideState();
}

class _GuideState extends State<Guide> {
  Future<void> _toggleTheme() async {
    await widget.workspace.theme(!widget.workspace.light);
    if (mounted) setState(() {});
  }

  Widget _dashboard() =>
      Dashboard(widget.workspace, widget.sections, onTheme: _toggleTheme);

  Widget _home() {
    if (!widget.cloud) return _dashboard();
    // Ҳар тағйири воридшавӣ/баромадан экранро худкор иваз мекунад.
    return StreamBuilder(
      stream: AuthService.changes,
      builder: (context, _) =>
          AuthService.signedIn ? _dashboard() : const LoginPage(),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Роҳнамои омӯзгор',
    debugShowCheckedModeBanner: false,
    // Ҳамаи саҳифаҳо — як тарҳи торики «Liquid Glass».
    themeMode: ThemeMode.dark,
    theme: fxAppTheme(),
    darkTheme: fxAppTheme(),
    home: _home(),
  );
}
