// lib/ui/profile/profile_settings.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../cloud/auth_service.dart';
import '../../cloud/supabase_config.dart';
import '../../data.dart';
import '../../office_tpl/roles.dart';
import '../chat/chat_style.dart';
import '../common.dart';
import '../dialogs.dart';
import '../fx/fx_colors.dart';
import '../fx/fx_glass.dart';

const appVersion = '1.0.1';

/// Танзимот ва ҳисоб: мавзӯъ, «Камтар ҳаракат», сервери МТИТР AI,
/// иваз кардани парол, «Дар бораи барнома» ва баромадан.
class ProfileSettings extends StatefulWidget {
  const ProfileSettings({
    required this.store,
    required this.onTheme,
    required this.onOpenHelper,
    super.key,
  });
  final Workspace store;
  final VoidCallback onTheme;
  final VoidCallback onOpenHelper;
  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

/// Ҳолати санҷиши сервер.
enum _Check { none, checking, ok, failed }

class _ProfileSettingsState extends State<ProfileSettings> {
  _Check check = _Check.none;

  @override
  void initState() {
    super.initState();
    Roles.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  Workspace get store => widget.store;
  bool get cloud {
    if (!supabaseConfigured) return false;
    try {
      return AuthService.signedIn;
    } catch (_) {
      return false;
    }
  }

  // ---------- МТИТР AI ----------

  Future<void> configureServer() async {
    final value = await ask(
      context,
      'Сервери МТИТР AI',
      'Суроғаи HTTPS',
      initial: store.endpoint,
    );
    if (value == null || !mounted) return;
    await runAction(context, () async {
      final text = value.trim();
      if (text.isNotEmpty) {
        final uri = Uri.tryParse(text);
        final local = uri?.host == '127.0.0.1' || uri?.host == 'localhost';
        if (uri == null ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            (!local && uri.scheme != 'https') ||
            (local && !['http', 'https'].contains(uri.scheme))) {
          throw const FormatException('Суроғаи дурусти HTTPS ворид кунед.');
        }
      }
      await store.server(text);
      if (mounted) setState(() => check = _Check.none);
    });
  }

  /// /api/health-ро месанҷад — сервер ҷавоб медиҳад ё не.
  Future<void> testServer() async {
    if (store.endpoint.isEmpty) {
      message(context, 'Аввал суроғаи серверро гузоред.');
      return;
    }
    setState(() => check = _Check.checking);
    try {
      final uri = Uri.parse(
        store.endpoint,
      ).replace(path: '/api/health', query: null, fragment: null);
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (mounted) {
        setState(
          () => check = response.statusCode == 200 ? _Check.ok : _Check.failed,
        );
      }
    } catch (_) {
      if (mounted) setState(() => check = _Check.failed);
    }
  }

  // ---------- Ҳисоб ----------

  Future<void> changePassword() async {
    if (!cloud) {
      message(
        context,
        'Иваз кардани парол пас аз пайвастшавӣ ба Supabase ва воридшавӣ дастрас мешавад.',
      );
      return;
    }
    final value = await ask(
      context,
      'Пароли нав',
      'Ақаллан 6 аломат',
      secret: true,
    );
    if (value == null || !mounted) return;
    final error = checkPassword(value);
    if (error != null) {
      message(context, error);
      return;
    }
    final repeat = await ask(
      context,
      'Такрори парол',
      'Паролро боз нависед',
      secret: true,
    );
    if (repeat == null || !mounted) return;
    if (repeat != value) {
      message(context, 'Паролҳо мувофиқ нестанд.');
      return;
    }
    await runAction(context, () async {
      try {
        await supabase.auth.updateUser(UserAttributes(password: value));
      } on AuthException catch (e) {
        throw FormatException('Парол иваз нашуд: ${e.message}');
      }
      if (mounted) message(context, 'Парол иваз шуд.');
    });
  }

  Future<void> signOut() async {
    if (!cloud) {
      message(
        context,
        'Шумо ҳоло бе ҳисоб (дар ҳамин компютер) кор мекунед. Баромадан лозим нест.',
      );
      return;
    }
    if (!await confirm(
      context,
      'Баромадан аз ҳисоб',
      'Барои кори дубора номи корбар ва паролро ворид мекунед.',
    )) {
      return;
    }
    if (!mounted) return;
    await runAction(context, AuthService.signOut);
  }

  void about() => showDialog<void>(
    context: context,
    builder: (context) => FxDialog(
      title: 'Дар бораи барнома',
      actions: [
        FilledButton.icon(
          style: fxPrimary(),
          onPressed: () {
            Navigator.pop(context);
            widget.onOpenHelper();
          },
          icon: const Icon(Icons.support_agent_rounded, size: 18),
          label: const Text('Мушовир'),
        ),
      ],
      child: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.code_rounded, color: Fx.cyan, size: 34),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Роҳнамои омӯзгор',
                    style: TextStyle(
                      color: Fx.crystal,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text('Версия $appVersion', style: chatMuted),
            SizedBox(height: 12),
            Text(
              '«Маорифи рақамӣ — ояндаи дурахшон»',
              style: TextStyle(
                color: Fx.cyan,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Фазои кории омӯзгор: намунаҳои ҳуҷҷатҳо, ифтихорнома ва маълумотнома, '
              'тақвим, тестҳо, китобхона, Python, чатҳо ва МТИТР AI — ҳама дар як ҷо.',
              style: TextStyle(color: Fx.crystal, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              'Саволҳо дар бораи кор бо барнома — ба «Мушовири Роҳнамои омӯзгор» дар бахши «Чатҳо».',
              style: chatMuted,
            ),
          ],
        ),
      ),
    ),
  );

  // ---------- Намоиш ----------

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _group([
        _switch(
          icon: Icons.dark_mode_outlined,
          title: 'Мавзӯи торик',
          subtitle: 'Барои саҳифаҳои дигари барнома',
          value: !store.light,
          onChanged: (_) {
            widget.onTheme();
            setState(() {});
          },
        ),
        _switch(
          icon: Icons.motion_photos_pause_outlined,
          title: 'Камтар ҳаракат',
          subtitle: 'Аниматсияҳоро хомӯш мекунад (барои компютерҳои заиф)',
          value: FxPrefs.reduceMotion,
          onChanged: (v) async {
            await FxPrefs.setReduceMotion(v);
            if (mounted) setState(() {});
          },
        ),
        _switch(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Ҳолати санҷиш: admin',
          subtitle:
              'Муваққатӣ — то тайёр шудани admin: «Бор кардани намуна» дар «Намунаҳо»',
          value: Roles.devAdmin,
          onChanged: (v) async {
            await Roles.setDevAdmin(v);
            if (mounted) setState(() {});
          },
        ),
        _row(
          icon: Icons.auto_awesome,
          title: 'МТИТР AI · сервер',
          subtitle: store.endpoint.isEmpty
              ? 'Пайваст нашудааст — пахш кунед'
              : store.endpoint,
          onTap: configureServer,
          trailing: _checkButton(),
        ),
      ]),
      const SizedBox(height: 12),
      _group([
        _row(
          icon: Icons.lock_outline_rounded,
          title: 'Иваз кардани парол',
          onTap: changePassword,
        ),
        _row(
          icon: Icons.info_outline_rounded,
          title: 'Дар бораи барнома',
          subtitle: 'Версия $appVersion',
          onTap: about,
        ),
        _row(
          icon: Icons.logout_rounded,
          title: 'Баромадан аз ҳисоб',
          onTap: signOut,
          danger: true,
        ),
      ]),
    ],
  );

  Widget _checkButton() {
    final (String label, Color color, IconData? icon) = switch (check) {
      _Check.none => ('Санҷиш', Fx.cyan, null),
      _Check.checking => ('…', Fx.cyan, null),
      _Check.ok => ('Кор мекунад', Fx.emerald, Icons.check_circle_rounded),
      _Check.failed => (
        'Пайваст нашуд',
        const Color(0xffFF6B6B),
        Icons.error_outline_rounded,
      ),
    };
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: check == _Check.checking ? null : testServer,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: .6)),
          color: color.withValues(alpha: .1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(List<Widget> children) => FxGlass(
    radius: 22,
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: 56,
              color: Fx.cyan.withValues(alpha: .12),
            ),
          child,
        ],
      ],
    ),
  );

  Widget _row({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    bool danger = false,
  }) {
    final color = danger ? const Color(0xffFF6B6B) : Fx.cyan;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(
          color: danger ? color : Fx.crystal,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: chatMuted,
            ),
      trailing:
          trailing ??
          Icon(
            Icons.chevron_right_rounded,
            color: danger ? color : Fx.titanium,
          ),
    );
  }

  Widget _switch({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => SwitchListTile(
    value: value,
    onChanged: onChanged,
    secondary: Icon(icon, color: Fx.cyan),
    activeThumbColor: Colors.white,
    activeTrackColor: Fx.electric,
    inactiveThumbColor: Fx.titanium,
    inactiveTrackColor: Colors.white.withValues(alpha: .12),
    title: Text(
      title,
      style: const TextStyle(color: Fx.crystal, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(subtitle, style: chatMuted),
  );
}
