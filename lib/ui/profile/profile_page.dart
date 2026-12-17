// lib/ui/profile/profile_page.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_store.dart';
import '../../cloud/auth_service.dart';
import '../../cloud/supabase_config.dart';
import '../../data.dart';
import '../../profile/my_info.dart';
import '../chat/chat_style.dart';
import '../common.dart';
import '../fx/fx_background.dart';
import '../fx/fx_colors.dart';
import '../fx/fx_glass.dart';
import '../fx/fx_nav.dart';
import '../home_dark_parts.dart';
import 'my_info_dialog.dart';
import 'profile_settings.dart';

/// Саҳифаи «Профил» (Liquid Glass).
/// Компютер: чап — корти профил ва «Маълумоти ман», рост — омор, танзимот ва ҳисоб.
/// Телефон: ҳамааш дар як сутун.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.store,
    required this.chats,
    required this.page,
    required this.onSelectPage,
    required this.onTheme,
    required this.onInfoChanged,
    required this.onOpenHelper,
    super.key,
  });
  final Workspace store;
  final ChatStore chats;
  final int page;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onTheme;

  /// Пас аз нигоҳдорӣ — то саҳифаи асосӣ ном ва аксро нав кунад.
  final ValueChanged<MyInfo> onInfoChanged;
  final VoidCallback onOpenHelper;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  MyInfo? info;
  String role = 'Омӯзгор';

  @override
  void initState() {
    super.initState();
    MyInfo.load().then((value) {
      if (mounted) setState(() => info = value);
    });
    loadRole();
  }

  /// Нақш аз Supabase (агар ворид шуда бошад): Омӯзгор ё Admin.
  Future<void> loadRole() async {
    if (!supabaseConfigured) return;
    try {
      if (!AuthService.signedIn) return;
      final profile = await AuthService.profile();
      if (mounted && profile != null) {
        setState(() => role = profile.isAdmin ? 'Admin' : 'Омӯзгор');
      }
    } catch (_) {}
  }

  Future<void> update(MyInfo next) async {
    await next.save();
    if (!mounted) return;
    setState(() => info = next);
    widget.onInfoChanged(next);
  }

  Future<void> editInfo() async {
    final current = info;
    if (current == null) return;
    final next = await showMyInfoDialog(context, current);
    if (next == null || !mounted) return;
    await runAction(context, () async {
      await update(next);
      if (mounted) message(context, 'Маълумоти ман нигоҳ дошта шуд.');
    });
  }

  Future<void> pickPhoto() => runAction(context, () async {
    final current = info;
    if (current == null) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (bytes == null) return;
    if (bytes.length > MyInfo.maxPhotoBytes) {
      throw const FormatException(
        'Акс аз 2 МБ калон аст. Акси хурдтар интихоб кунед.',
      );
    }
    await update(current.copyWith(photo: bytes));
  });

  Future<void> removePhoto() => runAction(context, () async {
    final current = info;
    if (current != null) await update(current.copyWith(removePhoto: true));
  });

  // ---------- Омор (танҳо рақамҳои воқеӣ) ----------

  (int, int, int) get stats {
    final docs = widget.store.records
        .where((r) => r.section != 29 && r.section != 33)
        .toList();
    final now = DateTime.now();
    final month = docs.where((r) {
      final t = DateTime.tryParse(r.updated)?.toLocal();
      return t != null && t.year == now.year && t.month == now.month;
    }).length;
    final groups = widget.chats.chats
        .where((c) => c.kind == ChatKind.group)
        .length;
    return (docs.length, month, groups);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final current = info;
    return Scaffold(
      backgroundColor: Fx.deepSpace,
      body: FxBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: current == null
                    ? const Center(
                        child: CircularProgressIndicator(color: Fx.cyan),
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(
                              wide ? 32 : 16,
                              20,
                              wide ? 32 : 16,
                              24,
                            ),
                            children: [
                              const Text(
                                'Профил',
                                style: TextStyle(
                                  color: Fx.crystal,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (wide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 11,
                                      child: Column(children: _left(current)),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 9,
                                      child: Column(children: _right()),
                                    ),
                                  ],
                                )
                              else ...[
                                ..._left(current),
                                const SizedBox(height: 16),
                                ..._right(),
                              ],
                            ],
                          ),
                        ),
                      ),
              ),
              FxNavBar(index: widget.page, onSelect: widget.onSelectPage),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _left(MyInfo i) => [
    _header(i),
    const SizedBox(height: 16),
    _myInfo(i),
  ];

  List<Widget> _right() {
    final (docs, month, groups) = stats;
    return [
      Row(
        children: [
          Expanded(
            child: DarkStat(
              icon: Icons.folder_outlined,
              color: Fx.sky,
              value: docs,
              label: 'Ҳуҷҷатҳо',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DarkStat(
              icon: Icons.event_available_outlined,
              color: Fx.emerald,
              value: month,
              label: 'Дар ин моҳ',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DarkStat(
              icon: Icons.groups_outlined,
              color: Fx.purple,
              value: groups,
              label: 'Гурӯҳҳо',
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      ProfileSettings(
        store: widget.store,
        onTheme: widget.onTheme,
        onOpenHelper: widget.onOpenHelper,
      ),
    ];
  }

  // ---------- Корти профил ----------

  Widget _header(MyInfo i) {
    final name = i.fullName.isEmpty ? 'Номи худро нависед' : i.fullName;
    final details = [
      i.position,
      [i.school, i.city].where((s) => s.trim().isNotEmpty).join(' · '),
    ].where((s) => s.trim().isNotEmpty).toList();
    return FxGlass(
      radius: 26,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          _avatar(i),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: i.fullName.isEmpty ? Fx.titanium : Fx.crystal,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                for (final d in details)
                  Text(
                    d,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: chatMuted.copyWith(fontSize: 13.5),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Fx.cyan.withValues(alpha: .14),
                    border: Border.all(color: Fx.cyan.withValues(alpha: .5)),
                  ),
                  child: Text(
                    role,
                    style: const TextStyle(
                      color: Fx.cyan,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          FxPill(label: 'Таҳрир', icon: Icons.edit_outlined, onTap: editInfo),
        ],
      ),
    );
  }

  Widget _avatar(MyInfo i) {
    final photo = i.photo;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Fx.sapphire, Fx.cyan]),
            border: Border.all(color: Fx.cyan, width: 2),
            boxShadow: [
              BoxShadow(color: Fx.cyan.withValues(alpha: .35), blurRadius: 18),
            ],
          ),
          child: ClipOval(
            child: photo != null
                ? Image.memory(photo, fit: BoxFit.cover, width: 84, height: 84)
                : Center(
                    child: i.initials.isEmpty
                        ? const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                            size: 42,
                          )
                        : Text(
                            i.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
          ),
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: PopupMenuButton<String>(
            tooltip: 'Акси профил',
            color: const Color(0xff0A1D38),
            onSelected: (v) => v == 'remove' ? removePhoto() : pickPhoto(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'pick',
                child: Text(
                  photo == null ? 'Интихоби акс' : 'Иваз кардани акс',
                  style: const TextStyle(color: Fx.crystal),
                ),
              ),
              if (photo != null)
                const PopupMenuItem(
                  value: 'remove',
                  child: Text(
                    'Гирифтани акс',
                    style: TextStyle(color: Color(0xffFF6B6B)),
                  ),
                ),
            ],
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Fx.electric,
                border: Border.all(color: Fx.deepSpace, width: 2),
              ),
              child: const Icon(
                Icons.photo_camera_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Маълумоти ман ----------

  Widget _myInfo(MyInfo i) {
    final items = <(String, String, IconData)>[
      ('Фан(ҳо)', i.subjects, Icons.menu_book_outlined),
      ('Синфҳо', i.classes, Icons.groups_outlined),
      ('Мактаб', i.school, Icons.apartment_outlined),
      ('Шаҳр / ноҳия', i.city, Icons.location_on_outlined),
      ('Директор', i.director, Icons.badge_outlined),
      ('Телефон', i.phone, Icons.phone_outlined),
    ];
    return FxGlass(
      radius: 24,
      padding: const EdgeInsets.all(16),
      onTap: editInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: DarkHeading('Маълумоти ман')),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_fix_high_rounded,
                      size: 15,
                      color: Fx.emerald,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Ҳуҷҷатҳоро худкор пур мекунад',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Fx.emerald.withValues(alpha: .9),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (i.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Маълумоти худро як бор пур кунед — мактаб, директор ва шаҳр дар ифтихорнома ва маълумотнома худкор гузошта мешаванд.',
                style: chatMuted.copyWith(height: 1.4),
              ),
            ),
          LayoutBuilder(
            builder: (context, box) => GridView.count(
              crossAxisCount: box.maxWidth >= 420 ? 2 : 1,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: box.maxWidth >= 420 ? 3.6 : 5.5,
              children: [
                for (final (label, value, icon) in items)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withValues(alpha: .04),
                      border: Border.all(color: Fx.cyan.withValues(alpha: .22)),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: Fx.cyan),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: chatMuted.copyWith(fontSize: 11),
                              ),
                              Text(
                                value.trim().isEmpty ? 'Пур кунед' : value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: value.trim().isEmpty
                                      ? Fx.titanium.withValues(alpha: .6)
                                      : Fx.crystal,
                                  fontWeight: FontWeight.w700,
                                  fontStyle: value.trim().isEmpty
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                            ],
                          ),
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
}
