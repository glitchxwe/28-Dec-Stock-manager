import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/app_theme.dart';
import 'providers/stockflow_provider.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/local_db_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = LocalDbService();
  await db.init();

  runApp(
    ProviderScope(
      overrides: [
        localDbProvider.overrideWithValue(db),
      ],
      child: const StockFlowApp(),
    ),
  );
}

class StockFlowApp extends ConsumerWidget {
  const StockFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(stockFlowProvider.select((s) => s.isAuthenticated));

    return MaterialApp(
      title: 'StockFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: isAuthenticated ? const HomeShell() : const LoginScreen(),
    );
  }
}
