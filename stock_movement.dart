enum MovementType { stockIn, stockOut, auditAdjustment }

extension MovementTypeX on MovementType {
  String get label {
    switch (this) {
      case MovementType.stockIn:
        return 'IN';
      case MovementType.stockOut:
        return 'OUT';
      case MovementType.auditAdjustment:
        return 'ADJUSTMENT';
    }
  }

  static MovementType fromString(String value) {
    switch (value) {
      case 'stockIn':
      case 'IN':
        return MovementType.stockIn;
      case 'stockOut':
      case 'OUT':
        return MovementType.stockOut;
      default:
        return MovementType.auditAdjustment;
    }
  }
}

class StockMovement {
  final String id; // UUID
  final String productId;
  final String productNameSnapshot;
  final String skuSnapshot;
  final MovementType type;
  final double quantityDelta; // Signed delta (+ for IN, - for OUT, +/- for adjustment)
  final String performedByUserId; // 16-digit ID
  final String performedByEmail;
  final String? note;
  final DateTime timestamp;

  const StockMovement({
    required this.id,
    required this.productId,
    required this.productNameSnapshot,
    required this.skuSnapshot,
    required this.type,
    required this.quantityDelta,
    required this.performedByUserId,
    required this.performedByEmail,
    this.note,
    required this.timestamp,
  });

  double get absoluteQuantity => quantityDelta.abs();

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productNameSnapshot': productNameSnapshot,
        'skuSnapshot': skuSnapshot,
        'type': type.name,
        'quantityDelta': quantityDelta,
        'performedByUserId': performedByUserId,
        'performedByEmail': performedByEmail,
        'note': note,
        'timestamp': timestamp.toIso8601String(),
      };

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantityDelta'] as num?)?.toDouble() ??
        (json['quantity'] as num?)?.toDouble() ??
        0.0;
    return StockMovement(
      id: json['id'] as String,
      productId: json['productId'] as String,
      productNameSnapshot: (json['productNameSnapshot'] as String?) ?? '',
      skuSnapshot: (json['skuSnapshot'] as String?) ?? '',
      type: MovementTypeX.fromString((json['type'] as String?) ?? 'auditAdjustment'),
      quantityDelta: qty,
      performedByUserId: (json['performedByUserId'] as String?) ?? '',
      performedByEmail: (json['performedByEmail'] as String?) ?? '',
      note: json['note'] as String?,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
