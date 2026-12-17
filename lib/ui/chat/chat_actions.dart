// lib/ui/chat/chat_actions.dart
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_store.dart';
import '../dialogs.dart';
import '../fx/fx_colors.dart';
import 'group_dialogs.dart';

/// Менюи амалҳои чат — ҳам дар гуфтугӯ (⋮), ҳам дар рӯйхат (тугмаи рости муш / дароз пахш).
List<PopupMenuEntry<String>> chatMenuItems(ChatStore store, Chat chat) {
  PopupMenuItem<String> item(
    String value,
    IconData icon,
    String text, {
    bool danger = false,
  }) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 20, color: danger ? _red : Fx.cyan),
        const SizedBox(width: 12),
        Text(text, style: TextStyle(color: danger ? _red : Fx.crystal)),
      ],
    ),
  );
  return [
    if (chat.kind == ChatKind.group) ...[
      item('members', Icons.people_outline_rounded, 'Аъзоён'),
      if (chat.owner == ChatStore.me)
        item('edit', Icons.edit_outlined, 'Таҳрири гурӯҳ'),
    ],
    item('clear', Icons.cleaning_services_outlined, 'Тоза кардани гуфтугӯ'),
    if (store.canLeave(chat))
      item('leave', Icons.logout_rounded, 'Баромадан аз гурӯҳ', danger: true),
    if (store.canDelete(chat))
      item(
        'delete',
        Icons.delete_outline_rounded,
        chat.kind == ChatKind.group ? 'Нест кардани гурӯҳ' : 'Нест кардани чат',
        danger: true,
      ),
  ];
}

const _red = Color(0xffFF6B6B);

/// Иҷрои амали интихобшуда. [onRemoved] — вақте ки чат аз рӯйхат рафт (масалан, бастани гуфтугӯ дар телефон).
Future<void> runChatAction(
  BuildContext context,
  ChatStore store,
  Chat chat,
  String action, {
  VoidCallback? onRemoved,
}) async {
  // Messenger пеш аз нест кардан гирифта мешавад — баъд widget метавонад баста шавад.
  final messenger = ScaffoldMessenger.maybeOf(context);
  switch (action) {
    case 'members':
      await showMembersDialog(context, store, chat);
    case 'edit':
      await showGroupDialog(context, store, edit: chat);
    case 'clear':
      if (await confirm(
        context,
        'Тоза кардани гуфтугӯ',
        'Ҳамаи паёмҳои «${chat.title}» нест карда мешаванд. Чат худаш мемонад.',
      )) {
        store.clear(chat);
      }
    case 'leave':
      if (await confirm(
        context,
        'Баромадан аз гурӯҳ',
        'Шумо аз гурӯҳи «${chat.title}» мебароед ва паёмҳои навро намегиред.',
      )) {
        _remove(
          store,
          chat,
          messenger,
          'Шумо аз гурӯҳи «${chat.title}» баромадед',
          onRemoved,
        );
      }
    case 'delete':
      final group = chat.kind == ChatKind.group;
      if (await confirm(
        context,
        group ? 'Нест кардани гурӯҳ' : 'Нест кардани чат',
        group
            ? 'Гурӯҳи «${chat.title}» барои ҳамаи ${chat.members.length + 1} аъзо нест карда мешавад. Паёмҳо гум мешаванд.'
            : 'Чат бо «${chat.title}» ва ҳамаи паёмҳояш нест карда мешавад.',
      )) {
        _remove(
          store,
          chat,
          messenger,
          group ? 'Гурӯҳ нест карда шуд' : 'Чат нест карда шуд',
          onRemoved,
        );
      }
  }
}

void _remove(
  ChatStore store,
  Chat chat,
  ScaffoldMessengerState? messenger,
  String text,
  VoidCallback? onRemoved,
) {
  final index = store.removeChat(chat);
  if (index < 0) return;
  onRemoved?.call();
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Бекор кардан',
          textColor: Fx.cyan,
          onPressed: () => store.restoreChat(chat, index),
        ),
      ),
    );
}
