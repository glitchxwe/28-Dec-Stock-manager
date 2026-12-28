import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/id_generator.dart';
import '../core/rbac.dart';
import '../models/user_profile.dart';
import '../providers/stockflow_provider.dart';
import '../services/backup_service.dart';
import '../widgets/profile_switch_dialog.dart';

class TeamSettingsScreen extends ConsumerWidget {
  const TeamSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stockFlowProvider);
    final user = state.activeUser!;
    final isOwner = state.isOwner;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Team & Settings', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(stockFlowProvider.notifier).signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(isOwner ? Icons.admin_panel_settings : Icons.badge_outlined),
              ),
              title: Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${user.email}\n${user.role.name.toUpperCase()} • ${IdGenerator.formatForDisplay(user.userId)}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),
          Text('Team Roster & Quick Switch',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...state.users.map(
            (u) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${u.displayName} (${u.role.name.toUpperCase()})'),
                subtitle: Text('${u.email}\nID: ${IdGenerator.formatForDisplay(u.userId)}'),
                isThreeLine: true,
                trailing: u.userId == user.userId
                    ? const Chip(label: Text('Active'))
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isOwner)
                            IconButton(
                              tooltip: 'Share Staff Invite QR',
                              icon: const Icon(Icons.qr_code_2),
                              onPressed: () => _showStaffInviteQr(context, ref, u),
                            ),
                          TextButton(
                            onPressed: () => ProfileSwitchDialog.show(context, u),
                            child: const Text('Switch'),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (Rbac.canManageTeam(user)) ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => _showAddStaffDialog(context, ref),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add Staff Member'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _showPinDialog(context, ref),
              icon: const Icon(Icons.pin_outlined),
              label: Text(user.hasPin ? 'Update / Clear Owner PIN' : 'Set 4-Digit Owner PIN'),
            ),
            const SizedBox(height: 14),
            Card(
              child: SwitchListTile(
                title: const Text('Allow Negative Stock'),
                subtitle: const Text('If off, Stock Out below 0 is blocked.'),
                value: state.settings.allowNegativeStock,
                onChanged: (v) => ref
                    .read(stockFlowProvider.notifier)
                    .updateStoreSettings(allowNegativeStock: v),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text('Offline Backup & Shift Sync',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (isOwner) ...[
            FilledButton.icon(
              onPressed: () async {
                final json = BackupService.buildFullBackupJson(
                  settings: state.settings,
                  users: state.users,
                  products: state.products,
                  movements: state.movements,
                );
                await BackupService.shareTextFile(
                  filename: 'stockflow_backup_${DateTime.now().millisecondsSinceEpoch}.json',
                  content: json,
                  subject: 'StockFlow Full Backup JSON',
                );
              },
              icon: const Icon(Icons.download_outlined),
              label: const Text('Export Full Backup (JSON)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final csv = BackupService.buildProductsCsv(state.products, includeCost: true);
                await BackupService.shareTextFile(
                  filename: 'stockflow_products_${DateTime.now().millisecondsSinceEpoch}.csv',
                  content: csv,
                  subject: 'StockFlow Product Catalog CSV',
                );
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Export Products (CSV)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final raw = await BackupService.pickJsonFileContent();
                if (raw == null) return;
                final err = await ref.read(stockFlowProvider.notifier).restoreFullBackupJson(raw);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err ?? 'Full backup restored.')),
                  );
                }
              },
              icon: const Icon(Icons.restore),
              label: const Text('Restore Full Backup (JSON)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final raw = await BackupService.pickJsonFileContent();
                if (raw == null) return;
                final (count, err) =
                    await ref.read(stockFlowProvider.notifier).mergeShiftLogJson(raw);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(err ?? 'Merged $count new movement(s) from Shift Log.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.sync),
              label: const Text('Merge Staff Shift Log (JSON)'),
            ),
          ] else ...[
            FilledButton.icon(
              onPressed: () async {
                final json = BackupService.buildShiftLogJson(
                  settings: state.settings,
                  staffUser: user,
                  movements: state.movements,
                );
                await BackupService.shareTextFile(
                  filename: 'shift_log_${user.userId}.json',
                  content: json,
                  subject: 'StockFlow Staff Shift Log',
                );
              },
              icon: const Icon(Icons.upload_file),
              label: const Text('Export My Shift Log (JSON)'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showAddStaffDialog(BuildContext context, WidgetRef ref) async {
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Staff Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Staff Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Display Name'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final err = await ref
                  .read(stockFlowProvider.notifier)
                  .addStaffMember(emailCtrl.text, nameCtrl.text);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? 'Staff member added.')),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPinDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Owner 4-Digit PIN'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: '4 digits (leave blank to clear)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final err = await ref.read(stockFlowProvider.notifier).setOwnerPin(ctrl.text);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? 'Owner PIN updated.')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showStaffInviteQr(
    BuildContext context,
    WidgetRef ref,
    UserProfile staff,
  ) async {
    final state = ref.read(stockFlowProvider);
    final payload = BackupService.buildStaffInviteJson(
      settings: state.settings,
      staffEmail: staff.email,
      staffName: staff.displayName,
      staffUserId: staff.userId,
      products: state.products,
    );

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Invite ${staff.displayName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 220,
                height: 220,
                child: payload.length < 2200
                    ? QrImageView(data: payload, version: QrVersions.auto)
                    : const Center(
                        child: Text(
                          'Catalog is large for a single QR code.\nUse Share Invite JSON below.',
                          textAlign: TextAlign.center,
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                'ID: ${IdGenerator.formatForDisplay(staff.userId)}',
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          FilledButton.icon(
            onPressed: () => BackupService.shareTextFile(
              filename: 'stockflow_invite_${staff.userId}.json',
              content: payload,
              subject: 'StockFlow Staff Invite',
            ),
            icon: const Icon(Icons.share),
            label: const Text('Share .json'),
          ),
        ],
      ),
    );
  }
}
