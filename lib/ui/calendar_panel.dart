// lib/ui/calendar_panel.dart
import 'package:flutter/material.dart';
import '../content/holidays.dart';
import '../data.dart';
import 'common.dart';

/// Тақвими моҳона: идҳо, рӯзҳои истироҳат ва чорабиниҳои бахши №12.
class CalendarPanel extends StatefulWidget {
  const CalendarPanel(this.store, {required this.onOpen, super.key});
  final Workspace store;
  final VoidCallback onOpen;
  @override
  State<CalendarPanel> createState() => _CalendarPanelState();
}

/// Санаро аз матн мехонад: 2026-12-08, 08.12.2026 ё 8/12/2026.
DateTime? parseDay(String text) {
  final value = text.trim();
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(value);
  if (iso != null) {
    return _safeDate(iso.group(1)!, iso.group(2)!, iso.group(3)!);
  }
  final local = RegExp(r'^(\d{1,2})[./](\d{1,2})[./](\d{4})').firstMatch(value);
  if (local != null) {
    return _safeDate(local.group(3)!, local.group(2)!, local.group(1)!);
  }
  return null;
}

DateTime? _safeDate(String y, String m, String d) {
  final year = int.parse(y), month = int.parse(m), day = int.parse(d);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  return date.month == month ? date : null;
}

/// Рӯзҳои сабт: як сана ё фосила («01.01.2027 - 10.01.2027»).
List<DateTime> recordDays(Record record) {
  final parts = (record.fields['Сана'] ?? '').split(RegExp(r'\s+[-–—]\s+'));
  final start = parseDay(parts.first);
  if (start == null) return [];
  final end = parts.length > 1 ? parseDay(parts[1]) : null;
  if (end == null || end.isBefore(start)) return [start];
  final count = end.difference(start).inDays.clamp(0, 120);
  return [
    for (var i = 0; i <= count; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

class _CalendarPanelState extends State<CalendarPanel> {
  late DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  Map<DateTime, List<Record>> events() {
    final result = <DateTime, List<Record>>{};
    for (final r in widget.store.records.where((r) => r.section == 12)) {
      for (final day in recordDays(r)) {
        result.putIfAbsent(day, () => []).add(r);
      }
    }
    return result;
  }

  void showDay(DateTime day, List<Record> items) {
    final holidays = holidaysOn(day);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            heading('${day.day} ${monthNames[day.month - 1]} ${day.year}'),
            const SizedBox(height: 8),
            if (holidays.isEmpty && items.isEmpty)
              Text(isWeekend(day) ? 'Рӯзи истироҳат' : 'Рӯзи корӣ'),
            for (final h in holidays)
              ListTile(
                leading: Icon(
                  Icons.celebration_outlined,
                  color: h.dayOff ? holidayRed : null,
                ),
                title: Text(h.name),
                subtitle: Text(
                  [
                    h.dayOff ? 'Рӯзи истироҳат' : 'Санаи хотирмон',
                    if (h.approximate) 'санаи тахминӣ, бо қарори Ҳукумат',
                  ].join(' · '),
                ),
              ),
            for (final r in items)
              ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: Text(r.title),
                subtitle: Text(
                  [
                    r.kind,
                    if ((r.fields['Соат'] ?? '').isNotEmpty) r.fields['Соат']!,
                    if ((r.fields['Ҷой'] ?? '').isNotEmpty) r.fields['Ҷой']!,
                  ].join(' · '),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month).weekday - 1;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final now = DateTime.now();
    final marks = events();
    final list = holidaysInMonth(month.year, month.month);
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: heading('Тақвим')),
              IconButton(
                tooltip: 'Илова кардани чорабинӣ',
                onPressed: widget.onOpen,
                icon: Icon(
                  Icons.edit_calendar_outlined,
                  color: accent(context),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Моҳи пеш',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: Text('${monthNames[month.month - 1]} ${month.year}'),
              ),
              IconButton(
                tooltip: 'Моҳи оянда',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (final day in dayNames)
                Expanded(
                  child: Center(
                    child: Text(day, style: const TextStyle(fontSize: 11)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          for (var row = 0; row < (first + days + 6) ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: cell(
                      row * 7 + col - first + 1,
                      days,
                      now,
                      marks,
                      scheme,
                    ),
                  ),
              ],
            ),
          if (list.isNotEmpty) ...[
            const Divider(height: 20),
            for (final (day, h) in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${day.day} — ${h.name}${h.approximate ? ' (тахминӣ)' : ''}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: h.dayOff ? holidayRed : null,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget cell(
    int value,
    int days,
    DateTime now,
    Map<DateTime, List<Record>> marks,
    ColorScheme scheme,
  ) {
    if (value < 1 || value > days) return const SizedBox(height: 38);
    final day = DateTime(month.year, month.month, value);
    final today =
        value == now.day && now.month == month.month && now.year == month.year;
    final holidays = holidaysOn(day);
    final off = isWeekend(day) || holidays.any((h) => h.dayOff);
    final items = marks[day] ?? const <Record>[];
    final restRecord = items.any(
      (r) => r.kind == 'Рӯзи истироҳат' || r.kind == 'Таътил',
    );
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => showDay(day, items),
      child: Container(
        height: 38,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: today ? scheme.primary.withValues(alpha: .18) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: off || restRecord ? holidayRed : null,
                fontWeight: today || holidays.isNotEmpty
                    ? FontWeight.w900
                    : null,
              ),
            ),
            if (items.isNotEmpty || holidays.isNotEmpty)
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: items.isNotEmpty ? scheme.primary : holidayRed,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
