import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rohnamoi_omuzgor/data.dart';
import 'package:rohnamoi_omuzgor/main.dart';
import 'package:rohnamoi_omuzgor/office.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog and valid external integrations', () async {
    final sections = await Section.load();
    expect(sections.map((s) => s.id), List.generate(37, (i) => i + 1));
    expect(
      whatsappLink('+992 900-00-00-00', 'Салом').queryParameters['text'],
      'Салом',
    );
    expect(whatsappLink('+992 900-00-00-00', 'Салом').path, '/992900000000');
    expect(() => whatsappLink('123', ''), throwsFormatException);
    expect(zoomLink('123 456 789').toString(), 'https://zoom.us/j/123456789');
    expect(
      () => zoomLink('https://zoom.us.example.org/j/123456789'),
      throwsFormatException,
    );
  });

  test('Tajik Word and Excel round-trip', () {
    final word = 'Роҳнамои омӯзгор\nҲадаф & натиҷа < 10';
    expect(importOffice(wordFile(word), 'docx'), word);
    final rows = [
      ['Мавзӯъ', 'Шумора'],
      ['Ҳисобот', '21'],
      ['', '=SUM(B2:B2)'],
    ];
    expect(
      importOffice(sheetFile(rows), 'xlsx'),
      rows.map((row) => row.join('\t')).join('\n'),
    );
  });

  test(
    'generates a PDF with the Tajik font and reloads saved records',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = await Workspace.open();
      final record = Record.create(7, 'Ҳадафи омӯзиш', 'Нақша-конспект', {
        'Мавзӯъ': 'Зеҳни сунъӣ',
      });
      await store.save(record);
      expect((await Workspace.open()).records.single.asText(), record.asText());
      final pdf = await pdfFile(record.title, record.asText());
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
      expect(pdf.length, greaterThan(1000));
    },
  );

  testWidgets('mobile: create, save, leave and reopen a lesson plan', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late Workspace workspace;
    final sections = await tester.runAsync(Section.load);
    await tester.runAsync(() async {
      workspace = await Workspace.open();
    });
    await tester.pumpWidget(Guide(workspace, sections!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохтани конспект'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Дарси нав');
    await tester.tap(find.byTooltip('Захира'));
    await tester.pumpAndSettle();
    expect(workspace.records.single.title, 'Дарси нав');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Панели омӯзгор'), findsOneWidget);
    final recent = find.text('Дарси нав');
    await tester.scrollUntilVisible(
      recent,
      220,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.tap(recent);
    await tester.pumpAndSettle();
    expect(find.text('Таҳрири сабт'), findsOneWidget);
    expect(find.text('Дарси нав'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
