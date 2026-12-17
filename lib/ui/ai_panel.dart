// lib/ui/ai_panel.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../data.dart';
import '../office.dart';
import 'common.dart';
import 'dialogs.dart';

Future<Map<String, dynamic>> backend(
  Workspace store,
  String path,
  String token,
  Map<String, dynamic> payload,
) async {
  final uri = Uri.parse(store.endpoint);
  final response = await http
      .post(
        uri.replace(path: path, query: null, fragment: null),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      )
      .timeout(const Duration(seconds: 35));
  if (response.statusCode == 401) {
    throw const FormatException('Рамзи сервер нодуруст аст.');
  }
  if (response.statusCode == 503) {
    throw const FormatException(
      'Пайвасти хизматрасонӣ дар сервер танзим нашудааст.',
    );
  }
  if (response.statusCode != 200) {
    throw const FormatException('Сервер дархостро иҷро карда натавонист.');
  }
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}

class AiPanel extends StatefulWidget {
  const AiPanel(this.store, this.sections, {this.initial = '', super.key});
  final Workspace store;
  final List<Section> sections;
  final String initial;
  @override
  State<AiPanel> createState() => _AiPanelState();
}

class _AiPanelState extends State<AiPanel> {
  late final input = TextEditingController(text: widget.initial);
  final output = TextEditingController();
  late Section section = widget.sections.firstWhere(
    (s) => s.id == 7,
    orElse: () => widget.sections.first,
  );
  bool busy = false;
  @override
  void dispose() {
    input.dispose();
    output.dispose();
    super.dispose();
  }

  String prompt() => [
    'Ту ёвари омӯзгор дар Тоҷикистон ҳастӣ. Бо забони равони тоҷикӣ пешнавис омода кун.',
    'Бахш: ${section.title}. Вазифа: ${section.description}',
    'Майдонҳои пешниҳодшаванда: ${section.fields.join(', ')}.',
    'Маълумоти омӯзгор: ${input.text.trim()}',
    'Агар маълумот намерасад, майдонро холӣ гузор. Рақам, манбаъ ва санади расмиро тахмин накун.',
  ].join('\n');

  Future<void> generate() async {
    if (widget.store.endpoint.isEmpty) {
      message(context, 'Сервери AI-ро аз Танзимот пайваст кунед.');
      return;
    }
    if (input.text.trim().isEmpty) {
      message(context, 'Мавзӯъ ё вазифаро ворид кунед.');
      return;
    }
    final token = await ask(
      context,
      'Зеҳни сунъӣ',
      'Рамзи сервер',
      secret: true,
    );
    if (token == null || token.isEmpty || !mounted) return;
    setState(() => busy = true);
    await runAction(context, () async {
      final result = await backend(widget.store, '/api/ai', token, {
        'prompt': prompt(),
      });
      if (mounted) output.text = result['text'] as String;
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading('Зеҳни сунъӣ'),
        const SizedBox(height: 12),
        DropdownButtonFormField<Section>(
          initialValue: section,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Бахш'),
          items: widget.sections
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s.title, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (s) {
            if (s != null) setState(() => section = s);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: input,
          minLines: 2,
          maxLines: 7,
          maxLength: 3500,
          decoration: const InputDecoration(
            labelText: 'Мавзӯъ ва талаботи кор',
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: busy ? null : generate,
              icon: const Icon(Icons.auto_awesome),
              label: Text(busy ? 'Дар ҳоли таҳия…' : 'Эҷоди пешнавис'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: prompt()));
                if (context.mounted) message(context, 'Дастур нусха шуд.');
              },
              icon: const Icon(Icons.copy),
              label: const Text('Нусхаи дастур'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: output,
          minLines: 5,
          maxLines: 15,
          decoration: const InputDecoration(
            labelText: 'Пешнависи таҳриршаванда',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => runAction(context, () async {
            if (output.text.trim().isEmpty) {
              throw const FormatException('Пешнавис холӣ аст.');
            }
            await saveBytes('Peshnavis.docx', wordFile(output.text));
          }),
          child: const Text('Нигоҳ доштан дар Word'),
        ),
      ],
    ),
  );
}
