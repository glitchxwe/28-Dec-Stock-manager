import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/id_generator.dart';
import '../providers/stockflow_provider.dart';
import '../services/backup_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  String _previewId = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_updatePreview);
  }

  void _updatePreview() {
    final text = _emailController.text;
    setState(() {
      _previewId = IdGenerator.isValidEmail(text) ? IdGenerator.fromEmail(text) : '';
      _error = null;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final err = await ref.read(stockFlowProvider.notifier).signInWithEmail(
          _emailController.text,
          displayName: _nameController.text,
        );
    if (err != null && mounted) {
      setState(() => _error = err);
    }
  }

  Future<void> _importInvite() async {
    final raw = await BackupService.pickJsonFileContent();
    if (raw == null) return;
    final err = await ref.read(stockFlowProvider.notifier).importStaffInviteJson(raw);
    if (err != null && mounted) {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockFlowProvider);
    final isFirstRun = state.users.isEmpty && !state.settings.isStaffLockedDevice;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.inventory_2_rounded, size: 44, color: Color(0xFF1E3A8A)),
                      const SizedBox(height: 12),
                      Text(
                        'StockFlow',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isFirstRun
                            ? 'First-run setup: your email becomes the Owner account.'
                            : '100% Offline-First • Email-Only Login',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.blueGrey,
                            ),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'owner@shop.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      if (isFirstRun) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Display Name (optional)',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                      ],
                      if (_previewId.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Deterministic 16-Digit User ID',
                                style: TextStyle(fontSize: 11, color: Color(0xFF1E40AF)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                IdGenerator.formatForDisplay(_previewId),
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E3A8A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _signIn,
                        icon: const Icon(Icons.login),
                        label: Text(isFirstRun ? 'Create Owner Profile' : 'Sign In Locally'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _importInvite,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Import Staff Invite (.json)'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
