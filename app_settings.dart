class AppSettings {
  final String storeId;
  final String storeName;
  final String currencySymbol;
  final bool allowNegativeStock;
  final bool isStaffLockedDevice;
  final String? activeUserId;

  const AppSettings({
    required this.storeId,
    required this.storeName,
    this.currencySymbol = '₹',
    this.allowNegativeStock = false,
    this.isStaffLockedDevice = false,
    this.activeUserId,
  });

  AppSettings copyWith({
    String? storeId,
    String? storeName,
    String? currencySymbol,
    bool? allowNegativeStock,
    bool? isStaffLockedDevice,
    String? activeUserId,
    bool clearActiveUser = false,
  }) {
    return AppSettings(
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      allowNegativeStock: allowNegativeStock ?? this.allowNegativeStock,
      isStaffLockedDevice: isStaffLockedDevice ?? this.isStaffLockedDevice,
      activeUserId: clearActiveUser ? null : (activeUserId ?? this.activeUserId),
    );
  }

  Map<String, dynamic> toJson() => {
        'storeId': storeId,
        'storeName': storeName,
        'currencySymbol': currencySymbol,
        'allowNegativeStock': allowNegativeStock,
        'isStaffLockedDevice': isStaffLockedDevice,
        'activeUserId': activeUserId,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      storeId: (json['storeId'] as String?) ?? 'default-store',
      storeName: (json['storeName'] as String?) ?? 'My Store',
      currencySymbol: (json['currencySymbol'] as String?) ?? '₹',
      allowNegativeStock: (json['allowNegativeStock'] as bool?) ?? false,
      isStaffLockedDevice: (json['isStaffLockedDevice'] as bool?) ?? false,
      activeUserId: json['activeUserId'] as String?,
    );
  }
}
