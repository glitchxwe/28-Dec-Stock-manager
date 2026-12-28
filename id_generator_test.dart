import 'package:flutter_test/flutter_test.dart';
import 'package:stockflow/core/id_generator.dart';
import 'package:stockflow/core/rbac.dart';
import 'package:stockflow/models/user_profile.dart';

void main() {
  group('IdGenerator deterministic 16-digit IDs', () {
    test('normalizes whitespace and casing identically', () {
      final a = IdGenerator.fromEmail('Owner@Shop.com');
      final b = IdGenerator.fromEmail('  owner@shop.com  ');
      expect(a, equals(b));
    });

    test('always outputs strictly 16 numeric digits', () {
      final samples = [
        'a@b.com',
        'owner@stockflow.app',
        'cashier.01@retail.in',
        'warehouse@example.org',
      ];
      for (final email in samples) {
        final id = IdGenerator.fromEmail(email);
        expect(id.length, 16);
        expect(RegExp(r'^\d{16}$').hasMatch(id), isTrue);
      }
    });

    test('formats 16-digit ID into 4 groups of 4', () {
      expect(
        IdGenerator.formatForDisplay('4829104928174620'),
        '4829 1049 2817 4620',
      );
    });
  });

  group('RBAC matrix enforcement', () {
    final owner = UserProfile(
      userId: IdGenerator.fromEmail('owner@shop.com'),
      email: 'owner@shop.com',
      displayName: 'Owner',
      role: UserRole.owner,
      createdAt: DateTime(2026),
    );
    final staff = UserProfile(
      userId: IdGenerator.fromEmail('staff@shop.com'),
      email: 'staff@shop.com',
      displayName: 'Staff',
      role: UserRole.staff,
      createdAt: DateTime(2026),
    );

    test('Owner has full permissions', () {
      expect(Rbac.canManageProducts(owner), isTrue);
      expect(Rbac.canDeleteProducts(owner), isTrue);
      expect(Rbac.canViewCostAndProfit(owner), isTrue);
      expect(Rbac.canManageTeam(owner), isTrue);
      expect(Rbac.canExportFullBackup(owner), isTrue);
    });

    test('Staff is restricted to operational actions', () {
      expect(Rbac.canManageProducts(staff), isFalse);
      expect(Rbac.canDeleteProducts(staff), isFalse);
      expect(Rbac.canViewCostAndProfit(staff), isFalse);
      expect(Rbac.canManageTeam(staff), isFalse);
      expect(Rbac.canExportFullBackup(staff), isFalse);
      expect(Rbac.canRecordStockIn(staff), isTrue);
      expect(Rbac.canRecordStockOut(staff), isTrue);
      expect(Rbac.canScanBarcodes(staff), isTrue);
      expect(Rbac.canViewLowStockAlerts(staff), isTrue);
    });
  });
}
