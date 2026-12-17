// lib/ui/chat/group_dialogs.dart
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_store.dart';
import '../fx/fx_colors.dart';
import 'chat_style.dart';

const _groupIcons = <IconData>[
  Icons.groups_rounded,
  Icons.menu_book_rounded,
  Icons.science_rounded,
  Icons.memory_rounded,
  Icons.calculate_rounded,
  Icons.palette_rounded,
  Icons.sports_soccer_rounded,
  Icons.school_rounded,
];

const _groupColors = <Color>[
  Fx.purple,
  Fx.cyan,
  Fx.emerald,
  Fx.gold,
  Fx.pink,
  Fx.sky,
];

/// «Гурӯҳи нав» ё таҳрири гурӯҳ (агар [edit] дода шавад — танҳо барои сохтаи гурӯҳ).
/// Натиҷа: гурӯҳи сохташуда/навшуда ё null.
Future<Chat?> showGroupDialog(
  BuildContext context,
  ChatStore store, {
  Chat? edit,
}) => showDialog<Chat>(
  context: context,
  builder: (_) => _GroupDialog(store: store, edit: edit),
);

class _GroupDialog extends StatefulWidget {
  const _GroupDialog({required this.store, this.edit});
  final ChatStore store;
  final Chat? edit;
  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late final name = TextEditingController(text: widget.edit?.title ?? '');
  late final about = TextEditingController(
    text: widget.edit?.description ?? '',
  );
  late IconData icon = widget.edit?.icon ?? _groupIcons.first;
  late Color color = widget.edit?.color ?? _groupColors.first;
  late final Set<String> picked = {
    for (final m in widget.edit?.members ?? const <ChatMember>[]) m.id,
  };
  String query = '';
  String? nameError, membersError;

  bool get editing => widget.edit != null;

  @override
  void dispose() {
    name.dispose();
    about.dispose();
    super.dispose();
  }

  void submit() {
    setState(() {
      nameError = name.text.trim().length < 2
          ? 'Номи гурӯҳро нависед (ақаллан 2 ҳарф)'
          : null;
      membersError = picked.isEmpty ? 'Ақаллан як аъзо интихоб кунед' : null;
    });
    if (nameError != null || membersError != null) return;
    final members = [
      for (final m in widget.store.colleagues)
        if (picked.contains(m.id)) m,
    ];
    if (editing) {
      widget.store.updateGroup(
        widget.edit!,
        name: name.text,
        description: about.text,
        members: members,
      );
      Navigator.pop(context, widget.edit);
    } else {
      final chat = widget.store.createGroup(
        name: name.text,
        description: about.text,
        icon: icon,
        color: color,
        members: members,
      );
      Navigator.pop(context, chat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = [
      for (final m in widget.store.colleagues)
        if (query.isEmpty ||
            m.name.toLowerCase().contains(query.toLowerCase()) ||
            m.role.toLowerCase().contains(query.toLowerCase()))
          m,
    ];
    return FxDialog(
      title: editing ? 'Таҳрири гурӯҳ' : 'Гурӯҳи нав',
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Бекор', style: TextStyle(color: Fx.titanium)),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: submit,
          style: fxPrimary(),
          child: Text(editing ? 'Нигоҳ доштан' : 'Сохтан'),
        ),
      ],
      child: ListView(
        shrinkWrap: true,
        children: [
          TextField(
            controller: name,
            autofocus: !editing,
            maxLength: 60,
            style: const TextStyle(color: Fx.crystal),
            cursorColor: Fx.cyan,
            onChanged: (_) {
              if (nameError != null) setState(() => nameError = null);
            },
            decoration: fxInput(
              label: 'Номи гурӯҳ',
              hint: 'Омӯзгорони синфҳои ибтидоӣ',
              icon: Icons.edit_rounded,
              error: nameError,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: about,
            maxLength: 120,
            style: const TextStyle(color: Fx.crystal),
            cursorColor: Fx.cyan,
            decoration: fxInput(
              label: 'Тавсиф (ихтиёрӣ)',
              hint: 'Мавзӯи гурӯҳ',
              icon: Icons.notes_rounded,
            ),
          ),
          if (!editing) ...[
            const SizedBox(height: 6),
            const Text('Нишона ва ранг', style: chatMuted),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in _groupIcons)
                  _pick(
                    selected: i == icon,
                    onTap: () => setState(() => icon = i),
                    child: Icon(
                      i,
                      color: i == icon ? color : Fx.titanium,
                      size: 22,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              children: [
                for (final c in _groupColors)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => color = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c == color ? Colors.white : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: c == color
                            ? [BoxShadow(color: c, blurRadius: 10)]
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Аъзоён · интихоб шуд: ${picked.length}',
                  style: chatMuted,
                ),
              ),
              if (membersError != null)
                Text(
                  membersError!,
                  style: const TextStyle(
                    color: Color(0xffFF6B6B),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            style: const TextStyle(color: Fx.crystal),
            cursorColor: Fx.cyan,
            onChanged: (v) => setState(() => query = v.trim()),
            decoration: fxInput(
              hint: 'Ҷустуҷӯи ҳамкор',
              icon: Icons.search_rounded,
            ),
          ),
          const SizedBox(height: 6),
          if (people.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('Ҳамкор ёфт нашуд', style: chatMuted)),
            ),
          for (final m in people)
            CheckboxListTile(
              value: picked.contains(m.id),
              onChanged: (v) => setState(() {
                v == true ? picked.add(m.id) : picked.remove(m.id);
                membersError = null;
              }),
              activeColor: Fx.electric,
              checkColor: Colors.white,
              side: const BorderSide(color: Fx.titanium),
              contentPadding: EdgeInsets.zero,
              title: Text(
                m.name,
                style: const TextStyle(
                  color: Fx.crystal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(m.role, style: chatMuted),
              secondary: CircleAvatar(
                backgroundColor: Fx.sapphire,
                child: Text(
                  m.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pick({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: selected
            ? color.withValues(alpha: .18)
            : Colors.white.withValues(alpha: .04),
        border: Border.all(
          color: selected ? color : Fx.cyan.withValues(alpha: .2),
        ),
      ),
      child: Center(child: child),
    ),
  );
}

/// «Чати нав»: интихоби ҳамкор. Натиҷа: чати шахсӣ ё null.
Future<Chat?> showNewChatDialog(BuildContext context, ChatStore store) =>
    showDialog<Chat>(
      context: context,
      builder: (context) => FxDialog(
        title: 'Чати нав',
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final m in store.colleagues)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: Fx.sapphire,
                  child: Text(
                    m.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  m.name,
                  style: const TextStyle(
                    color: Fx.crystal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  m.online ? '${m.role} · онлайн' : m.role,
                  style: chatMuted,
                ),
                trailing: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Fx.cyan,
                ),
                onTap: () => Navigator.pop(context, store.directWith(m)),
              ),
          ],
        ),
      ),
    );

/// Рӯйхати аъзоёни гурӯҳ. Сохтаи гурӯҳ метавонад аъзоро хориҷ кунад.
Future<void> showMembersDialog(
  BuildContext context,
  ChatStore store,
  Chat chat,
) => showDialog<void>(
  context: context,
  builder: (context) => StatefulBuilder(
    builder: (context, setState) {
      final owner = chat.owner == ChatStore.me;
      return FxDialog(
        title: 'Аъзоён · ${chat.members.length + 1}',
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Fx.electric,
                child: Icon(Icons.person_rounded, color: Colors.white),
              ),
              title: const Text(
                'Шумо',
                style: TextStyle(
                  color: Fx.crystal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                owner ? 'Роҳбари гурӯҳ' : 'Аъзо',
                style: chatMuted,
              ),
            ),
            for (final m in chat.members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: Fx.sapphire,
                  child: Text(
                    m.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  m.name,
                  style: const TextStyle(
                    color: Fx.crystal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${m.role}${chat.owner == m.id ? ' · роҳбари гурӯҳ' : ''}${m.online ? ' · онлайн' : ''}',
                  style: chatMuted,
                ),
                trailing: owner && chat.members.length > 1
                    ? IconButton(
                        tooltip: 'Хориҷ кардан',
                        icon: const Icon(
                          Icons.person_remove_outlined,
                          color: Color(0xffFF6B6B),
                        ),
                        onPressed: () {
                          store.updateGroup(
                            chat,
                            members: chat.members
                                .where((x) => x.id != m.id)
                                .toList(),
                          );
                          setState(() {});
                        },
                      )
                    : null,
              ),
          ],
        ),
      );
    },
  ),
);
