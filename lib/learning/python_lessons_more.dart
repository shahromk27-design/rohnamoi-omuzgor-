// lib/learning/python_lessons_more.dart
import 'python_lessons.dart';

/// Дарсҳои иловагии Python (9–16). Ҳар дарс: ном, шарҳ, намуна, машқ, ҳал.
const moreLessons = <Lesson>[
  (
    'Даври while',
    'while амалро то вақте такрор мекунад, ки шарт дуруст аст. Ҳатман тағйирёбандаро иваз кунед, вагарна давр беохир мешавад.',
    "n = 1\nwhile n <= 5:\n    print(n)\n    n += 1",
    'Ададҳои ҷуфтро аз 2 то 20 бо while чоп кунед.',
    "n = 2\nwhile n <= 20:\n    print(n)\n    n += 2",
  ),
  (
    'Сатрҳо (str)',
    'Сатр — матн. Бо len дарозӣ, бо upper ҳарфҳои калон, бо f-сатр арзишро дар матн мегузоранд.',
    "name = 'Python'\nprint(len(name))\nprint(name.upper())\nprint(f'Ман {name} меомӯзам')",
    'Номи худро гиред ва бигӯед, ки чанд ҳарф дорад.',
    "name = input('Ном: ')\nprint(f'{name} — {len(name)} ҳарф')",
  ),
  (
    'Луғатҳо (dict)',
    'Луғат ҷуфтҳои «калид: арзиш»-ро нигоҳ медорад. Аз рӯи калид арзишро зуд меёбем.',
    "grades = {'Алӣ': 5, 'Мадина': 4}\ngrades['Сино'] = 5\nfor name, mark in grades.items():\n    print(name, mark)",
    'Луғати се фан ва баҳоҳоро созед ва баҳои миёнаро ҳисоб кунед.',
    "marks = {'Математика': 5, 'Физика': 4, 'Химия': 5}\nprint(sum(marks.values()) / len(marks))",
  ),
  (
    'Модулҳо: random ва math',
    'Модул — маҷмӯи функсияҳои тайёр. Бо import пайваст карда мешавад.',
    "import random\nimport math\nprint(random.randint(1, 6))\nprint(math.sqrt(49))",
    'Мукааби бозӣ: 5 маротиба адади тасодуфиро аз 1 то 6 чоп кунед.',
    "import random\nfor _ in range(5):\n    print(random.randint(1, 6))",
  ),
  (
    'Коркарди хатоҳо: try / except',
    'Агар корбар ба ҷойи адад матн ворид кунад, барнома қатъ намешавад, балки паём медиҳад.',
    "try:\n    x = int(input('Адад: '))\n    print(10 / x)\nexcept ValueError:\n    print('Адад ворид кунед!')\nexcept ZeroDivisionError:\n    print('Ба сифр тақсим кардан мумкин нест!')",
    'Барномае нависед, ки то вуруди адади дуруст аз корбар бипурсад.',
    "while True:\n    try:\n        x = int(input('Адад: '))\n        break\n    except ValueError:\n        print('Боз кӯшиш кунед')\nprint('Ташаккур:', x)",
  ),
  (
    'Кор бо файлҳо',
    'Бо open файлро мекушоем. Ҳолати "w" — навиштан, "r" — хондан. with файлро худкор мебандад.',
    "with open('notes.txt', 'w', encoding='utf-8') as f:\n    f.write('Салом, файл!\\n')\n\nwith open('notes.txt', encoding='utf-8') as f:\n    print(f.read())",
    'Номи 3 хонандаро ба файл нависед ва баъд онҳоро рақамгузорӣ карда хонед.',
    "names = ['Алӣ', 'Мадина', 'Сино']\nwith open('class.txt', 'w', encoding='utf-8') as f:\n    for n in names:\n        f.write(n + '\\n')\nwith open('class.txt', encoding='utf-8') as f:\n    for i, line in enumerate(f, 1):\n        print(i, line.strip())",
  ),
  (
    'Бозии «Ададро ёб»',
    'Компютер адад фикр мекунад, хонанда меёбад. Ин лоиҳа шарт, давр ва random-ро якҷо мекунад.',
    "import random\nsecret = random.randint(1, 50)\ntries = 0\nwhile True:\n    guess = int(input('Адад (1–50): '))\n    tries += 1\n    if guess < secret:\n        print('Калонтар')\n    elif guess > secret:\n        print('Хурдтар')\n    else:\n        print(f'Офарин! {tries} кӯшиш')\n        break",
    'Шумораи кӯшишҳоро ба 7 маҳдуд кунед.',
    "import random\nsecret = random.randint(1, 50)\nfor tries in range(1, 8):\n    guess = int(input('Адад: '))\n    if guess == secret:\n        print('Офарин!')\n        break\n    print('Калонтар' if guess < secret else 'Хурдтар')\nelse:\n    print('Адад', secret, 'буд')",
  ),
  (
    'Лоиҳа: дафтари баҳоҳо',
    'Функсия, луғат ва файлро якҷоя истифода мебарем: баҳоҳоро ворид, миёнаро ҳисоб ва натиҷаро нигоҳ медорем.',
    "def average(values):\n    return sum(values) / len(values) if values else 0\n\nbook = {}\nfor _ in range(3):\n    name = input('Хонанда: ')\n    marks = [int(m) for m in input('Баҳоҳо (бо фосила): ').split()]\n    book[name] = average(marks)\n\nfor name, avg in book.items():\n    print(f'{name}: {avg:.1f}')",
    'Натиҷаро ба файли grades.txt нависед ва беҳтарин хонандаро нишон диҳед.',
    "best = max(book, key=book.get)\nwith open('grades.txt', 'w', encoding='utf-8') as f:\n    for name, avg in book.items():\n        f.write(f'{name}: {avg:.1f}\\n')\nprint('Беҳтарин:', best)",
  ),
];
