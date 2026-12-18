// lib/chat/chat_store.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'chat_models.dart';
import 'helper_bot.dart';
import '../office_tpl/roles.dart';
import 'announce_service.dart';
import 'support_service.dart';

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
    _support?.cancel();
    _announce?.cancel();
    super.dispose();
  }

  // ---------- Мушовир ва Эълонҳо (Supabase) ----------

  StreamSubscription<List<SupportMessage>>? _support;
  StreamSubscription<List<Announcement>>? _announce;

  /// true — «Мушовир» ба маъмурият пайваст аст (на ҷавобҳои худкор).
  bool supportLive = false;

  /// true — «Эълонҳои мактаб» аз сервер меояд.
  bool announceLive = false;

  /// Паёмҳое, ки ҳоло фиристода мешаванд (то аз сервер баргарданд).
  final _pending = <ChatMessage>[];
  final _pendingAnnounce = <ChatMessage>[];
  DateTime _announceSeen = DateTime.fromMillisecondsSinceEpoch(0);

  void _connectCloud() {
    if (!SupportService.available) return;
    supportLive = true;
    announceLive = true;
    _support = SupportService.watchMine().listen(
      _applySupport,
      onError: (Object _) {},
    );
    _applySupport(const []);
    final chat = announceChat;
    chat.messages.clear();
    chat.unread = 0;
    AnnounceService.lastSeen().then((t) => _announceSeen = t);
    _announce = AnnounceService.watch().listen(
      _applyAnnounce,
      onError: (Object _) {},
    );
    Roles.load().then((_) {
      Chat.canAnnounce = Roles.canManageTemplates;
      notifyListeners();
    });
  }

  /// Паёми муваққатӣ ба паёми сервер расид?
  static bool _same(ChatMessage p, String body, ChatAttachment? file) =>
      p.text == body && (p.file?.name ?? '') == (file?.name ?? '');

  void _applySupport(List<SupportMessage> remote) {
    final chat = helperChat;
    final mapped = [
      for (final m in remote)
        ChatMessage(
          id: 'sup_${m.id}',
          author: m.fromAdmin ? m.senderName : me,
          text: m.body,
          time: m.time,
          mine: !m.fromAdmin,
          file: m.file,
          status: m.fromAdmin
              ? MessageStatus.sent
              : m.readByAdmin
              ? MessageStatus.read
              : MessageStatus.sent,
        ),
    ];
    _pending.removeWhere(
      (p) =>
          p.status != MessageStatus.failed &&
          remote.any((m) => !m.fromAdmin && _same(p, m.body, m.file)),
    );
    chat.messages
      ..clear()
      ..add(HelperBot.adminWelcome('sup_welcome'))
      ..addAll(mapped)
      ..addAll(_pending);
    chat.unread = remote.where((m) => m.fromAdmin && !m.readByTeacher).length;
    notifyListeners();
  }

  void _applyAnnounce(List<Announcement> remote) {
    final chat = announceChat;
    _pendingAnnounce.removeWhere(
      (p) =>
          p.status != MessageStatus.failed &&
          remote.any((a) => _same(p, a.body, a.file)),
    );
    chat.messages
      ..clear()
      ..addAll([
        for (final a in remote)
          ChatMessage(
            id: 'ann_${a.id}',
            author: a.authorName,
            text: a.body,
            time: a.time,
            mine: AnnounceService.isMine(a),
            file: a.file,
          ),
      ])
      ..addAll(_pendingAnnounce);
    chat.unread = remote
        .where((a) => !AnnounceService.isMine(a) && a.time.isAfter(_announceSeen))
        .length;
    notifyListeners();
  }

  /// Паём ба «Мушовир» ё «Эълонҳо» (матн ва/ё файл) — ба сервер.
  ChatMessage _sendCloud(Chat chat, String text, ChatAttachment? file) {
    final message = ChatMessage(
      id: nextId(),
      author: me,
      text: text.trim(),
      time: DateTime.now(),
      mine: true,
      file: file,
      status: MessageStatus.sending,
    );
    if (message.text.isEmpty && file == null) return message;
    final announce = chat.kind == ChatKind.announce;
    (announce ? _pendingAnnounce : _pending).add(message);
    chat.messages.add(message);
    notifyListeners();
    final future = announce
        ? AnnounceService.post(message.text, file: file)
        : SupportService.send(message.text, file: file);
    future.catchError((Object _) {
      message.status = MessageStatus.failed;
      notifyListeners();
    });
    return message;
  }

  Chat get aiChat => chats.firstWhere((c) => c.kind == ChatKind.ai);
  Chat get helperChat => chats.firstWhere((c) => c.kind == ChatKind.helper);
  Chat get announceChat =>
      chats.firstWhere((c) => c.kind == ChatKind.announce);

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
    if (chat.kind == ChatKind.helper && supportLive) {
      SupportService.markReadByTeacher().catchError((Object _) {});
    }
    if (chat.kind == ChatKind.announce && announceLive) {
      _announceSeen = DateTime.now();
      AnnounceService.markSeen();
    }
    chat.unread = 0;
    notifyListeners();
  }

  /// Фиристодани паём (матн ва/ё файл).
  ChatMessage send(Chat chat, {String text = '', ChatAttachment? file}) {
    if ((chat.kind == ChatKind.helper && supportLive) ||
        (chat.kind == ChatKind.announce && announceLive)) {
      return _sendCloud(chat, text, file);
    }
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
    final id = message.id.startsWith('ann_')
        ? int.tryParse(message.id.substring(4))
        : null;
    if (id != null) {
      // Эълони сервер — барои ҳама нест мешавад (Realtime рӯйхатро нав мекунад).
      AnnounceService.delete(id).catchError((Object _) {});
      return;
    }
    if (message.id.startsWith('sup_')) return;
    chat.messages.remove(message);
    notifyListeners();
  }

  void clear(Chat chat) {
    // Гуфтугӯ бо маъмурият дар сервер аст — тоза намешавад.
    if (chat.kind == ChatKind.helper && supportLive) return;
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
        description: 'Маъмурияти барнома',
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
        demo: !SupportService.available,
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
    return ChatStore._(chats, colleagues).._connectCloud();
  }
}
