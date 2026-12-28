import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../core/rbac.dart';
import '../providers/stockflow_provider.dart';
import '../widgets/stock_adjustment_sheet.dart';
import 'product_form_screen.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final _manualController = TextEditingController();
  bool _handlingCode = false;

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _handleCode(String raw) async {
    final code = raw.trim();
    if (code.isEmpty || _handlingCode) return;
    _handlingCode = true;

    final product = ref.read(stockFlowProvider.notifier).findBySku(code);
    if (product != null) {
      await StockAdjustmentSheet.show(context, product);
    } else {
      final canCreate = Rbac.canManageProducts(ref.read(stockFlowProvider).activeUser);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No product found for SKU "$code".'),
            action: canCreate
                ? SnackBarAction(
                    label: 'Create',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductFormScreen(initialSku: code),
                      ),
                    ),
                  )
                : null,
          ),
        );
      }
    }

    await Future.delayed(const Duration(milliseconds: 600));
    _handlingCode = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Barcode / QR Scanner')),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              child: MobileScanner(
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    final val = barcode.rawValue;
                    if (val != null) {
                      _handleCode(val);
                      break;
                    }
                  }
                },
                errorBuilder: (_, __, ___) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Camera unavailable on this platform.\nUse manual SKU lookup below.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Manual SKU Lookup',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _manualController,
                    decoration: const InputDecoration(
                      labelText: 'Enter Barcode / SKU',
                      prefixIcon: Icon(Icons.qr_code),
                    ),
                    onSubmitted: _handleCode,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _handleCode(_manualController.text),
                    child: const Text('Find & Adjust Stock'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
