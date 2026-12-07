import '../../transactions/domain/inventory_transaction.dart';

/// Ringkasan statistik utama pada Dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.totalProducts,
    required this.totalCategories,
    required this.totalStockQuantity,
    required this.totalInventoryValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.todayTransactionsCount,
    required this.stockInCountPeriod,
    required this.stockInQuantityPeriod,
    required this.stockOutCountPeriod,
    required this.stockOutQuantityPeriod,
    required this.recentTransactions,
  });

  final int totalProducts;
  final int totalCategories;
  final int totalStockQuantity;
  final double totalInventoryValue;
  final int lowStockCount;
  final int outOfStockCount;
  final int todayTransactionsCount;
  final int stockInCountPeriod;
  final int stockInQuantityPeriod;
  final int stockOutCountPeriod;
  final int stockOutQuantityPeriod;
  final List<InventoryTransactionModel> recentTransactions;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawTx = (json['recentTransactions'] as List<dynamic>?) ?? const [];
    return DashboardSummary(
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      totalCategories: (json['totalCategories'] as num?)?.toInt() ?? 0,
      totalStockQuantity: (json['totalStockQuantity'] as num?)?.toInt() ?? 0,
      totalInventoryValue:
          (json['totalInventoryValue'] as num?)?.toDouble() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['outOfStockCount'] as num?)?.toInt() ?? 0,
      todayTransactionsCount:
          (json['todayTransactionsCount'] as num?)?.toInt() ?? 0,
      stockInCountPeriod: (json['stockInCountPeriod'] as num?)?.toInt() ?? 0,
      stockInQuantityPeriod:
          (json['stockInQuantityPeriod'] as num?)?.toInt() ?? 0,
      stockOutCountPeriod: (json['stockOutCountPeriod'] as num?)?.toInt() ?? 0,
      stockOutQuantityPeriod:
          (json['stockOutQuantityPeriod'] as num?)?.toInt() ?? 0,
      recentTransactions: rawTx
          .whereType<Map<String, dynamic>>()
          .map(InventoryTransactionModel.fromJson)
          .toList(),
    );
  }
}

/// Titik data grafik pergerakan stok masuk dan keluar harian.
class StockMovementPoint {
  const StockMovementPoint({
    required this.date,
    required this.label,
    required this.stockIn,
    required this.stockOut,
  });

  final DateTime date;
  final String label;
  final int stockIn;
  final int stockOut;

  factory StockMovementPoint.fromJson(Map<String, dynamic> json) =>
      StockMovementPoint(
        date: DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.now(),
        label: json['label']?.toString() ?? '',
        stockIn: (json['stockIn'] as num?)?.toInt() ?? 0,
        stockOut: (json['stockOut'] as num?)?.toInt() ?? 0,
      );
}

/// Item produk dengan stok menipis atau habis pada widget peringatan Dashboard.
class LowStockItem {
  const LowStockItem({
    required this.productId,
    required this.name,
    required this.sku,
    required this.categoryName,
    required this.quantity,
    required this.minStockThreshold,
    required this.unit,
    required this.isOutOfStock,
  });

  final int productId;
  final String name;
  final String sku;
  final String categoryName;
  final int quantity;
  final int minStockThreshold;
  final String unit;
  final bool isOutOfStock;

  factory LowStockItem.fromJson(Map<String, dynamic> json) => LowStockItem(
        productId: (json['productId'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
        sku: json['sku']?.toString() ?? '',
        categoryName: json['categoryName']?.toString() ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        minStockThreshold: (json['minStockThreshold'] as num?)?.toInt() ?? 0,
        unit: json['unit']?.toString() ?? 'unit',
        isOutOfStock: json['isOutOfStock'] == true,
      );
}
