// lib/main.dart
import 'package:flutter/material.dart';
import 'data.dart';
import 'ui/common.dart';
import 'ui/dashboard.dart';

/// Нуқтаи оғози барнома: маълумот ва феҳристи бахшҳоро бор карда, барномаро мекушояд.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final (workspace, sections) = await (Workspace.open(), Section.load()).wait;
    runApp(Guide(workspace, sections));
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
  const Guide(this.workspace, this.sections, {super.key});
  final Workspace workspace;
  final List<Section> sections;
  @override
  State<Guide> createState() => _GuideState();
}

class _GuideState extends State<Guide> {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Роҳнамои омӯзгор',
    debugShowCheckedModeBanner: false,
    themeMode: widget.workspace.light ? ThemeMode.light : ThemeMode.dark,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: Dashboard(
      widget.workspace,
      widget.sections,
      onTheme: () async {
        await widget.workspace.theme(!widget.workspace.light);
        if (mounted) setState(() {});
      },
    ),
  );

  ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: brightness,
      primary: dark ? const Color(0xff77adff) : const Color(0xff085bd1),
      surface: dark ? const Color(0xff1d1e22) : const Color(0xfffdfdff),
    );
    return ThemeData(
      fontFamily: 'Tajik',
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xff111215)
          : const Color(0xfff3f4f8),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xff191a1e) : Colors.white,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xff0667e8),
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }
}
