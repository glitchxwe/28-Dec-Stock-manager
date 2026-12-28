class Product {
  final String id; // UUID
  final String sku; // Barcode / SKU
  final String name;
  final String category;
  final String unit; // pcs, kg, box, L, etc.
  final double currentStock;
  final double minStockAlert;
  final double costPrice; // Owner-only visibility
  final double sellingPrice;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    this.unit = 'pcs',
    required this.currentStock,
    required this.minStockAlert,
    required this.costPrice,
    required this.sellingPrice,
    required this.updatedAt,
  });

  bool get isLowStock => currentStock <= minStockAlert;
  bool get isNegativeStock => currentStock < 0;
  double get profitPerUnit => sellingPrice - costPrice;
  double get marginPercent =>
      sellingPrice <= 0 ? 0 : ((sellingPrice - costPrice) / sellingPrice) * 100;

  Product copyWith({
    String? sku,
    String? name,
    String? category,
    String? unit,
    double? currentStock,
    double? minStockAlert,
    double? costPrice,
    double? sellingPrice,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      currentStock: currentStock ?? this.currentStock,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sku': sku,
        'name': name,
        'category': category,
        'unit': unit,
        'currentStock': currentStock,
        'minStockAlert': minStockAlert,
        'costPrice': costPrice,
        'sellingPrice': sellingPrice,
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Sanitized export for Staff Invite payloads (strips owner-only costPrice).
  Map<String, dynamic> toStaffSafeJson() => {
        'id': id,
        'sku': sku,
        'name': name,
        'category': category,
        'unit': unit,
        'currentStock': currentStock,
        'minStockAlert': minStockAlert,
        'costPrice': 0.0,
        'sellingPrice': sellingPrice,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      sku: (json['sku'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      unit: (json['unit'] as String?) ?? 'pcs',
      currentStock: (json['currentStock'] as num?)?.toDouble() ?? 0.0,
      minStockAlert: (json['minStockAlert'] as num?)?.toDouble() ?? 0.0,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0.0,
      sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0.0,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
