import 'package:flutter/foundation.dart';

/// Konfigurasi endpoint REST API Stockroom.
class ApiConstants {
  ApiConstants._();

  /// Base URL default menyesuaikan platform (Android emulator memakai 10.0.2.2).
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:5080';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5080';
    }
    return 'http://localhost:5080';
  }

  static const Duration connectTimeout = Duration(seconds: 15);

  // Auth
  static const String login = '/api/auth/login';
  static const String register = '/api/auth/register';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String profile = '/api/auth/profile';
  static const String changePassword = '/api/auth/change-password';

  // Categories
  static const String categories = '/api/categories';

  // Products
  static const String products = '/api/products';

  // Inventory & Transactions
  static const String stockIn = '/api/inventory/stock-in';
  static const String stockOut = '/api/inventory/stock-out';
  static const String transactions = '/api/inventory/transactions';

  // Dashboard
  static const String dashboardSummary = '/api/dashboard/summary';
  static const String dashboardMovements = '/api/dashboard/stock-movements';
  static const String dashboardLowStock = '/api/dashboard/low-stock';

  // Reports
  static const String reportsInventory = '/api/reports/inventory';
  static const String reportsMovements = '/api/reports/stock-movements';
  static const String reportsExportCsv = '/api/reports/export/csv';
}
