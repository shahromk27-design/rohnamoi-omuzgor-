// lib/learning/python_lessons.dart
/// Ҳар дарс: (ном, шарҳ, намунаи код, машқ, ҳалли намунавӣ)
typedef Lesson = (String, String, String, String, String);


const lessons = <Lesson>[
  (
    'Насби Python ва VS Code',
    'Python ва Visual Studio Code-ро аз сомонаҳои расмӣ насб кунед. Дар VS Code васеъкунии Python-ро фаъол карда, бо Python: Select Interpreter муҳитро интихоб кунед. Файли main.py созед.',
    "print('Салом, Бахтиёр!')",
    "Барномаро бо тугмаи Run Python File иҷро кунед. Номи худро дар паём гузоред.",
    "print('Салом, Мустафо!')",
  ),
  (
    'Тағйирёбандаҳо',
    'Ном ба арзиш ишора мекунад. Python навъи арзишро ҳангоми иҷро муайян мекунад.',
    "name = 'Бахтиёр'\nage = 14\nprint(name, age)",
    "Номи фан ва рақами синфро нигоҳ доред ва чоп кунед.",
    "subject = 'Технологияи иттилоотӣ'\ngrade = 8\nprint(subject, grade)",
  ),
  (
    'Ворид кардани маълумот',
    'input матн мегирад. int матни рақамиро ба адади бутун табдил медиҳад.',
    "x = int(input('Адад: '))\nprint(x * 2)",
    "Ду адад гиред ва ҷамъашонро чоп кунед.",
    "a = int(input('Адади аввал: '))\nb = int(input('Адади дуюм: '))\nprint(a + b)",
  ),
  (
    'Шарт ва муқоиса',
    'if шартро месанҷад. Блокҳои дохилӣ бо фосила аз аввали сатр ҷудо мешаванд.',
    "score = 75\nif score >= 50:\n    print('Гузашт')\nelse:\n    print('Такрор кунед')",
    "Бо оператори % ҷуфт ё тоқ будани ададро муайян кунед.",
    "n = int(input('Адад: '))\nif n % 2 == 0:\n    print('Ҷуфт')\nelse:\n    print('Тоқ')",
  ),
  (
    'Даври for',
    'for метавонад аз болои пайдарпаӣ гузарад. range(1, 5) ададҳои 1 то 4 медиҳад.',
    "for i in range(1, 5):\n    print(i)",
    "Квадрати ададҳои аз 1 то 5-ро чоп кунед.",
    "for i in range(1, 6):\n    print(i * i)",
  ),
  (
    'Рӯйхатҳо',
    'Рӯйхат маҷмӯи арзишҳо аст. append унсури нав илова мекунад.',
    "scores = [7, 8, 9]\nscores.append(10)\nprint(sum(scores) / len(scores))",
    "Аз рӯйхати [2, 6, 3] калонтарин ададро ёбед.",
    "numbers = [2, 6, 3]\nprint(max(numbers))",
  ),
  (
    'Функсияҳо',
    'Бо def функсия таъриф мешавад. return натиҷаро бармегардонад.',
    "def area(width, height):\n    return width * height\n\nprint(area(4, 5))",
    "Функсияе созед, ки ҳароратро аз Celsius ба Fahrenheit табдил медиҳад.",
    "def fahrenheit(c):\n    return c * 9 / 5 + 32\n\nprint(fahrenheit(20))",
  ),
  (
    'Лоиҳаи хурд',
    'Функсия, рӯйхат ва ҳисобро якҷо истифода баред. Рӯйхати холиро пеш аз тақсим санҷед.',
    "def average(values):\n    if not values:\n        return 0\n    return sum(values) / len(values)\n\nprint(average([6, 9, 10]))",
    "Барномаро васеъ кунед, то шумора ва баландтарин холро ҳам нишон диҳад.",
    "scores = [6, 9, 10]\nif scores:\n    print(len(scores), max(scores), sum(scores) / len(scores))",
  ),
];
