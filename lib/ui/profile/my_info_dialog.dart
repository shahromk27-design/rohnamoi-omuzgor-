// lib/ui/profile/my_info_dialog.dart
import 'package:flutter/material.dart';
import '../../profile/my_info.dart';
import '../chat/chat_style.dart';
import '../fx/fx_colors.dart';

/// Тирезаи таҳрири «Маълумоти ман». Натиҷа: маълумоти нав ё null (бекор шуд).
Future<MyInfo?> showMyInfoDialog(BuildContext context, MyInfo info) =>
    showDialog<MyInfo>(context: context, builder: (_) => _MyInfoDialog(info));

class _MyInfoDialog extends StatefulWidget {
  const _MyInfoDialog(this.info);
  final MyInfo info;
  @override
  State<_MyInfoDialog> createState() => _MyInfoDialogState();
}

class _MyInfoDialogState extends State<_MyInfoDialog> {
  late final c = <String, TextEditingController>{
    'fullName': TextEditingController(text: widget.info.fullName),
    'position': TextEditingController(text: widget.info.position),
    'subjects': TextEditingController(text: widget.info.subjects),
    'classes': TextEditingController(text: widget.info.classes),
    'school': TextEditingController(text: widget.info.school),
    'city': TextEditingController(text: widget.info.city),
    'director': TextEditingController(text: widget.info.director),
    'phone': TextEditingController(text: widget.info.phone),
  };
  String? nameError;

  static const _fields = <(String, String, String, IconData)>[
    (
      'fullName',
      'Ному насаб',
      'Каримов Муҳаммад',
      Icons.person_outline_rounded,
    ),
    ('position', 'Вазифа', 'Омӯзгори информатика', Icons.work_outline_rounded),
    (
      'subjects',
      'Фан(ҳо)',
      'Информатика, математика',
      Icons.menu_book_outlined,
    ),
    ('classes', 'Синфҳо', '8А, 9Б, 10А', Icons.groups_outlined),
    ('school', 'Мактаб', 'МТМУ №5-и ноҳияи Рӯдакӣ', Icons.apartment_outlined),
    ('city', 'Шаҳр / ноҳия', 'ш. Душанбе', Icons.location_on_outlined),
    ('director', 'Ному насаби директор', 'Раҳимов Н.', Icons.badge_outlined),
    ('phone', 'Телефон', '+992 900 00 00 00', Icons.phone_outlined),
  ];

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  void save() {
    final name = c['fullName']!.text.trim();
    if (name.length < 3) {
      setState(() => nameError = 'Ному насабро нависед');
      return;
    }
    String v(String k) => c[k]!.text.trim();
    Navigator.pop(
      context,
      widget.info.copyWith(
        fullName: name,
        position: v('position'),
        subjects: v('subjects'),
        classes: v('classes'),
        school: v('school'),
        city: v('city'),
        director: v('director'),
        phone: v('phone'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FxDialog(
    title: 'Маълумоти ман',
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Бекор', style: TextStyle(color: Fx.titanium)),
      ),
      const SizedBox(width: 8),
      FilledButton(
        onPressed: save,
        style: fxPrimary(),
        child: const Text('Нигоҳ доштан'),
      ),
    ],
    child: ListView(
      shrinkWrap: true,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Fx.emerald.withValues(alpha: .1),
            border: Border.all(color: Fx.emerald.withValues(alpha: .4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_fix_high_rounded, color: Fx.emerald, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Мактаб, шаҳр, директор ва телефон дар ифтихорнома ва маълумотнома худкор гузошта мешаванд.',
                  style: TextStyle(color: Fx.crystal, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
        for (final (key, label, hint, icon) in _fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: c[key],
              autofocus: key == 'fullName' && widget.info.fullName.isEmpty,
              style: const TextStyle(color: Fx.crystal),
              cursorColor: Fx.cyan,
              keyboardType: key == 'phone'
                  ? TextInputType.phone
                  : TextInputType.text,
              onChanged: key == 'fullName' && nameError != null
                  ? (_) => setState(() => nameError = null)
                  : null,
              onSubmitted: (_) => save(),
              decoration: fxInput(
                label: label,
                hint: hint,
                icon: icon,
                error: key == 'fullName' ? nameError : null,
              ),
            ),
          ),
      ],
    ),
  );
}
