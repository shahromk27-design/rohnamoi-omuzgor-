// lib/cloud/supabase_config.dart
import 'package:supabase_flutter/supabase_flutter.dart';

/// Суроғаи лоиҳа: https://РАМЗИ_ЛОИҲА.supabase.co (бе /rest/v1/ дар охир).
const supabaseUrl = 'https://qaabbweapzpeqlifavlf.supabase.co';

/// Танҳо калиди Publishable (sb_publishable_...).
/// Калиди secret (sb_secret_...)-ро ҲЕҶ ГОҲ дар ин ҷо нагузоред.
const supabaseAnonKey = 'sb_publishable_UikeVHWV2JeERRKJJX1JGw_5FNJj3RF';

/// Оё суроға ва калид гузошта шудаанд.
bool get supabaseConfigured =>
    !supabaseUrl.contains('XXXX') && !supabaseAnonKey.startsWith('ҶОИ');

/// Суроғаро ба шакли дуруст меорад:
/// https://abc.supabase.co/rest/v1/  → https://abc.supabase.co
/// https://supabase.com/dashboard/project/abc → https://abc.supabase.co
String get supabaseCleanUrl {
  var url = supabaseUrl.trim();
  final dashboard = RegExp(
    r'supabase\.com/dashboard/project/([a-z0-9]+)',
  ).firstMatch(url);
  if (dashboard != null) {
    return 'https://${dashboard.group(1)}.supabase.co';
  }
  if (!url.startsWith('http')) url = 'https://$url';
  url = url.replaceAll(RegExp(r'/+$'), '');
  url = url.replaceAll(RegExp(r'/(rest|auth|storage|realtime)/v1.*$'), '');
  return url.replaceAll(RegExp(r'/+$'), '');
}

/// Як маротиба дар оғози барнома иҷро мешавад.
Future<void> initSupabase() async {
  await Supabase.initialize(
    url: supabaseCleanUrl,
    publishableKey: supabaseAnonKey.trim(),
  );
}
