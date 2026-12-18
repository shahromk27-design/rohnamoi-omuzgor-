// lib/namuna/namuna_actions.dart
import 'package:flutter/material.dart';
import '../ui/common.dart';
import '../ui/dialogs.dart';
import 'namuna_models.dart';
import 'namuna_repo.dart';
import 'namuna_sync.dart';

/// Амалҳои умумӣ бо ҳуҷҷати омӯзгор — дар «Намунаҳо» ва дар саҳифаи намуна.

Future<void> openMyDocAction(BuildContext context, UserDoc d) =>
    runAction(context, () async {
      final opened = await NamunaSync.openMyDoc(d);
      if (context.mounted) {
        message(
          context,
          opened
              ? 'Дар Word/WPS кушода шуд. Пас аз ислоҳ Ctrl+S кунед.'
              : 'Файл нигоҳ дошта шуд. Пас аз ислоҳ «Фиристодани файли тайёр»-ро пахш кунед.',
        );
      }
    });

Future<void> replaceMyDocAction(BuildContext context, UserDoc d) =>
    runAction(context, () async {
      final doc = await NamunaSync.pickAndSubmit(replace: d);
      if (doc != null && context.mounted) {
        message(context, '«${doc.title}» (в${doc.version}) фиристода шуд.');
      }
    });

Future<void> deleteMyDocAction(BuildContext context, UserDoc d) async {
  if (!await confirm(
    context,
    'Нест кардани ҳуҷҷат',
    '«${d.title}» аз «Ҳуҷҷатҳои ман» нест карда мешавад.',
  )) {
    return;
  }
  if (context.mounted) {
    await runAction(context, () => NamunaRepo.deleteMyDoc(d));
  }
}
