// lib/learning/python_page.dart
import 'package:flutter/material.dart';
import 'python_lessons.dart';
import 'python_lessons_more.dart';

/// Саҳифаи дарсҳои Python: ҳамаи дарсҳо бо намуна, машқ ва ҳалли намунавӣ.

class PythonPage extends StatelessWidget {
  const PythonPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Python бо Visual Studio Code')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (i, lesson) in [...lessons, ...moreLessons].indexed)
          Card(
            child: ExpansionTile(
              title: Text('${i + 1}. ${lesson.$1}'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lesson.$2),
                      const SizedBox(height: 10),
                      SelectableText(
                        lesson.$3,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 10),
                      Text('Машқ: ${lesson.$4}'),
                      ExpansionTile(
                        title: const Text('Ҳалли намунавӣ'),
                        children: [
                          ListTile(
                            title: SelectableText(
                              lesson.$5,
                              style: const TextStyle(fontFamily: 'monospace'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
