// lib/ui/chat/chat_bubble.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../chat/chat_models.dart';
import '../fx/fx_colors.dart';
import 'chat_style.dart';

/// Ҳубобчаи паём: паёми ман — кабуд (рост), паёми дигарон — шишагин (чап).
/// Файл, тугмаҳои мушовир, навиштаҷоти «Пешнависи AI» ва ҳолати фиристодан дорад.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    required this.message,
    required this.showAuthor,
    required this.onOpenFile,
    required this.onAction,
    required this.onDelete,
    super.key,
  });
  final ChatMessage message;
  final bool showAuthor;
  final void Function(ChatAttachment file) onOpenFile;
  final void Function(HelperAction action) onAction;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    if (message.system) return _system();
    final mine = message.mine;
    final maxWidth = MediaQuery.sizeOf(context).width * .62;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 5),
      bottomRight: Radius.circular(mine ? 5 : 18),
    );
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth.clamp(240, 560)),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: mine
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Fx.electric, Fx.sapphire],
              )
            : LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: .10),
                  Colors.white.withValues(alpha: .05),
                ],
              ),
        border: Border.all(
          color: mine
              ? Fx.cyan.withValues(alpha: .35)
              : Fx.cyan.withValues(alpha: .2),
        ),
        boxShadow: mine
            ? [
                BoxShadow(
                  color: Fx.electric.withValues(alpha: .25),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showAuthor && !mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                message.author,
                style: const TextStyle(
                  color: Fx.cyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          if (message.file != null) _file(message.file!),
          if (message.text.isNotEmpty)
            SelectableText(
              message.text,
              style: const TextStyle(
                color: Fx.crystal,
                fontSize: 14.5,
                height: 1.35,
              ),
            ),
          if (message.aiDraft)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.auto_awesome, size: 13, color: Fx.gold),
                  const SizedBox(width: 4),
                  Text(
                    'Пешнависи AI — пеш аз истифода санҷед',
                    style: TextStyle(
                      color: Fx.gold.withValues(alpha: .9),
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          if (message.actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in message.actions)
                    FxPill(
                      label: a.label,
                      icon: Icons.arrow_forward_rounded,
                      onTap: () => onAction(a),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.bottomRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  clockTime(message.time),
                  style: TextStyle(
                    color: mine ? const Color(0xffCFE8FF) : Fx.titanium,
                    fontSize: 10.5,
                  ),
                ),
                if (mine) ...[const SizedBox(width: 4), _status()],
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onSecondaryTapDown: (d) => _menu(context, d.globalPosition),
          onLongPressStart: (d) => _menu(context, d.globalPosition),
          child: bubble,
        ),
      ),
    );
  }

  Widget _status() => switch (message.status) {
    MessageStatus.sending => const Icon(
      Icons.schedule_rounded,
      size: 13,
      color: Color(0xffCFE8FF),
    ),
    MessageStatus.sent => const Icon(
      Icons.done_rounded,
      size: 14,
      color: Color(0xffCFE8FF),
    ),
    MessageStatus.read => const Icon(
      Icons.done_all_rounded,
      size: 14,
      color: Fx.cyan,
    ),
    MessageStatus.failed => const Icon(
      Icons.error_outline_rounded,
      size: 14,
      color: Color(0xffFF6B6B),
    ),
  };

  Widget _file(ChatAttachment file) {
    final ext = file.name.split('.').last.toLowerCase();
    // Расми сервер то боргирӣ ҳамчун файл нишон дода мешавад.
    final image =
        !file.isRemote &&
        ['png', 'jpg', 'jpeg', 'gif', 'webp'].contains(ext);
    if (image) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: InkWell(
          onTap: () => onOpenFile(file),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(file.bytes, height: 180, fit: BoxFit.cover),
          ),
        ),
      );
    }
    final (IconData icon, Color color) = switch (ext) {
      'docx' || 'doc' => (Icons.description_rounded, Fx.sky),
      'xlsx' || 'xls' => (Icons.table_chart_rounded, Fx.emerald),
      'pdf' => (Icons.picture_as_pdf_rounded, const Color(0xffFF6B6B)),
      'pptx' || 'ppt' => (Icons.slideshow_rounded, Fx.gold),
      _ => (Icons.insert_drive_file_rounded, Fx.titanium),
    };
    final app = switch (ext) {
      'docx' || 'doc' => 'Word / WPS',
      'xlsx' || 'xls' => 'Excel / WPS',
      'pptx' || 'ppt' => 'PowerPoint / WPS',
      _ => 'барнома',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onOpenFile(file),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.black.withValues(alpha: .18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      file.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Fx.crystal,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${file.sizeText} · Кушодан дар $app',
                      style: const TextStyle(color: Fx.cyan, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _system() => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white.withValues(alpha: .06),
      ),
      child: Text(message.text, style: chatMuted.copyWith(fontSize: 12)),
    ),
  );

  Future<void> _menu(BuildContext context, Offset position) async {
    if (message.text.isEmpty && onDelete == null) return;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final choice = await showMenu<String>(
      context: context,
      color: const Color(0xff0A1D38),
      position: RelativeRect.fromRect(
        position & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (message.text.isNotEmpty)
          const PopupMenuItem(
            value: 'copy',
            child: Text('Нусха бардоштан', style: TextStyle(color: Fx.crystal)),
          ),
        if (onDelete != null)
          const PopupMenuItem(
            value: 'delete',
            child: Text(
              'Нест кардан',
              style: TextStyle(color: Color(0xffFF6B6B)),
            ),
          ),
      ],
    );
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: message.text));
    } else if (choice == 'delete') {
      onDelete?.call();
    }
  }
}
