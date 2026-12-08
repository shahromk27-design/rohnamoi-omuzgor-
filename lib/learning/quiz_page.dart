// lib/learning/quiz_page.dart
import 'package:flutter/material.dart';
import '../data.dart';
import 'quiz_bank.dart';

class QuizPage extends StatefulWidget {
  const QuizPage(this.store, {super.key});
  final Workspace store;
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  String subject = quizBank.keys.first;
  late int grade = grades.first;
  int index = 0;
  int score = 0;
  bool practice = true;
  bool done = false;
  int? selected;
  String status = '';
  bool saving = false;
  List<int> get grades => quizBank[subject]!.keys.toList()..sort();
  List<Question> get questions => quizBank[subject]![grade]!;
  void reset() {
    index = 0;
    score = 0;
    selected = null;
    done = false;
    status = '';
  }

  Future<void> finish() async {
    setState(() {
      done = true;
      saving = true;
    });
    try {
      await widget.store.save(
        Record.create(
          33,
          '$subject · синфи $grade',
          'Натиҷаи тест',
          {
            'Синф': '$grade',
            'Фан': subject,
            'Хол': '$score',
            'Ҳамагӣ': '${questions.length}',
            'Ҳолат': practice ? 'Машқ' : 'Санҷиш',
          },
        ),
      );
      if (mounted) setState(() => status = 'Натиҷа нигоҳ дошта шуд.');
    } catch (_) {
      if (mounted) {
        setState(() => status = 'Нигоҳ доштани натиҷа имкон надошт.');
      }
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final question = questions[index];
    return Scaffold(
      appBar: AppBar(title: const Text('Тести таълимӣ')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          DropdownButtonFormField<String>(
            initialValue: subject,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Фан'),
            items: [
              for (final name in quizBank.keys)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: saving
                ? null
                : (name) {
                    if (name != null) {
                      setState(() {
                        subject = name;
                        if (!grades.contains(grade)) grade = grades.first;
                        reset();
                      });
                    }
                  },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            key: ValueKey(subject),
            initialValue: grade,
            decoration: const InputDecoration(labelText: 'Синф'),
            items: [
              for (final n in grades)
                DropdownMenuItem(value: n, child: Text('Синфи $n')),
            ],
            onChanged: saving
                ? null
                : (n) {
                    if (n != null) {
                      setState(() {
                        grade = n;
                        reset();
                      });
                    }
                  },
          ),
          SwitchListTile(
            value: practice,
            title: const Text('Машқ бо шарҳи ҷавобҳо'),
            onChanged: saving
                ? null
                : (v) => setState(() {
                    practice = v;
                    reset();
                  }),
          ),
          Text('$subject · синфи $grade · ${questions.length} савол'),
          const SizedBox(height: 12),
          if (done) ...[
            Text(
              'Хол: $score аз ${questions.length}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(status),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: saving ? null : () => setState(reset),
              child: const Text('Аз нав оғоз кардан'),
            ),
          ] else ...[
            LinearProgressIndicator(value: index / questions.length),
            const SizedBox(height: 14),
            Text(question.$1, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final (i, answer) in question.$2.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton(
                  onPressed: selected != null
                      ? null
                      : () => setState(() {
                          selected = i;
                          if (i == question.$3) score++;
                        }),
                  child: Text(answer),
                ),
              ),
            if (selected != null) ...[
              if (practice)
                Text(
                  '${selected == question.$3 ? 'Дуруст.' : 'Ҷавоби дуруст: ${question.$2[question.$3]}.'} ${question.$4}',
                ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: index + 1 == questions.length
                    ? finish
                    : () => setState(() {
                        index++;
                        selected = null;
                      }),
                child: Text(
                  index + 1 == questions.length ? 'Натиҷа' : 'Саволи навбатӣ',
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
