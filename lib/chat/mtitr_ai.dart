// lib/chat/mtitr_ai.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';
import '../data.dart';
import '../ui/ai_panel.dart' show backend;
import 'chat_models.dart';

/// МТИТР AI.
/// Роҳи асосӣ: Supabase Edge Function «ai» → OpenAI (калид танҳо дар Supabase Secrets).
/// Роҳи кӯҳна (агар Supabase набошад): сервери худ (server.py → /api/ai) бо рамз.
class MtitrAi {
  /// Рамзи сервери кӯҳна то бастани барнома дар хотира мемонад.
  static String? sessionToken;

  static const system =
      'Ту МТИТР AI — ёвари омӯзгорони мактабҳои Тоҷикистон ҳастӣ. '
      'Ба забони тоҷикӣ (алифбои кириллӣ), возеҳ ва кӯтоҳ ҷавоб деҳ. '
      'Агар маълумот дақиқ набошад, инро бигӯ ва далел насоз.';

  /// Пайваст тавассути Supabase (корбар ворид шудааст).
  static bool get cloud {
    if (!supabaseConfigured) return false;
    try {
      return AuthService.signedIn;
    } catch (_) {
      return false;
    }
  }

  static bool configured(Workspace store) =>
      cloud || store.endpoint.trim().isNotEmpty;

  /// Оё рамзи сервер лозим аст (танҳо барои роҳи кӯҳна).
  static bool needsToken(Workspace store) => !cloud;

  /// 12 паёми охирин ҳамчун гуфтугӯ барои OpenAI.
  static List<Map<String, String>> buildMessages(List<ChatMessage> history) {
    final list = <Map<String, String>>[];
    var size = 0;
    for (final m in history.reversed) {
      if (m.system || m.text.trim().isEmpty) continue;
      if (size + m.text.length > 12000 || list.length >= 12) break;
      list.insert(0, {
        'role': m.mine ? 'user' : 'assistant',
        'content': m.text,
      });
      size += m.text.length;
    }
    // Гуфтугӯ бояд бо саволи корбар оғоз шавад.
    while (list.isNotEmpty && list.first['role'] != 'user') {
      list.removeAt(0);
    }
    return list;
  }

  /// Матни кӯҳна барои сервери худ (server.py).
  static String buildPrompt(List<ChatMessage> history) {
    final lines = [
      for (final m in buildMessages(history))
        '${m['role'] == 'user' ? 'Омӯзгор' : 'МТИТР AI'}: ${m['content']}',
    ];
    return '$system\n\nГуфтугӯ:\n${lines.join('\n')}\n\nМТИТР AI:';
  }

  /// Ҷавоб ба гуфтугӯи чат.
  static Future<String> ask(
    Workspace store,
    String? token,
    List<ChatMessage> history,
  ) async {
    if (cloud) {
      return _cloud({'system': system, 'messages': buildMessages(history)});
    }
    final result = await backend(store, '/api/ai', token ?? '', {
      'prompt': buildPrompt(history),
    });
    return _text(result['text']);
  }

  /// Як дархости алоҳида (масалан, «Ёвари AI» барои пешнавис).
  static Future<String> complete(
    Workspace store,
    String prompt, {
    String? token,
  }) async {
    if (cloud) return _cloud({'prompt': prompt});
    final result = await backend(store, '/api/ai', token ?? '', {
      'prompt': prompt,
    });
    return _text(result['text']);
  }

  static Future<String> _cloud(Map<String, Object> body) async {
    try {
      final res = await supabase.functions.invoke('ai', body: body);
      final data = res.data;
      if (data is Map && data['text'] is String) return _text(data['text']);
      throw FormatException(
        data is Map && data['error'] is String
            ? data['error'] as String
            : 'МТИТР AI ҷавоб надод. Боз кӯшиш кунед.',
      );
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw FormatException(details['error'] as String);
      }
      throw FormatException(
        e.status == 404
            ? 'Функсияи «ai» дар Supabase ёфт нашуд.'
            : 'МТИТР AI ҷавоб надод (${e.status}).',
      );
    }
  }

  static String _text(Object? value) {
    final text = '${value ?? ''}'.trim();
    if (text.isEmpty) {
      throw const FormatException('МТИТР AI ҷавоб надод. Боз кӯшиш кунед.');
    }
    return text;
  }
}
