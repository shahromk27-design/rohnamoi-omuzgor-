// lib/ui/chat/chat_page.dart
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_store.dart';
import '../../data.dart';
import '../../namuna/admin/admin_support_tab.dart';
import '../../office_tpl/roles.dart';
import '../fx/fx_background.dart';
import '../fx/fx_colors.dart';
import '../fx/fx_nav.dart';
import 'chat_list.dart';
import 'chat_room.dart';
import 'chat_style.dart';
import 'group_dialogs.dart';

/// Саҳифаи «Чатҳо» (Liquid Glass).
/// Компютер (≥ 900px): чап — рӯйхат, рост — гуфтугӯ.
/// Телефон: рӯйхат; чатро пахш кунед — гуфтугӯ дар саҳифаи алоҳида.
class ChatPage extends StatefulWidget {
  const ChatPage({
    required this.store,
    required this.workspace,
    required this.sections,
    required this.page,
    required this.onSelectPage,
    required this.onOpenAction,
    super.key,
  });
  final ChatStore store;
  final Workspace workspace;
  final List<Section> sections;
  final int page;
  final ValueChanged<int> onSelectPage;

  /// Амалҳое, ки берун аз чат мебаранд (Намунаҳо, Ифтихорнома, бахш).
  final void Function(HelperAction action) onOpenAction;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  String? selectedId;

  ChatStore get store => widget.store;
  bool get wide => MediaQuery.sizeOf(context).width >= 900;

  Chat? get selected {
    for (final c in store.chats) {
      if (c.id == selectedId) return c;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    Roles.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  void open(Chat chat) {
    // Барои маъмурият «Мушовир» — рӯйхати саволҳои ҳамаи омӯзгорон.
    if (chat.kind == ChatKind.helper &&
        store.supportLive &&
        Roles.canManageTemplates) {
      Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const SupportInboxPage()),
      );
      return;
    }
    store.markRead(chat);
    if (wide) {
      setState(() => selectedId = chat.id);
    } else {
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => _PhoneRoom(chat: chat, room: _room),
        ),
      );
    }
  }

  ChatRoom _room(Chat chat, {VoidCallback? onBack}) => ChatRoom(
    key: ValueKey(chat.id),
    store: store,
    chat: chat,
    workspace: widget.workspace,
    sections: widget.sections,
    onBack: onBack,
    onAction: (action) => handle(action, fromPhoneRoom: onBack != null),
  );

  /// Тугмаҳои мушовир: чатҳои дохилӣ ин ҷо, дигарон — ба dashboard.
  Future<void> handle(HelperAction action, {bool fromPhoneRoom = false}) async {
    if (fromPhoneRoom) Navigator.pop(context);
    switch (action.target) {
      case HelperTarget.aiChat:
        open(store.aiChat);
      case HelperTarget.helperChat:
        open(store.helperChat);
      case HelperTarget.newGroup:
        await newGroup();
      default:
        widget.onOpenAction(action);
    }
  }

  Future<void> newGroup() async {
    final chat = await showGroupDialog(context, store);
    if (chat != null && mounted) open(chat);
  }

  Future<void> newChat() async {
    final chat = await showNewChatDialog(context, store);
    if (chat != null && mounted) open(chat);
  }

  @override
  Widget build(BuildContext context) {
    final list = ChatList(
      store: store,
      selectedId: wide ? selectedId : null,
      onOpen: open,
      onNewChat: newChat,
      onNewGroup: newGroup,
    );
    return Scaffold(
      backgroundColor: Fx.deepSpace,
      body: FxBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        wide ? 24 : 0,
                        wide ? 16 : 0,
                        wide ? 24 : 0,
                        8,
                      ),
                      child: wide ? _twoPanes(list) : list,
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

  Widget _twoPanes(Widget list) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final chat = selected;
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: Colors.white.withValues(alpha: .04),
          border: Border.all(color: Fx.cyan.withValues(alpha: .25)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(width: 360, child: list),
            VerticalDivider(width: 1, color: Fx.cyan.withValues(alpha: .2)),
            Expanded(child: chat == null ? _empty() : _room(chat)),
          ],
        ),
      );
    },
  );

  Widget _empty() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Fx.electric.withValues(alpha: .3),
                Fx.cyan.withValues(alpha: .1),
              ],
            ),
            border: Border.all(color: Fx.cyan.withValues(alpha: .4)),
            boxShadow: [
              BoxShadow(color: Fx.cyan.withValues(alpha: .25), blurRadius: 24),
            ],
          ),
          child: const Icon(Icons.forum_rounded, color: Fx.cyan, size: 42),
        ),
        const SizedBox(height: 16),
        const Text(
          'Чатро интихоб кунед',
          style: TextStyle(
            color: Fx.crystal,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text('ё бо МТИТР AI ва мушовир гап занед', style: chatMuted),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          children: [
            FilledButton.icon(
              style: fxPrimary(),
              onPressed: () => open(store.aiChat),
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('МТИТР AI'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Fx.crystal,
                side: BorderSide(color: Fx.emerald.withValues(alpha: .6)),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
              onPressed: () => open(store.helperChat),
              icon: const Icon(
                Icons.support_agent_rounded,
                size: 18,
                color: Fx.emerald,
              ),
              label: const Text('Мушовир'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Гуфтугӯ дар телефон — саҳифаи алоҳида бо ҳамон заминаи зинда.
class _PhoneRoom extends StatelessWidget {
  const _PhoneRoom({required this.chat, required this.room});
  final Chat chat;
  final ChatRoom Function(Chat chat, {VoidCallback? onBack}) room;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Fx.deepSpace,
    body: FxBackground(
      child: SafeArea(child: room(chat, onBack: () => Navigator.pop(context))),
    ),
  );
}
