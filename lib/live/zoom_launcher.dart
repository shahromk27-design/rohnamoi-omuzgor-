// lib/live/zoom_launcher.dart
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'live_lesson.dart';
import 'live_ui.dart';

/// Барномаи Zoom-ро мустақим мекушояд. Агар Zoom насб набошад, пайвандро дар браузер мекушояд.
Future<void> openZoom(ZoomInfo zoom) async {
  if (!kIsWeb) {
    final pwd = zoom.pwd.isEmpty ? '' : '&pwd=${Uri.encodeQueryComponent(zoom.pwd)}';
    final scheme = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS =>
        'zoomus://zoom.us/join?confno=${zoom.id}$pwd',
      _ => 'zoommtg://zoom.us/join?action=join&confno=${zoom.id}$pwd',
    };
    try {
      if (await launchUrl(Uri.parse(scheme), mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Zoom насб нест — ба браузер мегузарем.
    }
  }
  final web = Uri.parse(zoom.url);
  if (!await launchUrl(web, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank')) {
    throw const FormatException('Zoom кушода нашуд. Пайвандро санҷед.');
  }
}

/// Вохӯриро ҳамчун баранда оғоз мекунад (start_url аз Zoom API).
/// Аввал барномаи Zoom-ро мустақим мекушояд, агар нашавад — тавассути браузер.
Future<void> openZoomStart(String startUrl) async {
  final uri = Uri.parse(startUrl);
  final zak = uri.queryParameters['zak'];
  final id = RegExp(r'/s/(\d{9,11})').firstMatch(uri.path)?.group(1);
  if (!kIsWeb && zak != null && id != null) {
    final scheme = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS =>
        'zoomus://zoom.us/start?confno=$id&zak=${Uri.encodeQueryComponent(zak)}',
      _ => 'zoommtg://zoom.us/start?action=start&confno=$id&zak=${Uri.encodeQueryComponent(zak)}',
    };
    try {
      if (await launchUrl(Uri.parse(scheme), mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // ба браузер мегузарем
    }
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank')) {
    throw const FormatException('Zoom кушода нашуд.');
  }
}

/// Саҳифаи насби Zoom.
Future<void> openZoomDownload() => liveOpenLink(Uri.parse('https://zoom.us/download'));

/// «Сешанбе, 8 декабр, 14:00»
String formatLiveDate(DateTime d) {
  const days = ['Душанбе', 'Сешанбе', 'Чоршанбе', 'Панҷшанбе', 'Ҷумъа', 'Шанбе', 'Якшанбе'];
  return '${days[d.weekday - 1]}, ${d.day} ${liveMonthNames[d.month - 1].toLowerCase()}, ${formatTime(d)}';
}

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// «баъд аз 2 соат 15 дақиқа», «баъд аз 5 дақиқа», «фардо»
String untilText(DateTime target, DateTime now) {
  final diff = target.difference(now);
  if (diff.isNegative) return 'оғоз шуд';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(target.year, target.month, target.day);
  final days = day.difference(today).inDays;
  if (days == 1) return 'фардо, ${formatTime(target)}';
  if (days > 1) return 'баъд аз $days рӯз';
  if (diff.inMinutes < 1) return 'ҳозир оғоз мешавад';
  if (diff.inMinutes < 60) return 'баъд аз ${diff.inMinutes} дақиқа';
  final m = diff.inMinutes % 60;
  return 'баъд аз ${diff.inHours} соат${m > 0 ? ' $m дақиқа' : ''}';
}

/// «12 дақиқа монд» барои дарси ҷорӣ.
String remainingText(DateTime end, DateTime now) {
  final m = end.difference(now).inMinutes;
  return m <= 0 ? 'ба охир мерасад' : '$m дақиқа монд';
}
