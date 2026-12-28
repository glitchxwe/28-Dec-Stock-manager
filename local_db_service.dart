import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/app_settings.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../models/user_profile.dart';

/// 100% offline local persistence using Hive JSON boxes.
/// Works across Android, iOS, Web, Windows, macOS, and Linux
/// with zero build_runner code generation.
class LocalDbService {
  static const String _usersBoxName = 'stockflow_users';
  static const String _productsBoxName = 'stockflow_products';
  static const String _movementsBoxName = 'stockflow_movements';
  static const String _metaBoxName = 'stockflow_meta';
  static const String _settingsKey = 'app_settings';

  late final Box<String> _usersBox;
  late final Box<String> _productsBox;
  late final Box<String> _movementsBox;
  late final Box<String> _metaBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _usersBox = await Hive.openBox<String>(_usersBoxName);
    _productsBox = await Hive.openBox<String>(_productsBoxName);
    _movementsBox = await Hive.openBox<String>(_movementsBoxName);
    _metaBox = await Hive.openBox<String>(_metaBoxName);
  }

  // ---- Users ----
  List<UserProfile> getUsers() {
    final list = _usersBox.values
        .map((raw) => UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> saveUser(UserProfile user) async {
    await _usersBox.put(user.userId, jsonEncode(user.toJson()));
  }

  Future<void> deleteUser(String userId) async {
    await _usersBox.delete(userId);
  }

  // ---- Products ----
  List<Product> getProducts() {
    final list = _productsBox.values
        .map((raw) => Product.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> saveProduct(Product product) async {
    await _productsBox.put(product.id, jsonEncode(product.toJson()));
  }

  Future<void> deleteProduct(String productId) async {
    await _productsBox.delete(productId);
  }

  // ---- Immutable Stock Ledger ----
  List<StockMovement> getMovements() {
    final list = _movementsBox.values
        .map((raw) => StockMovement.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  Future<void> appendMovement(StockMovement movement) async {
    await _movementsBox.put(movement.id, jsonEncode(movement.toJson()));
  }

  Future<void> clearMovements() async {
    await _movementsBox.clear();
  }

  // ---- Settings ----
  AppSettings getSettings() {
    final raw = _metaBox.get(_settingsKey);
    if (raw == null) {
      final defaults = AppSettings(
        storeId: const Uuid().v4(),
        storeName: 'My Store',
      );
      _metaBox.put(_settingsKey, jsonEncode(defaults.toJson()));
      return defaults;
    }
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _metaBox.put(_settingsKey, jsonEncode(settings.toJson()));
  }

  // ---- Full Restore (Owner Only) ----
  Future<void> replaceAll({
    required List<UserProfile> users,
    required List<Product> products,
    required List<StockMovement> movements,
    required AppSettings settings,
  }) async {
    await _usersBox.clear();
    await _productsBox.clear();
    await _movementsBox.clear();
    for (final u in users) {
      await saveUser(u);
    }
    for (final p in products) {
      await saveProduct(p);
    }
    for (final m in movements) {
      await appendMovement(m);
    }
    await saveSettings(settings);
  }
}
