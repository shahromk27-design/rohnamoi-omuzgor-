// lib/office_tpl/roles.dart
import 'package:shared_preferences/shared_preferences.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';

/// Кӣ намуна бор карда метавонад: admin ва ёрдамчии ӯ (editor).
/// То тайёр шудани admin — калиди муваққатии «Ҳолати санҷиш: admin» дар Профил.
/// ДИҚҚАТ: ҳуқуқи воқеӣ дар сервер (Supabase RLS) санҷида мешавад; ин танҳо барои намоиши тугмаҳост.
class Roles {
  static const _devKey = 'dev_admin_mode';
  static bool devAdmin = false;
  static String? cloudRole;

  static bool get canManageTemplates =>
      devAdmin || cloudRole == 'admin' || cloudRole == 'editor';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    devAdmin = prefs.getBool(_devKey) ?? false;
    if (!supabaseConfigured) return;
    try {
      if (!AuthService.signedIn) return;
      cloudRole = (await AuthService.profile())?.role;
    } catch (_) {
      // Бе интернет — нақш маълум нест, тугмаҳои admin пинҳон мемонанд.
    }
  }

  static Future<void> setDevAdmin(bool value) async {
    devAdmin = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_devKey, value);
  }
}
