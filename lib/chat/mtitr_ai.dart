// lib/chat/mtitr_ai.dart
import '../data.dart';
import '../ui/ai_panel.dart' show backend;
import 'chat_models.dart';

/// МТИТР AI — пайваст ба сервери барнома (server/server.py → /api/ai).
/// Калиди OpenAI танҳо дар сервер аст; барнома фақат рамзи серверро медиҳад.
class MtitrAi {
  /// Рамзи сервер то бастани барнома дар хотира мемонад (дар диск навишта намешавад).
  static String? sessionToken;

  static bool configured(Workspace store) => store.endpoint.trim().isNotEmpty;

  /// Саволи охирин бо 10 паёми пешина ҳамчун замина (то 7500 аломат).
  static String buildPrompt(List<ChatMessage> history) {
    final lines = <String>[];
    var size = 0;
    for (final m in history.reversed) {
      if (m.system || m.text.isEmpty) continue;
      final line = '${m.mine ? 'Омӯзгор' : 'МТИТР AI'}: ${m.text}';
      if (size + line.length > 7000 || lines.length >= 10) break;
      lines.insert(0, line);
      size += line.length;
    }
    return 'Ту МТИТР AI — ёвари омӯзгорони мактабҳои Тоҷикистон ҳастӣ. '
        'Ба забони тоҷикӣ (алифбои кириллӣ), возеҳ ва кӯтоҳ ҷавоб деҳ. '
        'Агар маълумот дақиқ набошад, инро бигӯ ва далел насоз.\n\n'
        'Гуфтугӯ:\n${lines.join('\n')}\n\nМТИТР AI:';
  }

  static Future<String> ask(
    Workspace store,
    String token,
    List<ChatMessage> history,
  ) async {
    final result = await backend(store, '/api/ai', token, {
      'prompt': buildPrompt(history),
    });
    final text = (result['text'] as String? ?? '').trim();
    if (text.isEmpty) {
      throw const FormatException('МТИТР AI ҷавоб надод. Боз кӯшиш кунед.');
    }
    return text;
  }
}
