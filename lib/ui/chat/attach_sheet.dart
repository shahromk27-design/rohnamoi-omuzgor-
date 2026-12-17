// lib/ui/chat/attach_sheet.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../chat/chat_models.dart';
import '../../content/template_catalog.dart';
import '../../data.dart';
import '../../office.dart';
import '../../profile/autofill.dart';
import '../../richdoc/docx_writer.dart';
import '../../richdoc/fillable_docs.dart';
import '../fx/fx_colors.dart';
import 'chat_style.dart';

/// Ҳаҷми ниҳоии файл (20 МБ) ва навъҳои иҷозатдодашуда (файлҳои иҷрошаванда — не).
const maxAttachmentBytes = 20 * 1024 * 1024;
const allowedExtensions = [
  'docx',
  'doc',
  'xlsx',
  'xls',
  'pdf',
  'pptx',
  'ppt',
  'png',
  'jpg',
  'jpeg',
];

/// Интихоби замима: ҳуҷҷати барнома (ифтихорнома, маълумотнома, намуна) ё файл аз компютер.
Future<ChatAttachment?> showAttachSheet(
  BuildContext context,
  List<Section> sections,
) => showModalBottomSheet<ChatAttachment>(
  context: context,
  isScrollControlled: true,
  backgroundColor: const Color(0xff0A1D38),
  shape: RoundedRectangleBorder(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
    side: BorderSide(color: Fx.cyan.withValues(alpha: .4)),
  ),
  builder: (_) => _AttachSheet(sections: sections),
);

class _AttachSheet extends StatefulWidget {
  const _AttachSheet({required this.sections});
  final List<Section> sections;
  @override
  State<_AttachSheet> createState() => _AttachSheetState();
}

class _AttachSheetState extends State<_AttachSheet> {
  late final templates = buildTemplates(widget.sections);
  String query = '';
  String? error;
  bool busy = false;

  /// Ифтихорнома/маълумотнома бо маълумоти охирин ва «Маълумоти ман».
  Future<void> pickFillable(FillableDoc doc) async {
    final values = await fillValues(doc);
    final who = (values['ba_kas'] ?? '').trim();
    final name = safeName(who.isEmpty ? doc.title : '${doc.title} - $who');
    if (mounted) {
      Navigator.pop(
        context,
        ChatAttachment('$name.docx', richDocx(doc.build(values))),
      );
    }
  }

  void pickTemplate(TemplateItem item) {
    final record = Record.create(item.section.id, item.kind, item.kind, {
      for (final field in item.section.fields)
        field: (item.fields[field] ?? '').trim().isEmpty
            ? '___'
            : item.fields[field]!,
    });
    Navigator.pop(
      context,
      ChatAttachment(
        '${safeName(item.kind)}.docx',
        exportRecord(record, 'docx'),
      ),
    );
  }

  Future<void> pickFile() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
        withData: true,
      );
      final file = result?.files.single;
      if (file == null) return;
      final bytes = file.bytes;
      if (bytes == null) {
        setState(() => error = 'Файлро хондан имкон надошт.');
      } else if (bytes.length > maxAttachmentBytes) {
        setState(() => error = 'Файл аз 20 МБ калон аст.');
      } else if (!allowedExtensions.contains(
        file.name.split('.').last.toLowerCase(),
      )) {
        setState(() => error = 'Ин навъи файл иҷозат нест.');
      } else if (mounted) {
        Navigator.pop(context, ChatAttachment(file.name, bytes));
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Интихоби файл имкон надошт.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final t in templates)
        if (t.matches(query)) t,
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Fx.titanium.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Замима',
                style: TextStyle(
                  color: Fx.crystal,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _tile(
                icon: busy
                    ? Icons.hourglass_top_rounded
                    : Icons.upload_file_rounded,
                color: Fx.sky,
                title: 'Файл аз компютер',
                subtitle: 'Word, Excel, PDF, PowerPoint, акс · то 20 МБ',
                onTap: busy ? null : pickFile,
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Color(0xffFF6B6B)),
                  ),
                ),
              const SizedBox(height: 14),
              const Text('Пур кардан дар барнома', style: chatMuted),
              const SizedBox(height: 6),
              for (final doc in fillableDocs)
                _tile(
                  icon: doc.icon,
                  color: Color(0xFF000000 | doc.color).withValues(alpha: 1),
                  title: doc.title,
                  subtitle: 'Бо маълумоти охирини шумо · Word',
                  onTap: () => pickFillable(doc),
                ),
              const SizedBox(height: 14),
              const Text('Намунаҳо', style: chatMuted),
              const SizedBox(height: 6),
              TextField(
                style: const TextStyle(color: Fx.crystal),
                cursorColor: Fx.cyan,
                onChanged: (v) => setState(() => query = v),
                decoration: fxInput(
                  hint: 'Ҷустуҷӯи намуна',
                  icon: Icons.search_rounded,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: list.isEmpty
                    ? const Center(
                        child: Text('Намуна ёфт нашуд', style: chatMuted),
                      )
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (context, i) => _tile(
                          icon: Icons.description_outlined,
                          color: Fx.cyan,
                          title: list[i].kind,
                          subtitle: list[i].section.title,
                          onTap: () => pickTemplate(list[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color),
    ),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: Fx.crystal, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      subtitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: chatMuted,
    ),
    trailing: const Icon(Icons.add_circle_outline_rounded, color: Fx.cyan),
    onTap: onTap,
  );
}
