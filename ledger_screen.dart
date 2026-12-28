import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/id_generator.dart';
import '../core/rbac.dart';
import '../models/stock_movement.dart';
import '../providers/stockflow_provider.dart';
import '../services/format_utils.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  MovementType? _filter;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockFlowProvider);
    final list = _filter == null
        ? state.movements
        : state.movements.where((m) => m.type == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Ledger', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (Rbac.canClearHistory(state.activeUser))
            IconButton(
              tooltip: 'Clear History (Owner)',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Clear Ledger History?'),
                    content: const Text('This removes audit entries on this device.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Clear')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(stockFlowProvider.notifier).clearLedgerHistory();
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                ...MovementType.values.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(t.label),
                      selected: _filter == t,
                      onSelected: (_) => setState(() => _filter = t),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No ledger movements recorded yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final m = list[i];
                      final positive = m.quantityDelta >= 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                positive ? Colors.teal.shade50 : Colors.red.shade50,
                            child: Icon(
                              positive ? Icons.arrow_downward : Icons.arrow_upward,
                              color: positive ? Colors.teal.shade800 : Colors.red.shade800,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            m.productNameSnapshot.isEmpty
                                ? 'Product'
                                : m.productNameSnapshot,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${m.type.label} • ${FormatUtils.shortDate(m.timestamp)}\n'
                            'By: ${m.performedByEmail} (${IdGenerator.formatForDisplay(m.performedByUserId)})'
                            '${m.note != null ? "\nNote: ${m.note}" : ""}',
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            '${positive ? "+" : ""}${FormatUtils.qty(m.quantityDelta)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: positive ? Colors.teal.shade800 : Colors.red.shade800,
                            ),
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
