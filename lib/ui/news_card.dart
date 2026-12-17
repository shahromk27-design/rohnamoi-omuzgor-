// lib/ui/news_card.dart
import 'package:flutter/material.dart';
import '../data.dart';
import 'app_theme.dart';

/// Хабарҳо аз бахши №29. «Эълон» — хабари фаврӣ (корти сурх дар боло),
/// «Хабар» — хабари оддӣ (рӯйхат). Баъдтар ин маълумот аз admin меояд.
bool isUrgent(Record r) => r.kind == 'Эълон';

String newsText(Record r) => (r.fields['Матн'] ?? '').trim();

String agoText(String iso) {
  final time = DateTime.tryParse(iso)?.toLocal();
  if (time == null) return '';
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'ҳозир';
  if (diff.inMinutes < 60) return '${diff.inMinutes} дақиқа пеш';
  if (diff.inHours < 24) return '${diff.inHours} соат пеш';
  if (diff.inDays == 1) return 'дирӯз';
  return '${diff.inDays} рӯз пеш';
}

/// Карусели хабарҳои фаврӣ.
class UrgentCarousel extends StatefulWidget {
  const UrgentCarousel({required this.items, required this.onOpen, super.key});
  final List<Record> items;
  final ValueChanged<Record> onOpen;
  @override
  State<UrgentCarousel> createState() => _UrgentCarouselState();
}

class _UrgentCarouselState extends State<UrgentCarousel> {
  final controller = PageController();
  int page = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 168,
        child: PageView.builder(
          controller: controller,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => page = i),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _UrgentCard(widget.items[i], widget.onOpen),
          ),
        ),
      ),
      if (widget.items.length > 1) ...[
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.items.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == page
                      ? AppColors.urgent
                      : Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    ],
  );
}

class _UrgentCard extends StatelessWidget {
  const _UrgentCard(this.item, this.onOpen);
  final Record item;
  final ValueChanged<Record> onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.urgent,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => onOpen(item),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffFCEBEB),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Фаврӣ',
                    style: TextStyle(
                      color: Color(0xff791F1F),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    agoText(item.updated),
                    style: const TextStyle(
                      color: AppColors.urgentSoft,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                newsText(item),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.urgentSoft,
                  fontSize: 13,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Кушодан',
                  style: TextStyle(
                    color: Color(0xff791F1F),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Як сатри хабари оддӣ.
class NewsTile extends StatelessWidget {
  const NewsTile(this.item, {required this.onOpen, super.key});
  final Record item;
  final ValueChanged<Record> onOpen;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap: () => onOpen(item),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Tones.blue.bg(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.campaign_outlined, color: Tones.blue.fg(context)),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          agoText(item.updated),
          item.fields['Аудитория'] ?? '',
        ].where((s) => s.trim().isNotEmpty).join(' · '),
      ),
    ),
  );
}
