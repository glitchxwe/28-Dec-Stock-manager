import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../providers/stockflow_provider.dart';
import '../services/format_utils.dart';

class StockAdjustmentSheet extends ConsumerStatefulWidget {
  final Product product;
  final MovementType initialType;

  const StockAdjustmentSheet({
    super.key,
    required this.product,
    this.initialType = MovementType.stockIn,
  });

  static Future<void> show(
    BuildContext context,
    Product product, {
    MovementType initialType = MovementType.stockIn,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StockAdjustmentSheet(
        product: product,
        initialType: initialType,
      ),
    );
  }

  @override
  ConsumerState<StockAdjustmentSheet> createState() => _StockAdjustmentSheetState();
}

class _StockAdjustmentSheetState extends ConsumerState<StockAdjustmentSheet> {
  late MovementType _type;
  final _qtyController = TextEditingController(text: '1');
  final _noteController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = double.tryParse(_qtyController.text.trim());
    if (parsed == null || parsed == 0) {
      setState(() => _error = 'Enter a valid non-zero quantity.');
      return;
    }

    final error = await ref.read(stockFlowProvider.notifier).recordStockMovement(
          product: widget.product,
          type: _type,
          quantity: parsed,
          note: _noteController.text,
        );

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stock ${_type.label} recorded for ${widget.product.name}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final state = ref.watch(stockFlowProvider);
    final activeId = state.activeUser?.userId ?? '';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.product.name,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'SKU: ${widget.product.sku}  •  Current: ${FormatUtils.qty(widget.product.currentStock)} ${widget.product.unit}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SegmentedButton<MovementType>(
            segments: const [
              ButtonSegment(value: MovementType.stockIn, label: Text('Stock In')),
              ButtonSegment(value: MovementType.stockOut, label: Text('Stock Out')),
              ButtonSegment(value: MovementType.auditAdjustment, label: Text('Adjust')),
            ],
            selected: {_type},
            onSelectionChanged: (selection) => setState(() {
              _type = selection.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _qtyController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: InputDecoration(
              labelText: _type == MovementType.auditAdjustment
                  ? 'Delta Quantity (+/- ${widget.product.unit})'
                  : 'Quantity (${widget.product.unit})',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Reason / Note (optional)',
              hintText: 'Purchase, sale, damage, count...',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Tagged to ID: $activeId',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.blueGrey),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _submit,
            child: Text('Save ${_type.label} Movement'),
          ),
        ],
      ),
    );
  }
}
