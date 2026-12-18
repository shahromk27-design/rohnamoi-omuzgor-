// lib/namuna/admin/admin_helpers_tab.dart
import 'package:flutter/material.dart';
import '../../ui/common.dart';
import '../../ui/dialogs.dart';
import 'admin_repo.dart';

/// Ҷадвали «Ёрдамчиён» (танҳо admin): таъин ва бекор кардани ёрдамчӣ.
class AdminHelpersTab extends StatefulWidget {
  const AdminHelpersTab({super.key});
  @override
  State<AdminHelpersTab> createState() => _AdminHelpersTabState();
}

class _AdminHelpersTabState extends State<AdminHelpersTab> {
  late Future<List<Helper>> helpers = AdminRepo.helpers();

  void reload() => setState(() => helpers = AdminRepo.helpers());

  Future<void> add() async {
    final name = await ask(
      context,
      'Ёрдамчии нав',
      'Номи корбар (username), масалан sharipov',
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    await runAction(context, () async {
      await AdminRepo.setRole(name, 'editor');
      if (mounted) message(context, '«${name.trim()}» акнун ёрдамчӣ аст.');
    });
    reload();
  }

  Future<void> remove(Helper h) async {
    final ok = await confirm(
      context,
      'Бекор кардани ёрдамчӣ',
      '«${h.fullName.isEmpty ? h.username : h.fullName}» дигар намунаҳоро идора карда наметавонад.',
    );
    if (!ok || !mounted) return;
    await runAction(context, () => AdminRepo.setRole(h.username, 'teacher'));
    reload();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Ёрдамчиён',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          FilledButton.icon(
            onPressed: add,
            icon: const Icon(Icons.person_add_alt_rounded),
            label: const Text('Ёрдамчии нав'),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        'Ёрдамчӣ категорияҳо ва намунаҳоро идора мекунад ва ҳуҷҷатҳои омӯзгоронро мебинад. '
        'Ёрдамчӣ дигаронро таъин карда наметавонад.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      FutureBuilder<List<Helper>>(
        future: helpers,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Рӯйхат бор нашуд.', textAlign: TextAlign.center),
            );
          }
          final list = snap.data;
          if (list == null) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (list.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Ҳоло ёрдамчӣ нест.', textAlign: TextAlign.center),
            );
          }
          return Column(
            children: [
              for (final h in list)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.support_agent_rounded),
                    ),
                    title: Text(h.fullName.isEmpty ? h.username : h.fullName),
                    subtitle: Text(
                      [
                        '@${h.username}',
                        if (h.school.isNotEmpty) h.school,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: 'Бекор кардан',
                      onPressed: () => remove(h),
                      icon: const Icon(Icons.person_remove_alt_1_rounded),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}
