// lib/ui/video_panel.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../live/live_lesson.dart';
import '../live/live_store.dart';
import '../live/live_view.dart';

/// Ҷадвали видео: «Дарсҳои зинда» бо Zoom.
/// Сохтори кӯҳна (VideoPanel(store)) нигоҳ дошта шудааст, то дигар файлҳо иваз нашаванд.
class VideoPanel extends StatefulWidget {
  const VideoPanel(this.store, {super.key});
  final Object? store;
  @override
  State<VideoPanel> createState() => _VideoPanelState();
}

class _VideoPanelState extends State<VideoPanel> {
  final LiveStore live = LiveStore.create();
  StreamSubscription<List<LiveLesson>>? sub;
  List<LiveLesson> lessons = const [];
  bool canCreate = false;
  String hostName = '';

  @override
  void initState() {
    super.initState();
    sub = live.watch().listen(
      (items) {
        if (mounted) setState(() => lessons = items);
      },
      onError: (Object _) {},
    );
    live.canCreate().then((v) {
      if (mounted) setState(() => canCreate = v);
    }, onError: (Object _) {});
    live.currentName().then((v) {
      if (mounted) setState(() => hostName = v);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LiveView(
    store: live,
    lessons: lessons,
    canCreate: canCreate,
    hostName: hostName,
  );
}
