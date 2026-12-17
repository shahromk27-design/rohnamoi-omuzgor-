// lib/cloud/supabase_config.dart
import 'package:supabase_flutter/supabase_flutter.dart';

/// Аз Supabase → Project Settings → API нусха бардоред.
/// Калиди anon (ё Publishable key) барои барнома бехатар аст,
/// чунки ҳуқуқҳо дар сервер бо RLS муҳофизат шудаанд.
/// Калиди service_role-ро ҲЕҶ ГОҲ дар ин ҷо нагузоред.
const supabaseUrl = 'https://qaabbweapzpeqlifavlf.supabase.co/rest/v1/';
const supabaseAnonKey = 'sb_publishable_UikeVHWV2JeERRKJJX1JGw_5FNJj3RF';

/// Оё суроға ва калид гузошта шудаанд.
bool get supabaseConfigured =>
    !supabaseUrl.contains('XXXX') && !supabaseAnonKey.startsWith('ҶОИ');

/// Як маротиба дар оғози барнома иҷро мешавад.
Future<void> initSupabase() async {
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
}
