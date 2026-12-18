// lib/ui/templates_view.dart
import 'package:flutter/material.dart';
import '../content/template_catalog.dart';
import '../data.dart';
import '../namuna/namuna_view.dart';

/// Саҳифаи «Намунаҳо» дар менюи поён.
/// Ҳоло танҳо ҳуҷҷатҳои маъмурият нишон дода мешаванд (NamunaView);
/// onUse барои мувофиқат бо dashboard.dart монда шудааст.
class TemplatesView extends StatelessWidget {
  const TemplatesView({
    required this.sections,
    required this.onUse,
    required this.onOpenSection,
    super.key,
  });
  final List<Section> sections;
  final Future<void> Function(TemplateItem item) onUse;
  final Future<void> Function(int id) onOpenSection;

  @override
  Widget build(BuildContext context) =>
      NamunaView(sections: sections, onOpenSection: onOpenSection);
}
