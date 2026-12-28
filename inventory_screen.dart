import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/rbac.dart';
import '../models/stock_movement.dart';
import '../providers/stockflow_provider.dart';
import '../services/format_utils.dart';
import '../widgets/stock_adjustment_sheet.dart';
import 'product_form_screen.dart';
import 'scanner_screen.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _query = '';
  bool _lowStockOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockFlowProvider);
    final user = state.activeUser;
    final canManage = Rbac.canManageProducts(user);
    final canSeeCost = Rbac.canViewCostAndProfit(user);
    final sym = state.settings.currencySymbol;

    final filtered = state.products.where((p) {
      if (_lowStockOnly && !p.isLowStock) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Scan Barcode',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScannerScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProductFormScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Product'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search name, SKU, category...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Low'),
                  selected: _lowStockOnly,
                  onSelected: (v) => setState(() => _lowStockOnly = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No products found.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: p.isNegativeStock
                                          ? Colors.red.shade50
                                          : p.isLowStock
                                              ? Colors.amber.shade50
                                              : Colors.teal.shade50,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${FormatUtils.qty(p.currentStock)} ${p.unit}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: p.isNegativeStock
                                            ? Colors.red.shade800
                                            : p.isLowStock
                                                ? Colors.amber.shade900
                                                : Colors.teal.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'SKU: ${p.sku}  •  ${p.category}  •  Sell: ${FormatUtils.currency(p.sellingPrice, symbol: sym)}',
                                style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                              ),
                              if (canSeeCost) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Cost: ${FormatUtils.currency(p.costPrice, symbol: sym)}  •  Margin: ${p.marginPercent.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF1E3A8A),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(Icons.add_circle_outline, size: 16),
                                    label: const Text('Stock In'),
                                    onPressed: () => StockAdjustmentSheet.show(
                                      context,
                                      p,
                                      initialType: MovementType.stockIn,
                                    ),
                                  ),
                                  ActionChip(
                                    avatar: const Icon(Icons.remove_circle_outline, size: 16),
                                    label: const Text('Stock Out'),
                                    onPressed: () => StockAdjustmentSheet.show(
                                      context,
                                      p,
                                      initialType: MovementType.stockOut,
                                    ),
                                  ),
                                  if (canManage)
                                    ActionChip(
                                      avatar: const Icon(Icons.edit_outlined, size: 16),
                                      label: const Text('Edit'),
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ProductFormScreen(existing: p),
                                        ),
                                      ),
                                    ),
                                  if (Rbac.canDeleteProducts(user))
                                    ActionChip(
                                      avatar: const Icon(Icons.delete_outline,
                                          size: 16, color: Colors.red),
                                      label: const Text('Delete',
                                          style: TextStyle(color: Colors.red)),
                                      onPressed: () => ref
                                          .read(stockFlowProvider.notifier)
                                          .deleteProduct(p.id),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
