import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_settings.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../models/user_profile.dart';

class BackupService {
  BackupService._();

  static String buildFullBackupJson({
    required AppSettings settings,
    required List<UserProfile> users,
    required List<Product> products,
    required List<StockMovement> movements,
  }) {
    final payload = {
      'schema': 'stockflow_backup_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'users': users.map((u) => u.toJson()).toList(),
      'products': products.map((p) => p.toJson()).toList(),
      'movements': movements.map((m) => m.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String buildProductsCsv(List<Product> products, {required bool includeCost}) {
    final header = includeCost
        ? 'id,sku,name,category,unit,currentStock,minStockAlert,costPrice,sellingPrice,updatedAt'
        : 'id,sku,name,category,unit,currentStock,minStockAlert,sellingPrice,updatedAt';
    final rows = <String>[header];
    for (final p in products) {
      final base = [
        _csvEscape(p.id),
        _csvEscape(p.sku),
        _csvEscape(p.name),
        _csvEscape(p.category),
        _csvEscape(p.unit),
        p.currentStock.toString(),
        p.minStockAlert.toString(),
        if (includeCost) p.costPrice.toString(),
        p.sellingPrice.toString(),
        _csvEscape(p.updatedAt.toIso8601String()),
      ];
      rows.add(base.join(','));
    }
    return rows.join('\n');
  }

  static String buildStaffInviteJson({
    required AppSettings settings,
    required String staffEmail,
    required String staffName,
    required String staffUserId,
    required List<Product> products,
  }) {
    final payload = {
      'schema': 'stockflow_staff_invite_v1',
      'storeId': settings.storeId,
      'storeName': settings.storeName,
      'currencySymbol': settings.currencySymbol,
      'allowNegativeStock': settings.allowNegativeStock,
      'staff': {
        'userId': staffUserId,
        'email': staffEmail,
        'displayName': staffName,
        'role': 'staff',
      },
      'products': products.map((p) => p.toStaffSafeJson()).toList(),
      'generatedAt': DateTime.now().toIso8601String(),
    };
    return jsonEncode(payload);
  }

  static String buildShiftLogJson({
    required AppSettings settings,
    required UserProfile staffUser,
    required List<StockMovement> movements,
  }) {
    final myMovements = movements
        .where((m) => m.performedByUserId == staffUser.userId)
        .toList();
    final payload = {
      'schema': 'stockflow_shift_log_v1',
      'storeId': settings.storeId,
      'staffUserId': staffUser.userId,
      'staffEmail': staffUser.email,
      'exportedAt': DateTime.now().toIso8601String(),
      'movements': myMovements.map((m) => m.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Shares text content as a file on mobile/desktop or plain text share on web.
  static Future<void> shareTextFile({
    required String filename,
    required String content,
    required String subject,
  }) async {
    if (kIsWeb) {
      await Share.share(content, subject: subject);
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content, encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }

  /// Opens file picker to read a JSON file as string.
  static Future<String?> pickJsonFileContent() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    if (picked.bytes != null) {
      return utf8.decode(picked.bytes!);
    }
    if (picked.path != null && !kIsWeb) {
      return File(picked.path!).readAsString(encoding: utf8);
    }
    return null;
  }

  static String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
