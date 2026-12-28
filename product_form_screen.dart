import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../providers/stockflow_provider.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? existing;
  final String? initialSku;

  const ProductFormScreen({super.key, this.existing, this.initialSku});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final TextEditingController _category;
  late final TextEditingController _unit;
  late final TextEditingController _stock;
  late final TextEditingController _minAlert;
  late final TextEditingController _cost;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _sku = TextEditingController(text: e?.sku ?? widget.initialSku ?? '');
    _category = TextEditingController(text: e?.category ?? 'General');
    _unit = TextEditingController(text: e?.unit ?? 'pcs');
    _stock = TextEditingController(text: (e?.currentStock ?? 0).toString());
    _minAlert = TextEditingController(text: (e?.minStockAlert ?? 5).toString());
    _cost = TextEditingController(text: (e?.costPrice ?? 0).toString());
    _price = TextEditingController(text: (e?.sellingPrice ?? 0).toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _sku.dispose();
    _category.dispose();
    _unit.dispose();
    _stock.dispose();
    _minAlert.dispose();
    _cost.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final isNew = widget.existing == null;
    final product = Product(
      id: widget.existing?.id ?? const Uuid().v4(),
      sku: _sku.text.trim(),
      name: _name.text.trim(),
      category: _category.text.trim().isEmpty ? 'General' : _category.text.trim(),
      unit: _unit.text.trim().isEmpty ? 'pcs' : _unit.text.trim(),
      currentStock: double.tryParse(_stock.text.trim()) ?? 0,
      minStockAlert: double.tryParse(_minAlert.text.trim()) ?? 0,
      costPrice: double.tryParse(_cost.text.trim()) ?? 0,
      sellingPrice: double.tryParse(_price.text.trim()) ?? 0,
      updatedAt: DateTime.now(),
    );

    final err = await ref.read(stockFlowProvider.notifier).upsertProduct(product, isNew: isNew);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Add Product' : 'Edit Product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Product Name *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sku,
              decoration: const InputDecoration(labelText: 'SKU / Barcode *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _category,
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: 'Unit (pcs, kg, box)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    enabled: isNew,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: isNew ? 'Opening Stock' : 'Stock (use Ledger)',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minAlert,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Low-Stock Alert'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cost,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Purchase Cost (Owner)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Selling Price'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FilledButton(onPressed: _save, child: const Text('Save Product')),
          ],
        ),
      ),
    );
  }
}
