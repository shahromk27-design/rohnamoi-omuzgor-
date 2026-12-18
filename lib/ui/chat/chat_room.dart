// lib/ui/chat/chat_room.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../chat/chat_models.dart';
import '../../chat/chat_files.dart';
import '../../chat/chat_store.dart';
import '../../chat/helper_bot.dart';
import '../../chat/mtitr_ai.dart';
import '../../data.dart';
import '../../open_in_office.dart';
import '../common.dart';
import '../dialogs.dart' show ask;
import '../fx/fx_colors.dart';
import 'attach_sheet.dart';
import 'chat_bubble.dart';
import 'chat_style.dart';
import 'chat_actions.dart';

/// Гуфтугӯ: сарлавҳа, паёмҳо (бо ҷудокунандаи рӯзҳо) ва майдони навиштан.
/// Барои МТИТР AI ба сервер савол мефиристад; барои мушовир тугмаҳои зуд дорад.
class ChatRoom extends StatefulWidget {
  const ChatRoom({
    required this.store,
    required this.chat,
    required this.workspace,
    required this.sections,
    required this.onAction,
    this.onBack,
    super.key,
  });
  final ChatStore store;
  final Chat chat;
  final Workspace workspace;
  final List<Section> sections;
  final void Function(HelperAction action) onAction;

  /// Дар телефон — тугмаи «бозгашт».
  final VoidCallback? onBack;

  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

class _ChatRoomState extends State<ChatRoom> {
  final input = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  bool aiBusy = false;

  Chat get chat => widget.chat;
  ChatStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    store.markRead(chat);
    input.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(covariant ChatRoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat.id != chat.id) {
      input.clear();
      aiBusy = false;
      store.markRead(chat);
    }
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void toBottom() {
    if (scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  // ---------- Фиристодан ----------

  Future<void> sendText([String? preset]) async {
    final text = (preset ?? input.text).trim();
    if (text.isEmpty || aiBusy) return;
    if (preset == null) input.clear();
    store.send(chat, text: text);
    toBottom();
    if (chat.kind == ChatKind.ai) await askAi();
  }

  Future<void> askAi() async {
    if (!MtitrAi.configured(widget.workspace)) {
      store.reply(
        chat,
        ChatMessage(
          id: store.nextId(),
          author: 'МТИТР AI',
          text:
              'МТИТР AI ҳоло пайваст нест. Ба ҳисоби худ ворид шавед (интернет лозим аст).\n'
              'То он вақт дар бораи барнома аз мушовир пурсед.',
          time: DateTime.now(),
          mine: false,
          actions: const [
            HelperAction('Пурсидан аз мушовир', HelperTarget.helperChat),
          ],
        ),
      );
      return;
    }
    // Рамзи сервер танҳо барои сервери кӯҳна лозим аст (на барои Supabase).
    if (MtitrAi.needsToken(widget.workspace)) {
      var token = MtitrAi.sessionToken;
      if (token == null || token.isEmpty) {
        token = await ask(context, 'МТИТР AI', 'Рамзи сервер', secret: true);
        if (token == null || token.trim().isEmpty || !mounted) return;
        MtitrAi.sessionToken = token.trim();
      }
    }
    setState(() => aiBusy = true);
    try {
      final answer = await MtitrAi.ask(
        widget.workspace,
        MtitrAi.sessionToken,
        chat.messages,
      );
      store.reply(
        chat,
        ChatMessage(
          id: store.nextId(),
          author: 'МТИТР AI',
          text: answer,
          time: DateTime.now(),
          mine: false,
          aiDraft: true,
        ),
      );
    } on FormatException catch (e) {
      // Рамзи нодуруст — дафъаи оянда аз нав пурсида мешавад.
      if (e.message.contains('Рамз')) MtitrAi.sessionToken = null;
      store.reply(chat, _aiError(e.message));
    } catch (_) {
      store.reply(
        chat,
        _aiError(
          'Пайваст ба МТИТР AI нашуд. Интернетро санҷед.',
        ),
      );
    } finally {
      if (mounted) setState(() => aiBusy = false);
      toBottom();
    }
  }

  ChatMessage _aiError(String text) => ChatMessage(
    id: store.nextId(),
    author: 'МТИТР AI',
    text: '⚠️ $text',
    time: DateTime.now(),
    mine: false,
  );

  Future<void> attach() async {
    final file = await showAttachSheet(context, widget.sections);
    if (file == null || !mounted) return;
    store.send(chat, file: file, text: input.text);
    input.clear();
    toBottom();
  }

  Future<void> openFile(ChatAttachment file) => runAction(context, () async {
    final bytes = await ChatFiles.bytesOf(file);
    final opened = await openInOffice(file.name, bytes);
    if (mounted && !opened) message(context, 'Файл боргирӣ шуд.');
  });

  // ---------- Меню ----------

  Future<void> menu(String value) async {
    await runChatAction(context, store, chat, value, onRemoved: widget.onBack);
    if (mounted) setState(() {});
  }

  // ---------- Намоиш ----------

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      if (!store.chats.contains(chat)) {
        return const Center(
          child: Text('Ин чат дигар дастрас нест', style: chatMuted),
        );
      }
      return Column(
        children: [
          _header(),
          Divider(height: 1, color: Fx.cyan.withValues(alpha: .2)),
          Expanded(child: _messages()),
          if (aiBusy) _typing(),
          if (chat.kind == ChatKind.helper && !store.supportLive) _quick(),
          _composer(),
        ],
      );
    },
  );

  Widget _header() {
    final subtitle = switch (chat.kind) {
      ChatKind.ai =>
        MtitrAi.configured(widget.workspace)
            ? 'Ёвари зеҳни сунъӣ · пайваст'
            : 'Ёвари зеҳни сунъӣ · сервер пайваст нест',
      ChatKind.helper =>
        store.supportLive
            ? 'Маъмурияти барнома · ҷавоб дар ҳамин ҷо'
            : 'Ҳамеша онлайн · бе интернет ҳам кор мекунад',
      ChatKind.announce =>
        chat.readOnly
            ? 'Танҳо маъмурият менависад'
            : 'Шумо маъмурият ҳастед · эълон ба ҳама меравад',
      ChatKind.group =>
        '${chat.members.length + 1} аъзо · ${chat.onlineCount} онлайн',
      ChatKind.direct =>
        chat.members.isNotEmpty && chat.members.first.online
            ? 'онлайн'
            : chat.description,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      child: Row(
        children: [
          if (widget.onBack != null)
            IconButton(
              tooltip: 'Бозгашт',
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded, color: Fx.crystal),
            )
          else
            const SizedBox(width: 8),
          ChatAvatar(chat, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        chat.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: chatTitle,
                      ),
                    ),
                    if (chat.demo) ...[
                      const SizedBox(width: 8),
                      const DemoBadge(),
                    ],
                  ],
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: chatMuted.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Амалҳо',
            color: const Color(0xff0A1D38),
            icon: const Icon(Icons.more_vert_rounded, color: Fx.titanium),
            onSelected: menu,
            itemBuilder: (context) => chatMenuItems(store, chat),
          ),
        ],
      ),
    );
  }

  Widget _messages() {
    final items = chat.messages;
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(chat.icon, size: 46, color: chat.color.withValues(alpha: .7)),
            const SizedBox(height: 10),
            const Text('Ҳоло паём нест', style: chatTitle),
            const SizedBox(height: 4),
            const Text('Аввалин паёмро нависед', style: chatMuted),
          ],
        ),
      );
    }
    // Рӯйхат аз поён ба боло (паёми нав ҳамеша дар поён).
    return ListView.builder(
      controller: scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final i = items.length - 1 - index;
        final m = items[i];
        final prev = i > 0 ? items[i - 1] : null;
        final newDay =
            prev == null ||
            prev.time.year != m.time.year ||
            prev.time.month != m.time.month ||
            prev.time.day != m.time.day;
        final showAuthor =
            (chat.kind == ChatKind.group || chat.kind == ChatKind.announce) &&
            (prev == null || prev.author != m.author || newDay);
        return Column(
          children: [
            if (newDay) _dayChip(m.time),
            ChatBubble(
              message: m,
              showAuthor: showAuthor,
              onOpenFile: openFile,
              onAction: widget.onAction,
              onDelete: m.mine ? () => store.deleteMessage(chat, m) : null,
            ),
          ],
        );
      },
    );
  }

  Widget _dayChip(DateTime t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withValues(alpha: .07),
        ),
        child: Text(dayLabel(t), style: chatMuted.copyWith(fontSize: 11.5)),
      ),
    ),
  );

  Widget _typing() => const Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
    child: Row(
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: Fx.cyan),
        ),
        SizedBox(width: 10),
        Text(
          'МТИТР AI менависад…',
          style: TextStyle(color: Fx.cyan, fontSize: 12.5),
        ),
      ],
    ),
  );

  Widget _quick() => SizedBox(
    height: 46,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      children: [
        for (final q in HelperBot.quickQuestions)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FxPill(
              label: q,
              accent: Fx.emerald,
              onTap: () => sendText(q),
            ),
          ),
      ],
    ),
  );

  Widget _composer() {
    if (chat.readOnly) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Fx.gold.withValues(alpha: .08),
          border: Border.all(color: Fx.gold.withValues(alpha: .35)),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline_rounded, color: Fx.gold, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Дар ин канал танҳо маъмурияти мактаб менависад.',
                style: TextStyle(color: Fx.gold),
              ),
            ),
          ],
        ),
      );
    }
    // Файл аз компютер (Word, Excel, PDF, расм): гурӯҳ, шахсӣ,
    // «Мушовир» (ба маъмурият) ва «Эълонҳо» (танҳо маъмурият).
    final canAttach =
        chat.kind == ChatKind.group ||
        chat.kind == ChatKind.direct ||
        (chat.kind == ChatKind.helper && store.supportLive) ||
        (chat.kind == ChatKind.announce && !chat.readOnly);
    final hasText = input.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (canAttach) ...[
            _roundButton(
              icon: Icons.attach_file_rounded,
              tooltip: 'Замима',
              onTap: attach,
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: CallbackShortcuts(
              bindings: {
                // Enter — фиристодан, Shift+Enter — сатри нав.
                const SingleActivator(LogicalKeyboardKey.enter): sendText,
                const SingleActivator(LogicalKeyboardKey.numpadEnter): sendText,
              },
              child: TextField(
                controller: input,
                focusNode: focus,
                minLines: 1,
                maxLines: 5,
                enabled: !aiBusy,
                style: const TextStyle(color: Fx.crystal),
                cursorColor: Fx.cyan,
                textInputAction: TextInputAction.newline,
                decoration: fxInput(
                  hint: switch (chat.kind) {
                    ChatKind.ai => 'Аз МТИТР AI пурсед…',
                    ChatKind.announce => 'Эълон нависед — ба ҳамаи омӯзгорон меравад…',
                    ChatKind.helper =>
                      store.supportLive
                          ? 'Саволи худро ба маъмурият нависед…'
                          : 'Дар бораи барнома пурсед…',
                    _ => 'Паём нависед…',
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedScale(
            scale: hasText ? 1 : .9,
            duration: const Duration(milliseconds: 150),
            child: _roundButton(
              icon: Icons.send_rounded,
              tooltip: 'Фиристодан',
              filled: true,
              onTap: hasText && !aiBusy ? sendText : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required String tooltip,
    VoidCallback? onTap,
    bool filled = false,
  }) => Tooltip(
    message: tooltip,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: filled && onTap != null
              ? const LinearGradient(colors: [Fx.electric, Fx.cyan])
              : null,
          color: filled && onTap != null
              ? null
              : Colors.white.withValues(alpha: .05),
          border: Border.all(color: Fx.cyan.withValues(alpha: .35)),
          boxShadow: filled && onTap != null
              ? [
                  BoxShadow(
                    color: Fx.cyan.withValues(alpha: .45),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          color: filled && onTap != null ? Colors.white : Fx.cyan,
          size: 21,
        ),
      ),
    ),
  );
}
