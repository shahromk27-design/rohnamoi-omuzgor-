// lib/learning/room_plan.dart
import 'package:flutter/material.dart';
import '../data.dart';
import '../office.dart';

/// Тавсияҳо барои ҷойгиркунӣ ва истифодаи бехатари компютерҳо.
const roomGuide =
    '• Мизҳоро дар қад-қади деворҳо (П-шакл) гузоред, то омӯзгор ҳамаи экранҳоро бинад.\n'
    '• Экранҳо ба тиреза ё аз тиреза рост нигаронида нашаванд — нур дар экран инъикос меёбад.\n'
    '• Масофаи чашм то экран 50–70 см бошад; канори болоии экран дар сатҳи чашм.\n'
    '• Байни мониторҳо: аз пушт ба пеш тақрибан 2 м, паҳлу ба паҳлу тақрибан 1,2 м.\n'
    '• Гузаргоҳи асосӣ на камтар аз 1 м; роҳи баромад ҳамеша озод.\n'
    '• Симҳо дар қуттиҳои пӯшида, розеткаҳо бо заземление, калиди умумӣ назди омӯзгор.\n'
    '• Курсиҳо бо баландии танзимшаванда; пойҳои хонанда бояд ба замин расанд.\n'
    '• Ҳар 15–20 дақиқа барои чашм ва бадан танаффуси кӯтоҳ.\n'
    '• Оташхомӯшкунаки CO₂ ва қуттии доруи аввалия дар ҷойи намоён.';

const planKeys = ['', 'Миз', 'Компютер', 'Гузаргоҳ', 'Барқ', 'Шабака'];
const planIcons = [
  Icons.add,
  Icons.table_restaurant,
  Icons.computer,
  Icons.directions_walk,
  Icons.electrical_services,
  Icons.lan_outlined,
];

class RoomPlan extends StatefulWidget {
  const RoomPlan(this.store, {super.key});
  final Workspace store;
  @override
  State<RoomPlan> createState() => _RoomPlanState();
}

class _RoomPlanState extends State<RoomPlan> {
  final cells = List.filled(30, 0);
  int selected = 1;
  Record? saved;
  @override
  void initState() {
    super.initState();
    saved = widget.store.records
        .where((r) => r.section == 32 && r.kind == 'Нақшаи ҷойгиршавӣ')
        .firstOrNull;
    final data = saved?.fields['Нақша']?.split(',') ?? [];
    if (data.length == cells.length) {
      for (var i = 0; i < cells.length; i++) {
        cells[i] = (int.tryParse(data[i]) ?? 0).clamp(0, 5);
      }
    }
  }

  String asText() => [
    for (var r = 0; r < 5; r++)
      [
        for (var c = 0; c < 6; c++)
          cells[r * 6 + c] == 0 ? '□' : planKeys[cells[r * 6 + c]],
      ].join(' | '),
  ].join('\n');
  Future<void> action(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Амал иҷро нашуд.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Нақшаи ҷойгиршавӣ')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Асбобро интихоб кунед ва чашмаки нақшаро пахш кунед.',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        const Card(
          child: ExpansionTile(
            leading: Icon(Icons.tips_and_updates_outlined),
            title: Text('Тарзи дурусти ҷойгиркунии компютерҳо'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(roomGuide)],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < planKeys.length; i++)
              ChoiceChip(
                label: Text(i == 0 ? 'Пок кардан' : planKeys[i]),
                selected: selected == i,
                onSelected: (_) => setState(() => selected = i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
              ),
              itemBuilder: (context, i) => Card(
                child: IconButton(
                  tooltip: cells[i] == 0 ? 'Чашмаки холӣ' : planKeys[cells[i]],
                  onPressed: () => setState(() => cells[i] = selected),
                  icon: Icon(planIcons[cells[i]], size: 22),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: () => action(() async {
                final record = Record.create(
                  32,
                  'Нақшаи синфхона',
                  'Нақшаи ҷойгиршавӣ',
                  {'Нақша': cells.join(',')},
                  id: saved?.id,
                );
                await widget.store.save(record);
                saved = record;
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Нақша нигоҳ дошта шуд.')),
                  );
                }
              }),
              child: const Text('Нигоҳ доштан'),
            ),
            OutlinedButton(
              onPressed: () => action(() async {
                await saveBytes(
                  'Naqshai_sinfkhona.pdf',
                  await pdfFile('Нақшаи синфхона', asText()),
                );
              }),
              child: const Text('PDF'),
            ),
          ],
        ),
      ],
    ),
  );
}
