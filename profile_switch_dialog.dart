import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../providers/stockflow_provider.dart';

class ProfileSwitchDialog extends ConsumerStatefulWidget {
  final UserProfile target;

  const ProfileSwitchDialog({super.key, required this.target});

  static Future<void> show(BuildContext context, UserProfile target) {
    return showDialog(
      context: context,
      builder: (_) => ProfileSwitchDialog(target: target),
    );
  }

  @override
  ConsumerState<ProfileSwitchDialog> createState() => _ProfileSwitchDialogState();
}

class _ProfileSwitchDialogState extends ConsumerState<ProfileSwitchDialog> {
  final _pinController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final err = await ref.read(stockFlowProvider.notifier).switchProfile(
          widget.target,
          ownerPin: _pinController.text,
        );
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final requiresPin = widget.target.isOwner &&
        !ref.watch(stockFlowProvider).isOwner &&
        widget.target.hasPin;

    return AlertDialog(
      title: Text('Switch to ${widget.target.displayName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.target.email}\nRole: ${widget.target.role.name.toUpperCase()}'),
          const SizedBox(height: 8),
          Text(
            'ID: ${widget.target.userId}',
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
          if (requiresPin) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: '4-Digit Owner PIN',
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _confirm, child: const Text('Switch')),
      ],
    );
  }
}
