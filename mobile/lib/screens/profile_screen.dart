import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0x337C4DFF),
                    child: Text(
                      (user?.username.isNotEmpty == true ? user!.username[0] : '?').toUpperCase(),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(user?.username ?? '—',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(user?.email ?? '', style: const TextStyle(color: Colors.white54)),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: Icon(
                      state.isAdmin ? Icons.admin_panel_settings : Icons.school,
                      size: 16,
                    ),
                    label: Text(state.isAdmin ? 'Administrateur' : 'Étudiant'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_outlined),
              title: const Text('Leçons terminées'),
              trailing: Text('${state.completedLessons.length}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sync_outlined),
              title: const Text('Synchronisation'),
              subtitle: Text(state.lastSync == null
                  ? 'Jamais synchronisé'
                  : 'Dernière synchro : ${state.lastSync!.toLocal()}'),
              trailing: state.store.pendingCount > 0
                  ? Badge(label: Text('${state.store.pendingCount}'))
                  : const Icon(Icons.check, color: Color(0xFF00E5B0)),
              onTap: () => state.refresh(),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Se déconnecter'),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Déconnexion'),
                    content: const Text('Tes cours téléchargés resteront sur l\'appareil.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
                      FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Déconnexion')),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  await context.read<AppState>().logout();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
