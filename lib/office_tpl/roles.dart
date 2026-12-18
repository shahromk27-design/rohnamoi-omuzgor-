// lib/office_tpl/roles.dart
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';

/// Нақши корбари ҷорӣ аз Supabase (profiles.role).
/// Идораи «Намунаҳо» танҳо барои admin ва ёрдамчии ӯ (editor).
/// ДИҚҚАТ: ҳуқуқи воқеӣ дар сервер (Supabase RLS) санҷида мешавад;
/// ин танҳо барои нишон додан ё пинҳон кардани тугмаҳост.
class Roles {
  static String? cloudRole;

  static bool get isAdmin => cloudRole == 'admin';

  static bool get canManageTemplates =>
      cloudRole == 'admin' || cloudRole == 'editor';

  static Future<void> load() async {
    cloudRole = null;
    if (!supabaseConfigured) return;
    try {
      if (!AuthService.signedIn) return;
      cloudRole = (await AuthService.profile())?.role;
    } catch (_) {
      // Бе интернет — нақш маълум нест, тугмаҳои идора пинҳон мемонанд.
    }
  }
}
