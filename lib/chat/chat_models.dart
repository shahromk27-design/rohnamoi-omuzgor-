// lib/chat/chat_models.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Намуди чат.
/// ai — МТИТР AI, helper — мушовири барнома, announce — эълонҳои мактаб,
/// group — гурӯҳ, direct — чати шахсӣ бо ҳамкор.
enum ChatKind { ai, helper, announce, group, direct }

/// Файли замимашуда (масалан, ҳуҷҷати Word аз барнома).
class ChatAttachment {
  const ChatAttachment(this.name, this.bytes, {this.remotePath, this.remoteSize = 0});
  final String name;

  /// Файл дар хотира. Барои файли сервер (remotePath) — холӣ, то боргирӣ.
  final Uint8List bytes;

  /// Роҳи файл дар Supabase Storage (chat-files) ё null.
  final String? remotePath;
  final int remoteSize;

  /// Файл дар сервер аст ва ҳанӯз боргирӣ нашудааст.
  bool get isRemote => bytes.isEmpty && remotePath != null;

  int get length => bytes.isEmpty ? remoteSize : bytes.length;

  String get sizeText {
    final kb = length / 1024;
    return kb < 1024
        ? '${kb.ceil()} KB'
        : '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

/// Амали тугма дар ҷавоби мушовир (масалан, «Кушодани Ифтихорнома»).
enum HelperTarget { templates, fill, section, newGroup, aiChat, helperChat }

class HelperAction {
  const HelperAction(this.label, this.target, {this.section, this.fillId});
  final String label;
  final HelperTarget target;
  final int? section;
  final String? fillId;
}

enum MessageStatus { sending, sent, read, failed }

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.author,
    required this.text,
    required this.time,
    required this.mine,
    this.file,
    this.aiDraft = false,
    this.actions = const [],
    this.status = MessageStatus.sent,
    this.system = false,
  });
  final String id;
  final String author;
  final String text;
  final DateTime time;
  final bool mine;
  final ChatAttachment? file;

  /// Ҷавоби зеҳни сунъӣ — бо навиштаҷоти «Пешнависи AI» нишон дода мешавад.
  final bool aiDraft;
  final List<HelperAction> actions;
  MessageStatus status;

  /// Паёми хидматӣ (масалан, «Гурӯҳ сохта шуд»).
  final bool system;
}

class ChatMember {
  const ChatMember(this.id, this.name, this.role, {this.online = false});
  final String id, name, role;
  final bool online;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final first = parts.isNotEmpty && parts[0].isNotEmpty
        ? parts[0].characters.first
        : '';
    final second = parts.length > 1 && parts[1].isNotEmpty
        ? parts[1].characters.first
        : '';
    return (first + second).toUpperCase();
  }
}

class Chat {
  Chat({
    required this.id,
    required this.title,
    required this.kind,
    required this.icon,
    required this.color,
    this.description = '',
    this.members = const [],
    this.owner,
    this.pinned = false,
    this.demo = false,
    List<ChatMessage>? messages,
    this.unread = 0,
  }) : messages = messages ?? [];

  final String id;
  String title;
  String description;
  final ChatKind kind;
  final IconData icon;
  final Color color;
  List<ChatMember> members;

  /// Сохтаи гурӯҳ (роҳбари гурӯҳ). Барои чатҳои дигар — null.
  final String? owner;
  final bool pinned;

  /// Чати намунавӣ (то пайвастшавӣ ба Supabase).
  final bool demo;
  final List<ChatMessage> messages;
  int unread;

  ChatMessage? get last => messages.isEmpty ? null : messages.last;

  /// Оё корбари ҷорӣ дар «Эълонҳо» менависад (admin ё ёрдамчӣ).
  static bool canAnnounce = false;

  /// Дигарон «Эълонҳо»-ро танҳо мехонанд.
  bool get readOnly => kind == ChatKind.announce && !canAnnounce;

  int get onlineCount => members.where((m) => m.online).length;
}
