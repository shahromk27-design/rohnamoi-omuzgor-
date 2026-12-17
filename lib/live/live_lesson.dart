// lib/live/live_lesson.dart

/// Маълумоти ҷаласаи Zoom, ки аз пайванд ё рақам гирифта мешавад.
class ZoomInfo {
  const ZoomInfo({required this.id, required this.pwd, required this.url});
  final String id;
  final String pwd;
  final String url;

  String get prettyId {
    final d = id;
    if (d.length == 11) return '${d.substring(0, 3)} ${d.substring(3, 7)} ${d.substring(7)}';
    if (d.length == 10) return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
    if (d.length == 9) return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
    return d;
  }
}

/// Пайванди Zoom ё рақами ҷаласаро мехонад. Агар нодуруст бошад — null.
/// Намунаҳо: https://us05web.zoom.us/j/81234567890?pwd=abc, 812 3456 7890
ZoomInfo? parseZoom(String input, {String passcode = ''}) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme && uri.host.toLowerCase().contains('zoom.')) {
    final segments = uri.pathSegments;
    String? id;
    for (var i = 0; i < segments.length - 1; i++) {
      if (segments[i] == 'j' || segments[i] == 'w' || segments[i] == 's') {
        id = segments[i + 1];
        break;
      }
    }
    id ??= RegExp(r'(\d{9,11})').firstMatch(uri.path)?.group(1);
    if (id == null || !RegExp(r'^\d{9,11}$').hasMatch(id)) return null;
    final pwd = uri.queryParameters['pwd'] ?? passcode.trim();
    if (uri.scheme != 'https') return null;
    return ZoomInfo(id: id, pwd: pwd, url: text);
  }
  final digits = text.replaceAll(RegExp(r'[\s\-]'), '');
  if (!RegExp(r'^\d{9,11}$').hasMatch(digits)) return null;
  final pwd = passcode.trim();
  final url = pwd.isEmpty
      ? 'https://zoom.us/j/$digits'
      : 'https://zoom.us/j/$digits?pwd=${Uri.encodeQueryComponent(pwd)}';
  return ZoomInfo(id: digits, pwd: pwd, url: url);
}

enum LiveStatus { upcoming, soon, live, ended }

/// Дарси зинда (вохӯрии Zoom), ки admin ё директор эҷод мекунад.
class LiveLesson {
  const LiveLesson({
    required this.id,
    required this.title,
    required this.description,
    required this.zoomLink,
    required this.passcode,
    required this.startsAt,
    required this.minutes,
    required this.audience,
    required this.host,
    this.createdBy = '',
    this.zoomMeetingId = '',
    this.startedAt,
    this.settings = const {},
  });

  final String id;
  final String title;
  final String description;
  final String zoomLink;
  final String passcode;
  final DateTime startsAt;
  final int minutes;
  final String audience;
  final String host;
  final String createdBy;
  final String zoomMeetingId;
  final DateTime? startedAt;
  final Map<String, dynamic> settings;

  /// Вохӯрӣ дар Zoom аз дохили барнома худкор сохта шудааст.
  bool get isAuto => zoomMeetingId.isNotEmpty;

  DateTime get endsAt {
    final planned = startsAt.add(Duration(minutes: minutes));
    final s = startedAt;
    if (s == null) return planned;
    final real = s.add(Duration(minutes: minutes));
    return real.isAfter(planned) ? real : planned;
  }
  ZoomInfo? get zoom => parseZoom(zoomLink, passcode: passcode);

  LiveStatus statusAt(DateTime now) {
    if (now.isAfter(endsAt)) return LiveStatus.ended;
    final s = startedAt;
    if (s != null && !now.isBefore(s)) return LiveStatus.live;
    if (!now.isBefore(startsAt)) return LiveStatus.live;
    if (startsAt.difference(now).inMinutes <= 30) return LiveStatus.soon;
    return LiveStatus.upcoming;
  }

  LiveLesson copyWith({
    String? title,
    String? description,
    String? zoomLink,
    String? passcode,
    DateTime? startsAt,
    int? minutes,
    String? audience,
    String? host,
  }) => LiveLesson(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    zoomLink: zoomLink ?? this.zoomLink,
    passcode: passcode ?? this.passcode,
    startsAt: startsAt ?? this.startsAt,
    minutes: minutes ?? this.minutes,
    audience: audience ?? this.audience,
    host: host ?? this.host,
    createdBy: createdBy,
    zoomMeetingId: zoomMeetingId,
    startedAt: startedAt,
    settings: settings,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'zoom_link': zoomLink,
    'passcode': passcode,
    'starts_at': startsAt.toUtc().toIso8601String(),
    'minutes': minutes,
    'audience': audience,
    'host': host,
    'settings': settings,
  };

  factory LiveLesson.fromJson(Map<String, dynamic> json) => LiveLesson(
    id: '${json['id']}',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    zoomLink: json['zoom_link'] as String? ?? '',
    passcode: json['passcode'] as String? ?? '',
    startsAt:
        DateTime.tryParse(json['starts_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    minutes: (json['minutes'] as num?)?.toInt() ?? 40,
    audience: json['audience'] as String? ?? 'Ҳама',
    host: json['host'] as String? ?? '',
    createdBy: json['created_by'] as String? ?? '',
    zoomMeetingId: '${json['zoom_meeting_id'] ?? ''}',
    startedAt: DateTime.tryParse(json['started_at'] as String? ?? '')?.toLocal(),
    settings: json['settings'] is Map
        ? Map<String, dynamic>.from(json['settings'] as Map)
        : const {},
  );

  /// Матни даъват барои WhatsApp ё нусха.
  String inviteText(String Function(DateTime) formatDate) {
    final z = zoom;
    return [
      '📹 Дарси зинда: $title',
      '🗓 ${formatDate(startsAt)}, $minutes дақиқа',
      if (host.isNotEmpty) '👤 Баранда: $host',
      if (description.isNotEmpty) description,
      if (z != null) '🔗 ${z.url}',
      if (z != null) 'ID: ${z.prettyId}${passcode.isNotEmpty ? '   Рамз: $passcode' : ''}',
    ].join('\n');
  }
}
