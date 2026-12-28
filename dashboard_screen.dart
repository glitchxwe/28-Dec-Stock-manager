import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/id_generator.dart';
import '../core/rbac.dart';
import '../providers/stockflow_provider.dart';
import '../services/format_utils.dart';
import 'scanner_screen.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback onOpenInventory;

  const DashboardScreen({super.key, required this.onOpenInventory});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stockFlowProvider);
    final user = state.activeUser!;
    final canSeeValuation = Rbac.canViewValuation(user);
    final lowStock = state.lowStockProducts;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(state.settings.storeName, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(
              '${user.role.name.toUpperCase()} • ID ${IdGenerator.formatForDisplay(user.userId)}',
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Scan Barcode / QR',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ScannerScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 640 ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.45,
            children: [
              _StatCard(
                label: 'Total SKUs',
                value: state.totalSkus.toString(),
                icon: Icons.inventory_2_outlined,
                color: const Color(0xFF1E3A8A),
              ),
              _StatCard(
                label: 'Low Stock Alerts',
                value: lowStock.length.toString(),
                icon: Icons.warning_amber_rounded,
                color: lowStock.isEmpty ? const Color(0xFF0F766E) : const Color(0xFFD97706),
              ),
              _StatCard(
                label: "Today's Movements",
                value: state.todaysMovementsCount.toString(),
                icon: Icons.swap_horiz_rounded,
                color: const Color(0xFF0F766E),
              ),
              if (canSeeValuation)
                _StatCard(
                  label: 'Inventory Value',
                  value: FormatUtils.currency(
                    state.totalInventoryValuation,
                    symbol: state.settings.currencySymbol,
                  ),
                  icon: Icons.account_balance_wallet_outlined,
                  color: const Color(0xFF334155),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ScannerScreen()),
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan & Adjust'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenInventory,
                  icon: const Icon(Icons.list_alt),
                  label: const Text('View Inventory'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Low-Stock Alerts (${lowStock.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (lowStock.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('All products are above their reorder threshold.'),
              ),
            )
          else
            ...lowStock.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    p.isNegativeStock ? Icons.error_outline : Icons.warning_amber_rounded,
                    color: p.isNegativeStock ? Colors.red : const Color(0xFFD97706),
                  ),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('SKU: ${p.sku}  •  Reorder at ${FormatUtils.qty(p.minStockAlert)}'),
                  trailing: Text(
                    '${FormatUtils.qty(p.currentStock)} ${p.unit}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.isNegativeStock ? Colors.red : const Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
