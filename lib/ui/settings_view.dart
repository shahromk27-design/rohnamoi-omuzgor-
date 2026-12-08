// lib/ui/settings_view.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../office.dart';
import 'common.dart';
import 'dialogs.dart';

/// Ҷадвали «Танзимот»: реҷаи равшан, сервери AI, нусхаи эҳтиётӣ ва барқарорсозӣ.
class SettingsView extends StatefulWidget {
  const SettingsView(this.store, {required this.onTheme, super.key});
  final Workspace store;
  final VoidCallback onTheme;
  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  Workspace get store => widget.store;

  Future<void> configure() async {
    final value = await ask(
      context,
      'Сервери AI',
      'Суроғаи HTTPS',
      initial: store.endpoint,
    );
    if (value == null || !mounted) return;
    await runAction(context, () async {
      if (value.trim().isNotEmpty) {
        final uri = Uri.tryParse(value.trim());
        final local = uri?.host == '127.0.0.1' || uri?.host == 'localhost';
        if (uri == null ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty ||
            (!local && uri.scheme != 'https') ||
            (local && !['http', 'https'].contains(uri.scheme))) {
          throw const FormatException('Суроғаи дурусти HTTPS ворид кунед.');
        }
      }
      await store.server(value.trim());
      if (mounted) setState(() {});
    });
  }

  Future<void> backup() => runAction(
    context,
    () => saveBytes(
      'Rohnamoi_backup.json',
      Uint8List.fromList(
        utf8.encode(jsonEncode(store.records.map((r) => r.toJson()).toList())),
      ),
    ),
  );

  Future<void> restore() => runAction(context, () async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || !mounted) return;
    final bytes = result.files.single.bytes;
    if (bytes == null || bytes.length > 8 * 1024 * 1024) {
      throw const FormatException('Файли нусхаи эҳтиётӣ нодуруст аст.');
    }
    final incoming = Workspace.parse(utf8.decode(bytes));
    final approved = await confirm(
      context,
      'Ворид кардани сабтҳо',
      '${incoming.length} сабт ба дастгоҳ ворид мешавад. Версияи навтари ҳар сабт нигоҳ дошта мешавад.',
    );
    if (!approved || !mounted) return;
    final merged = {for (final r in store.records) r.id: r};
    for (final r in incoming) {
      if (!merged.containsKey(r.id) ||
          r.updated.compareTo(merged[r.id]!.updated) > 0) {
        merged[r.id] = r;
      }
    }
    final records = merged.values.toList()
      ..sort((a, b) => b.updated.compareTo(a.updated));
    await store.replace(records);
    if (mounted) {
      setState(() {});
      message(context, 'Воридот анҷом ёфт.');
    }
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      heading('Танзимот'),
      const SizedBox(height: 10),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            SwitchListTile(
              value: store.light,
              onChanged: (_) => widget.onTheme(),
              title: const Text('Реҷаи равшан'),
            ),
            ListTile(
              leading: const Icon(Icons.cloud_outlined),
              title: const Text('Сервери AI'),
              subtitle: Text(
                store.endpoint.isEmpty ? 'Пайваст нашудааст' : store.endpoint,
              ),
              onTap: configure,
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('Нусхаи эҳтиётӣ (JSON)'),
              onTap: backup,
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Ворид кардани нусхаи эҳтиётӣ'),
              onTap: restore,
            ),
          ],
        ),
      ),
    ],
  );
}
