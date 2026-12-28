import '../models/user_profile.dart';

/// Centralized Role-Based Access Control matrix enforcing PRD Section 4.2.
class Rbac {
  Rbac._();

  static bool canManageProducts(UserProfile? user) => user?.isOwner ?? false;
  static bool canDeleteProducts(UserProfile? user) => user?.isOwner ?? false;
  static bool canClearHistory(UserProfile? user) => user?.isOwner ?? false;
  static bool canViewCostAndProfit(UserProfile? user) => user?.isOwner ?? false;
  static bool canViewValuation(UserProfile? user) => user?.isOwner ?? false;
  static bool canRecordStockIn(UserProfile? user) => user != null;
  static bool canRecordStockOut(UserProfile? user) => user != null;
  static bool canScanBarcodes(UserProfile? user) => user != null;
  static bool canViewLowStockAlerts(UserProfile? user) => user != null;
  static bool canManageTeam(UserProfile? user) => user?.isOwner ?? false;
  static bool canExportFullBackup(UserProfile? user) => user?.isOwner ?? false;
  static bool canImportFullBackup(UserProfile? user) => user?.isOwner ?? false;
  static bool canToggleNegativeStock(UserProfile? user) => user?.isOwner ?? false;
}
