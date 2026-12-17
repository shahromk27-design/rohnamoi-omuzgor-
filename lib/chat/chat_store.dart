// lib/chat/chat_store.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'chat_models.dart';
import 'helper_bot.dart';

/// Анбори чатҳо. Ҳоло дар хотираи барнома (паёмҳои намунавӣ бо нишонаи «Намуна»);
/// дар қадами Supabase ҳамин класс ба ҷадвалҳои chats / messages пайваст мешавад.
class ChatStore extends ChangeNotifier {
  ChatStore._(this.chats, this.colleagues);

  static const me = 'me';
  final List<Chat> chats;
  final List<ChatMember> colleagues;
  int _seq = 0;

  bool _disposed = false;

  String nextId() => '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Chat get aiChat => chats.firstWhere((c) => c.kind == ChatKind.ai);
  Chat get helperChat => chats.firstWhere((c) => c.kind == ChatKind.helper);

  /// Тартиб: AI, мушовир, эълонҳо (часпонида), баъд аз рӯи паёми охирин.
  List<Chat> get sorted {
    int rank(Chat c) => switch (c.kind) {
      ChatKind.ai => 0,
      ChatKind.helper => 1,
      ChatKind.announce => 2,
      _ => 3,
    };
    final list = [...chats];
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final at = a.last?.time ?? DateTime(2000);
      final bt = b.last?.time ?? DateTime(2000);
      return bt.compareTo(at);
    });
    return list;
  }

  int get totalUnread => chats.fold(0, (sum, c) => sum + c.unread);

  void markRead(Chat chat) {
    if (chat.unread == 0) return;
    chat.unread = 0;
    notifyListeners();
  }

  /// Фиристодани паём (матн ва/ё файл).
  ChatMessage send(Chat chat, {String text = '', ChatAttachment? file}) {
    final message = ChatMessage(
      id: nextId(),
      author: me,
      text: text.trim(),
      time: DateTime.now(),
      mine: true,
      file: file,
      status: MessageStatus.sending,
    );
    chat.messages.add(message);
    notifyListeners();

    Timer(const Duration(milliseconds: 500), () {
      message.status = MessageStatus.sent;
      notifyListeners();
    });
    if (chat.kind == ChatKind.group || chat.kind == ChatKind.direct) {
      // Намуна: «хонда шуд» пас аз чанд сония.
      Timer(const Duration(milliseconds: 1800), () {
        message.status = MessageStatus.read;
        notifyListeners();
      });
    }
    if (chat.kind == ChatKind.helper && message.text.isNotEmpty) {
      Timer(const Duration(milliseconds: 450), () {
        message.status = MessageStatus.read;
        reply(chat, HelperBot.answer(message.text));
      });
    }
    return message;
  }

  /// Паёми дигарон (ё ҷавоби мушовир / AI).
  void reply(Chat chat, ChatMessage message) {
    chat.messages.add(message);
    notifyListeners();
  }

  void deleteMessage(Chat chat, ChatMessage message) {
    if (!message.mine) return;
    chat.messages.remove(message);
    notifyListeners();
  }

  void clear(Chat chat) {
    chat.messages.clear();
    if (chat.kind == ChatKind.helper) {
      chat.messages.add(HelperBot.welcome(nextId()));
    }
    notifyListeners();
  }

  // ---------- Гурӯҳҳо ----------

  Chat createGroup({
    required String name,
    required String description,
    required IconData icon,
    required Color color,
    required List<ChatMember> members,
  }) {
    final chat = Chat(
      id: nextId(),
      title: name.trim(),
      description: description.trim(),
      kind: ChatKind.group,
      icon: icon,
      color: color,
      members: members,
      owner: me,
      messages: [
        ChatMessage(
          id: nextId(),
          author: me,
          text: 'Гурӯҳ сохта шуд · ${members.length + 1} аъзо',
          time: DateTime.now(),
          mine: false,
          system: true,
        ),
      ],
    );
    chats.add(chat);
    notifyListeners();
    return chat;
  }

  void updateGroup(
    Chat chat, {
    String? name,
    String? description,
    List<ChatMember>? members,
  }) {
    if (chat.owner != me) return;
    if (name != null && name.trim().isNotEmpty) chat.title = name.trim();
    if (description != null) chat.description = description.trim();
    if (members != null) chat.members = members;
    chat.messages.add(
      ChatMessage(
        id: nextId(),
        author: me,
        text: 'Маълумоти гурӯҳ нав карда шуд',
        time: DateTime.now(),
        mine: false,
        system: true,
      ),
    );
    notifyListeners();
  }

  // ---------- Нест кардан ва баромадан ----------

  /// Чатҳои махсус (МТИТР AI, мушовир, эълонҳо) нест намешаванд.
  bool isSpecial(Chat chat) =>
      chat.kind == ChatKind.ai ||
      chat.kind == ChatKind.helper ||
      chat.kind == ChatKind.announce;

  /// Чати шахсиро нест кардан мумкин аст; гурӯҳро — танҳо сохтаи он.
  bool canDelete(Chat chat) =>
      chat.kind == ChatKind.direct ||
      (chat.kind == ChatKind.group && chat.owner == me);

  /// Аз гурӯҳ ҳар аъзо баромада метавонад.
  bool canLeave(Chat chat) => chat.kind == ChatKind.group;

  /// Чатро аз рӯйхат мегирад ва ҷояшро бармегардонад (барои «Бекор кардан»).
  int removeChat(Chat chat) {
    final index = chats.indexOf(chat);
    if (index < 0 || isSpecial(chat)) return -1;
    chats.removeAt(index);
    notifyListeners();
    return index;
  }

  /// «Бекор кардан»: чатро ба ҷои пешинааш бармегардонад.
  void restoreChat(Chat chat, int index) {
    if (chats.contains(chat)) return;
    chats.insert(index.clamp(0, chats.length), chat);
    notifyListeners();
  }

  void leaveGroup(Chat chat) {
    if (canLeave(chat)) removeChat(chat);
  }

  /// Чати шахсӣ бо ҳамкор (агар бошад — ҳамонро бармегардонад).
  Chat directWith(ChatMember member) {
    for (final c in chats) {
      if (c.kind == ChatKind.direct &&
          c.members.length == 1 &&
          c.members.first.id == member.id) {
        return c;
      }
    }
    final chat = Chat(
      id: nextId(),
      title: member.name,
      kind: ChatKind.direct,
      icon: Icons.person_rounded,
      color: const Color(0xff4DA3FF),
      description: member.role,
      members: [member],
      demo: true,
    );
    chats.add(chat);
    notifyListeners();
    return chat;
  }

  // ---------- Маълумоти намунавӣ ----------

  factory ChatStore.demo() {
    final now = DateTime.now();
    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
    const colleagues = [
      ChatMember('u1', 'Ҷамшед Каримов', 'Омӯзгори информатика', online: true),
      ChatMember('u2', 'Мадина Раҳимова', 'Муовини директор', online: true),
      ChatMember('u3', 'Фарида Назарова', 'Омӯзгори забони тоҷикӣ'),
      ChatMember('u4', 'Сӯҳроб Алиев', 'Омӯзгори математика', online: true),
      ChatMember('u5', 'Нилуфар Саидова', 'Омӯзгори синфҳои ибтидоӣ'),
      ChatMember('u6', 'Директори мактаб', 'Маъмурият'),
    ];
    var n = 0;
    String id() => 'demo_${n++}';

    final chats = <Chat>[
      Chat(
        id: 'ai',
        title: 'МТИТР AI',
        description: 'Ёвари зеҳни сунъӣ',
        kind: ChatKind.ai,
        icon: Icons.auto_awesome,
        color: const Color(0xff00E5FF),
        pinned: true,
        messages: [
          ChatMessage(
            id: id(),
            author: 'МТИТР AI',
            text:
                'Салом! Ман МТИТР AI ҳастам. Метавонам конспект, тест, мактуб ё ҳисобот нависам, матнро ислоҳ ё тарҷума кунам. Чӣ кӯмак лозим аст?',
            time: now,
            mine: false,
          ),
        ],
      ),
      Chat(
        id: 'helper',
        title: 'Мушовири Роҳнамои омӯзгор',
        description: 'Кӯмак дар бораи барнома',
        kind: ChatKind.helper,
        icon: Icons.support_agent_rounded,
        color: const Color(0xff00E6A8),
        pinned: true,
        messages: [HelperBot.welcome(id())],
      ),
      Chat(
        id: 'announce',
        title: 'Эълонҳои мактаб',
        description: 'Танҳо маъмурият менависад',
        kind: ChatKind.announce,
        icon: Icons.campaign_rounded,
        color: const Color(0xffFFD166),
        pinned: true,
        demo: true,
        members: colleagues,
        unread: 1,
        messages: [
          ChatMessage(
            id: id(),
            author: 'Директори мактаб',
            text:
                'Ҳамкорони азиз! Маълумотномаҳои семоҳаро то 25 декабр супоред.',
            time: ago(60 * 26),
            mine: false,
          ),
          ChatMessage(
            id: id(),
            author: 'Директори мактаб',
            text:
                'Пагоҳ соати 14:00 ҷаласаи шӯрои омӯзгорон дар толори мактаб.',
            time: ago(35),
            mine: false,
          ),
        ],
      ),
      Chat(
        id: 'g1',
        title: 'Шӯрои методӣ',
        description: 'Нақшаҳо ва семинарҳо',
        kind: ChatKind.group,
        icon: Icons.groups_rounded,
        color: const Color(0xff925CFF),
        demo: true,
        members: colleagues.take(5).toList(),
        owner: 'u2',
        messages: [
          ChatMessage(
            id: id(),
            author: 'Мадина Раҳимова',
            text: 'Ҳамкорон, нақшаи семинари декабрро омода мекунем.',
            time: ago(80),
            mine: false,
          ),
          ChatMessage(
            id: id(),
            author: me,
            text: 'Ифтихорномаҳоро ман омода мекунам.',
            time: ago(70),
            mine: true,
            status: MessageStatus.read,
          ),
          ChatMessage(
            id: id(),
            author: 'Сӯҳроб Алиев',
            text: 'Ман ҳам ёрӣ медиҳам.',
            time: ago(18),
            mine: false,
          ),
        ],
      ),
      Chat(
        id: 'g2',
        title: 'Омӯзгорони ТИ',
        description: 'Технологияҳои иттилоотӣ',
        kind: ChatKind.group,
        icon: Icons.memory_rounded,
        color: const Color(0xff00E6A8),
        demo: true,
        members: [colleagues[0], colleagues[3]],
        owner: 'u1',
        messages: [
          ChatMessage(
            id: id(),
            author: 'Ҷамшед Каримов',
            text: 'Олимпиадаи ноҳиявӣ дар моҳи январ мегузарад.',
            time: ago(60 * 20),
            mine: false,
          ),
        ],
      ),
      Chat(
        id: 'd1',
        title: 'Ҷамшед Каримов',
        description: 'Омӯзгори информатика',
        kind: ChatKind.direct,
        icon: Icons.person_rounded,
        color: const Color(0xff4DA3FF),
        demo: true,
        members: [colleagues[0]],
        unread: 2,
        messages: [
          ChatMessage(
            id: id(),
            author: 'Ҷамшед Каримов',
            text: 'Салом! Конспекти дарси Python-ро фиристода метавонед?',
            time: ago(12),
            mine: false,
          ),
          ChatMessage(
            id: id(),
            author: 'Ҷамшед Каримов',
            text: 'Пешакӣ ташаккур 🙂',
            time: ago(11),
            mine: false,
          ),
        ],
      ),
    ];
    return ChatStore._(chats, colleagues);
  }
}
