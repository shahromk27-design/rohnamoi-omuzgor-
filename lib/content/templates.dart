// lib/content/templates.dart
import 'templates_docs.dart';
import 'templates_plans.dart';

/// Матни пешакии майдонҳо барои сабти нав аз рӯи бахш ва навъ.
/// Агар қолаб набошад, харитаи холӣ бармегардад.
Map<String, String> templateFor(int section, String kind) =>
    planTemplates[section]?[kind] ?? docTemplates[section]?[kind] ?? const {};

/// Оё барои ин бахш ягон қолаби тайёр ҳаст.
bool hasTemplates(int section) =>
    planTemplates.containsKey(section) || docTemplates.containsKey(section);
