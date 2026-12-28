import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/id_generator.dart';
import '../core/rbac.dart';
import '../models/app_settings.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../models/user_profile.dart';
import '../services/local_db_service.dart';

final localDbProvider = Provider<LocalDbService>((ref) {
  throw UnimplementedError('localDbProvider must be overridden in main()');
});

class StockFlowState {
  final List<UserProfile> users;
  final List<Product> products;
  final List<StockMovement> movements;
  final AppSettings settings;
  final UserProfile? activeUser;

  const StockFlowState({
    required this.users,
    required this.products,
    required this.movements,
    required this.settings,
    required this.activeUser,
  });

  bool get isAuthenticated => activeUser != null;
  bool get isOwner => activeUser?.isOwner ?? false;
  int get totalSkus => products.length;
  List<Product> get lowStockProducts => products.where((p) => p.isLowStock).toList();
  double get totalInventoryValuation =>
      products.fold(0.0, (sum, p) => sum + (p.currentStock * p.costPrice));

  int get todaysMovementsCount {
    final now = DateTime.now();
    return movements.where((m) {
      return m.timestamp.year == now.year &&
          m.timestamp.month == now.month &&
          m.timestamp.day == now.day;
    }).length;
  }

  List<String> get categories {
    final set = products.map((p) => p.category.trim()).where((c) => c.isNotEmpty).toSet();
    final list = set.toList()..sort();
    return list;
  }

  UserProfile? get ownerProfile {
    for (final u in users) {
      if (u.isOwner) return u;
    }
    return null;
  }

  StockFlowState copyWith({
    List<UserProfile>? users,
    List<Product>? products,
    List<StockMovement>? movements,
    AppSettings? settings,
    UserProfile? activeUser,
    bool clearActiveUser = false,
  }) {
    return StockFlowState(
      users: users ?? this.users,
      products: products ?? this.products,
      movements: movements ?? this.movements,
      settings: settings ?? this.settings,
      activeUser: clearActiveUser ? null : (activeUser ?? this.activeUser),
    );
  }
}

class StockFlowNotifier extends StateNotifier<StockFlowState> {
  final LocalDbService _db;
  final _uuid = const Uuid();

  StockFlowNotifier(this._db) : super(_loadInitial(_db));

  static StockFlowState _loadInitial(LocalDbService db) {
    final users = db.getUsers();
    final products = db.getProducts();
    final movements = db.getMovements();
    final settings = db.getSettings();
    UserProfile? active;
    if (settings.activeUserId != null) {
      for (final u in users) {
        if (u.userId == settings.activeUserId) {
          active = u;
          break;
        }
      }
    }
    return StockFlowState(
      users: users,
      products: products,
      movements: movements,
      settings: settings,
      activeUser: active,
    );
  }

  // ---- Authentication & Onboarding ----
  Future<String?> signInWithEmail(String rawEmail, {String displayName = ''}) async {
    if (!IdGenerator.isValidEmail(rawEmail)) {
      return 'Please enter a valid email address.';
    }
    final email = IdGenerator.normalizeEmail(rawEmail);
    final userId = IdGenerator.fromEmail(email);

    UserProfile? existing;
    for (final u in state.users) {
      if (u.userId == userId || u.email == email) {
        existing = u;
        break;
      }
    }

    if (existing != null) {
      if (existing.isOwner && state.settings.isStaffLockedDevice) {
        return 'This device is locked to Staff mode.';
      }
      final updatedSettings = state.settings.copyWith(activeUserId: existing.userId);
      await _db.saveSettings(updatedSettings);
      state = state.copyWith(activeUser: existing, settings: updatedSettings);
      return null;
    }

    // First user on a fresh device automatically becomes Owner
    if (state.users.isEmpty && !state.settings.isStaffLockedDevice) {
      final owner = UserProfile(
        userId: userId,
        email: email,
        displayName: displayName.trim().isEmpty ? email.split('@').first : displayName.trim(),
        role: UserRole.owner,
        createdAt: DateTime.now(),
      );
      await _db.saveUser(owner);
      final updatedSettings = state.settings.copyWith(activeUserId: owner.userId);
      await _db.saveSettings(updatedSettings);
      state = state.copyWith(
        users: _db.getUsers(),
        activeUser: owner,
        settings: updatedSettings,
      );
      return null;
    }

    return 'Email not registered. Ask the Owner to add your email or scan a Staff Invite QR.';
  }

  Future<void> signOut() async {
    final updatedSettings = state.settings.copyWith(clearActiveUser: true);
    await _db.saveSettings(updatedSettings);
    state = state.copyWith(clearActiveUser: true, settings: updatedSettings);
  }

  Future<String?> switchProfile(UserProfile target, {String? ownerPin}) async {
    if (target.isOwner && state.settings.isStaffLockedDevice) {
      return 'Owner login is disabled on this Staff-locked device.';
    }
    if (target.isOwner && !state.isOwner && target.hasPin) {
      if (ownerPin == null || ownerPin.trim().isEmpty) {
        return 'Enter the 4-digit Owner PIN to switch.';
      }
      final hash = IdGenerator.hashPin(ownerPin, target.userId);
      if (hash != target.ownerPinHash) {
        return 'Incorrect Owner PIN.';
      }
    }
    final updatedSettings = state.settings.copyWith(activeUserId: target.userId);
    await _db.saveSettings(updatedSettings);
    state = state.copyWith(activeUser: target, settings: updatedSettings);
    return null;
  }

  // ---- Team & Settings (Owner Only) ----
  Future<String?> addStaffMember(String rawEmail, String displayName) async {
    if (!Rbac.canManageTeam(state.activeUser)) {
      return 'Only the Owner can add staff members.';
    }
    if (!IdGenerator.isValidEmail(rawEmail)) {
      return 'Enter a valid email address.';
    }
    final email = IdGenerator.normalizeEmail(rawEmail);
    final userId = IdGenerator.fromEmail(email);
    if (state.users.any((u) => u.userId == userId)) {
      return 'This email is already in your team roster.';
    }
    final staff = UserProfile(
      userId: userId,
      email: email,
      displayName: displayName.trim().isEmpty ? email.split('@').first : displayName.trim(),
      role: UserRole.staff,
      createdAt: DateTime.now(),
    );
    await _db.saveUser(staff);
    state = state.copyWith(users: _db.getUsers());
    return null;
  }

  Future<String?> toggleUserRole(UserProfile target) async {
    if (!Rbac.canManageTeam(state.activeUser)) return 'Permission denied.';
    if (target.userId == state.activeUser?.userId) {
      return 'You cannot downgrade your own active Owner account.';
    }
    final updated = target.copyWith(
      role: target.isOwner ? UserRole.staff : UserRole.owner,
    );
    await _db.saveUser(updated);
    state = state.copyWith(users: _db.getUsers());
    return null;
  }

  Future<String?> removeTeamMember(UserProfile target) async {
    if (!Rbac.canManageTeam(state.activeUser)) return 'Permission denied.';
    if (target.userId == state.activeUser?.userId) {
      return 'You cannot remove your own active account.';
    }
    await _db.deleteUser(target.userId);
    state = state.copyWith(users: _db.getUsers());
    return null;
  }

  Future<String?> setOwnerPin(String pin) async {
    if (!state.isOwner || state.activeUser == null) return 'Owner only.';
    final clean = pin.trim();
    if (clean.isEmpty) {
      final updated = state.activeUser!.copyWith(clearPin: true);
      await _db.saveUser(updated);
      state = state.copyWith(users: _db.getUsers(), activeUser: updated);
      return null;
    }
    if (clean.length != 4 || int.tryParse(clean) == null) {
      return 'PIN must be exactly 4 digits.';
    }
    final hash = IdGenerator.hashPin(clean, state.activeUser!.userId);
    final updated = state.activeUser!.copyWith(ownerPinHash: hash);
    await _db.saveUser(updated);
    state = state.copyWith(users: _db.getUsers(), activeUser: updated);
    return null;
  }

  Future<void> updateStoreSettings({
    String? storeName,
    String? currencySymbol,
    bool? allowNegativeStock,
  }) async {
    if (!state.isOwner) return;
    final updated = state.settings.copyWith(
      storeName: storeName,
      currencySymbol: currencySymbol,
      allowNegativeStock: allowNegativeStock,
    );
    await _db.saveSettings(updated);
    state = state.copyWith(settings: updated);
  }

  // ---- Products (Owner CRUD) ----
  Future<String?> upsertProduct(Product product, {bool isNew = false}) async {
    if (!Rbac.canManageProducts(state.activeUser)) {
      return 'Only the Owner can create or edit products.';
    }
    await _db.saveProduct(product);
    if (isNew && product.currentStock != 0) {
      final user = state.activeUser!;
      final movement = StockMovement(
        id: _uuid.v4(),
        productId: product.id,
        productNameSnapshot: product.name,
        skuSnapshot: product.sku,
        type: MovementType.auditAdjustment,
        quantityDelta: product.currentStock,
        performedByUserId: user.userId,
        performedByEmail: user.email,
        note: 'Opening stock',
        timestamp: DateTime.now(),
      );
      await _db.appendMovement(movement);
    }
    state = state.copyWith(
      products: _db.getProducts(),
      movements: _db.getMovements(),
    );
    return null;
  }

  Future<String?> deleteProduct(String productId) async {
    if (!Rbac.canDeleteProducts(state.activeUser)) {
      return 'Only the Owner can delete products.';
    }
    await _db.deleteProduct(productId);
    state = state.copyWith(products: _db.getProducts());
    return null;
  }

  // ---- Immutable Stock Movements (Owner + Staff) ----
  Future<String?> recordStockMovement({
    required Product product,
    required MovementType type,
    required double quantity,
    String? note,
  }) async {
    final user = state.activeUser;
    if (user == null) return 'Please sign in first.';
    if (quantity == 0) return 'Quantity cannot be zero.';

    double delta;
    if (type == MovementType.stockIn) {
      delta = quantity.abs();
    } else if (type == MovementType.stockOut) {
      delta = -quantity.abs();
    } else {
      delta = quantity;
    }

    final nextStock = product.currentStock + delta;
    if (nextStock < 0 && !state.settings.allowNegativeStock) {
      return 'Blocked: Negative stock is disabled by the Owner.';
    }

    final updatedProduct = product.copyWith(
      currentStock: nextStock,
      updatedAt: DateTime.now(),
    );
    final movement = StockMovement(
      id: _uuid.v4(),
      productId: product.id,
      productNameSnapshot: product.name,
      skuSnapshot: product.sku,
      type: type,
      quantityDelta: delta,
      performedByUserId: user.userId,
      performedByEmail: user.email,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      timestamp: DateTime.now(),
    );

    await _db.saveProduct(updatedProduct);
    await _db.appendMovement(movement);
    state = state.copyWith(
      products: _db.getProducts(),
      movements: _db.getMovements(),
    );
    return null;
  }

  Future<String?> clearLedgerHistory() async {
    if (!Rbac.canClearHistory(state.activeUser)) {
      return 'Only the Owner can clear ledger history.';
    }
    await _db.clearMovements();
    state = state.copyWith(movements: []);
    return null;
  }

  // ---- Offline Import / Staff Invite / Shift Log Merge ----
  Future<String?> importStaffInviteJson(String rawJson) async {
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      if (map['schema'] != 'stockflow_staff_invite_v1') {
        return 'Invalid Staff Invite file format.';
      }
      final staffMap = map['staff'] as Map<String, dynamic>;
      final staff = UserProfile(
        userId: staffMap['userId'] as String,
        email: IdGenerator.normalizeEmail(staffMap['email'] as String),
        displayName: (staffMap['displayName'] as String?) ?? 'Staff',
        role: UserRole.staff,
        createdAt: DateTime.now(),
      );
      final products = (map['products'] as List<dynamic>? ?? [])
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
      final settings = AppSettings(
        storeId: (map['storeId'] as String?) ?? 'imported-store',
        storeName: (map['storeName'] as String?) ?? 'Store',
        currencySymbol: (map['currencySymbol'] as String?) ?? '₹',
        allowNegativeStock: (map['allowNegativeStock'] as bool?) ?? false,
        isStaffLockedDevice: true,
        activeUserId: staff.userId,
      );

      await _db.replaceAll(
        users: [staff],
        products: products,
        movements: [],
        settings: settings,
      );
      state = StockFlowState(
        users: _db.getUsers(),
        products: _db.getProducts(),
        movements: _db.getMovements(),
        settings: settings,
        activeUser: staff,
      );
      return null;
    } catch (e) {
      return 'Could not parse Staff Invite: $e';
    }
  }

  Future<String?> restoreFullBackupJson(String rawJson) async {
    if (!Rbac.canImportFullBackup(state.activeUser)) {
      return 'Only the Owner can restore full backups.';
    }
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      if (map['schema'] != 'stockflow_backup_v1') {
        return 'Invalid StockFlow backup file.';
      }
      final users = (map['users'] as List<dynamic>)
          .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      final products = (map['products'] as List<dynamic>)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
      final movements = (map['movements'] as List<dynamic>)
          .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
          .toList();
      final settings = AppSettings.fromJson(map['settings'] as Map<String, dynamic>)
          .copyWith(activeUserId: state.activeUser!.userId);

      await _db.replaceAll(
        users: users,
        products: products,
        movements: movements,
        settings: settings,
      );
      state = _loadInitial(_db);
      return null;
    } catch (e) {
      return 'Backup restore failed: $e';
    }
  }

  Future<(int merged, String? error)> mergeShiftLogJson(String rawJson) async {
    if (!state.isOwner) return (0, 'Only the Owner can merge Staff Shift Logs.');
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      if (map['schema'] != 'stockflow_shift_log_v1') {
        return (0, 'Invalid Shift Log format.');
      }
      final incoming = (map['movements'] as List<dynamic>? ?? [])
          .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
          .toList();

      final existingIds = state.movements.map((m) => m.id).toSet();
      final productById = {for (final p in state.products) p.id: p};
      int merged = 0;

      for (final m in incoming) {
        if (existingIds.contains(m.id)) continue;
        await _db.appendMovement(m);
        final prod = productById[m.productId];
        if (prod != null) {
          final updated = prod.copyWith(
            currentStock: prod.currentStock + m.quantityDelta,
            updatedAt: DateTime.now(),
          );
          await _db.saveProduct(updated);
          productById[prod.id] = updated;
        }
        existingIds.add(m.id);
        merged++;
      }

      state = state.copyWith(
        products: _db.getProducts(),
        movements: _db.getMovements(),
      );
      return (merged, null);
    } catch (e) {
      return (0, 'Could not merge Shift Log: $e');
    }
  }

  Product? findBySku(String sku) {
    final normalized = sku.trim().toLowerCase();
    for (final p in state.products) {
      if (p.sku.trim().toLowerCase() == normalized) return p;
    }
    return null;
  }
}

final stockFlowProvider = StateNotifierProvider<StockFlowNotifier, StockFlowState>((ref) {
  final db = ref.watch(localDbProvider);
  return StockFlowNotifier(db);
});
