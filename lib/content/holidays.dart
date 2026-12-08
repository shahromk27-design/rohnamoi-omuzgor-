// lib/content/holidays.dart

/// Идҳо ва рӯзҳои истироҳати Ҷумҳурии Тоҷикистон барои тақвим.
///
/// Санаҳои собит аз Қонуни ҶТ «Дар бораи идҳо» гирифта шудаанд.
/// Иди Рамазон ва Иди Қурбон ҳар сол бо қарори Ҳукумат тасдиқ мешаванд,
/// бинобар ин санаҳои онҳо «тахминӣ» ишора шудаанд.
/// Рӯзҳои интиқолӣ (масалан, вақте ид ба якшанбе рост меояд) ҳар сол
/// бо қарори Ҳукумат эълон мешаванд. Онҳоро дар бахши №12 ҳамчун
/// «Рӯзи истироҳат» илова кунед, то дар тақвим намоён шаванд.
class Holiday {
  const Holiday(
    this.name, {
    this.dayOff = true,
    this.approximate = false,
  });
  final String name;
  final bool dayOff;
  final bool approximate;
}

/// Идҳои собит: калид = моҳ * 100 + рӯз.
const _fixed = <int, Holiday>{
  101: Holiday('Соли нав'),
  223: Holiday('Рӯзи Артиши миллӣ', dayOff: false),
  308: Holiday('Рӯзи модар'),
  321: Holiday('Иди байналмилалии Наврӯз'),
  322: Holiday('Иди байналмилалии Наврӯз'),
  323: Holiday('Иди байналмилалии Наврӯз'),
  324: Holiday('Иди байналмилалии Наврӯз'),
  501: Holiday('Рӯзи байналмилалии меҳнаткашон'),
  509: Holiday('Рӯзи Ғалаба'),
  627: Holiday('Рӯзи Ваҳдати миллӣ'),
  901: Holiday('Рӯзи дониш', dayOff: false),
  909: Holiday('Рӯзи Истиқлолияти давлатӣ'),
  1106: Holiday('Рӯзи Конститутсия'),
  1124: Holiday('Рӯзи Парчами давлатӣ', dayOff: false),
};

/// Идҳои динӣ, ки ҳар сол иваз мешаванд (санаи тахминӣ).
final _moving = <DateTime, Holiday>{
  DateTime(2026, 3, 20): const Holiday('Иди Рамазон', approximate: true),
  DateTime(2026, 5, 27): const Holiday('Иди Қурбон', approximate: true),
  DateTime(2027, 3, 9): const Holiday('Иди Рамазон', approximate: true),
  DateTime(2027, 5, 16): const Holiday('Иди Қурбон', approximate: true),
  DateTime(2028, 2, 26): const Holiday('Иди Рамазон', approximate: true),
  DateTime(2028, 5, 5): const Holiday('Иди Қурбон', approximate: true),
};

/// Ҳамаи идҳои як рӯз.
List<Holiday> holidaysOn(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  return [
    if (_fixed[date.month * 100 + date.day] case final fixed?) fixed,
    if (_moving[date] case final moving?) moving,
  ];
}

/// Якшанбе рӯзи истироҳат аст (дар мактабҳо ҳафтаи корӣ 6-рӯза аст).
bool isWeekend(DateTime day) => day.weekday == DateTime.sunday;

/// Рӯйхати идҳои як моҳ барои намоиш дар зери тақвим.
List<(DateTime, Holiday)> holidaysInMonth(int year, int month) {
  final days = DateTime(year, month + 1, 0).day;
  return [
    for (var d = 1; d <= days; d++)
      for (final h in holidaysOn(DateTime(year, month, d)))
        (DateTime(year, month, d), h),
  ];
}
