// lib/ui/chat/chat_list.dart
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_store.dart';
import '../fx/fx_colors.dart';
import 'chat_actions.dart';
import 'chat_style.dart';

/// Рӯйхати чатҳо: сарлавҳа, тугмаи «+», ҷустуҷӯ ва чатҳо (часпонидаҳо дар боло).
class ChatList extends StatefulWidget {
  const ChatList({
    required this.store,
    required this.selectedId,
    required this.onOpen,
    required this.onNewChat,
    required this.onNewGroup,
    super.key,
  });
  final ChatStore store;
  final String? selectedId;
  final void Function(Chat chat) onOpen;
  final VoidCallback onNewChat, onNewGroup;
  @override
  State<ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<ChatList> {
  String query = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final q = query.trim().toLowerCase();
      final chats = [
        for (final c in widget.store.sorted)
          if (q.isEmpty ||
              c.title.toLowerCase().contains(q) ||
              c.messages.any((m) => m.text.toLowerCase().contains(q)))
            c,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Чатҳо',
                    style: TextStyle(
                      color: Fx.crystal,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Чат ё гурӯҳи нав',
                  color: const Color(0xff0A1D38),
                  onSelected: (v) =>
                      v == 'group' ? widget.onNewGroup() : widget.onNewChat(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'chat',
                      child: ListTile(
                        leading: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: Fx.cyan,
                        ),
                        title: Text(
                          'Чати нав',
                          style: TextStyle(color: Fx.crystal),
                        ),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'group',
                      child: ListTile(
                        leading: Icon(Icons.group_add_outlined, color: Fx.cyan),
                        title: Text(
                          'Гурӯҳи нав',
                          style: TextStyle(color: Fx.crystal),
                        ),
                      ),
                    ),
                  ],
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [Fx.electric, Fx.cyan],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Fx.cyan.withValues(alpha: .4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: TextField(
              style: const TextStyle(color: Fx.crystal),
              cursorColor: Fx.cyan,
              onChanged: (v) => setState(() => query = v),
              decoration: fxInput(
                hint: 'Ҷустуҷӯ дар чатҳо',
                icon: Icons.search_rounded,
              ),
            ),
          ),
          Expanded(
            child: chats.isEmpty
                ? const Center(child: Text('Чат ёфт нашуд', style: chatMuted))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                    itemCount: chats.length,
                    itemBuilder: (context, i) => _tile(chats[i]),
                  ),
          ),
        ],
      );
    },
  );

  Future<void> _menu(Chat c, Offset position) async {
    final items = chatMenuItems(widget.store, c);
    if (items.isEmpty) return;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final action = await showMenu<String>(
      context: context,
      color: const Color(0xff0A1D38),
      position: RelativeRect.fromRect(
        position & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: items,
    );
    if (action != null && mounted) {
      await runChatAction(context, widget.store, c, action);
    }
  }

  String _preview(Chat c) {
    final m = c.last;
    if (m == null) return c.description;
    final text = m.file != null
        ? '📎 ${m.file!.name}${m.text.isEmpty ? '' : ' · ${m.text}'}'
        : m.text;
    if (m.system) return text;
    if (m.mine) return 'Шумо: $text';
    if (c.kind == ChatKind.group) return '${m.author.split(' ').first}: $text';
    return text;
  }

  Widget _tile(Chat c) {
    final selected = c.id == widget.selectedId;
    final special =
        c.kind == ChatKind.ai ||
        c.kind == ChatKind.helper ||
        c.kind == ChatKind.announce;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Builder(
        builder: (tileContext) => Material(
          color: selected
              ? Fx.electric.withValues(alpha: .18)
              : special
              ? c.color.withValues(alpha: .06)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected
                  ? Fx.cyan.withValues(alpha: .55)
                  : (special
                        ? c.color.withValues(alpha: .25)
                        : Colors.transparent),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => widget.onOpen(c),
            // Тугмаи рости муш (компютер) ё дароз пахш кардан (телефон) — менюи амалҳо.
            onSecondaryTapDown: (d) => _menu(c, d.globalPosition),
            onLongPress: () {
              final box = tileContext.findRenderObject() as RenderBox?;
              final center = box == null
                  ? Offset.zero
                  : box.localToGlobal(box.size.center(Offset.zero));
              _menu(c, center);
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ChatAvatar(c),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: chatTitle,
                              ),
                            ),
                            if (c.pinned) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 13,
                                color: c.color,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _preview(c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: chatMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        c.last == null ? '' : shortTime(c.last!.time),
                        style: chatMuted.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      if (c.unread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: c.kind == ChatKind.announce
                                ? Fx.gold
                                : Fx.electric,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${c.unread}',
                            style: TextStyle(
                              color: c.kind == ChatKind.announce
                                  ? const Color(0xff412402)
                                  : Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 16),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
