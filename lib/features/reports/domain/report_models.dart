/// Model laporan valuasi, distribusi kategori, dan stok kritis.
class InventoryReportModel {
  const InventoryReportModel({
    required this.totalProducts,
    required this.totalCategories,
    required this.totalStockQuantity,
    required this.totalInventoryValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.categoryDistribution,
    required this.lowStockItems,
    required this.outOfStockItems,
  });

  final int totalProducts;
  final int totalCategories;
  final int totalStockQuantity;
  final double totalInventoryValue;
  final int lowStockCount;
  final int outOfStockCount;
  final List<CategoryBreakdownModel> categoryDistribution;
  final List<LowStockReportItem> lowStockItems;
  final List<LowStockReportItem> outOfStockItems;

  factory InventoryReportModel.fromJson(Map<String, dynamic> json) {
    return InventoryReportModel(
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      totalCategories: (json['totalCategories'] as num?)?.toInt() ?? 0,
      totalStockQuantity: (json['totalStockQuantity'] as num?)?.toInt() ?? 0,
      totalInventoryValue:
          (json['totalInventoryValue'] as num?)?.toDouble() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['outOfStockCount'] as num?)?.toInt() ?? 0,
      categoryDistribution:
          ((json['categoryDistribution'] as List<dynamic>?) ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(CategoryBreakdownModel.fromJson)
              .toList(),
      lowStockItems: ((json['lowStockItems'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LowStockReportItem.fromJson)
          .toList(),
      outOfStockItems: ((json['outOfStockItems'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LowStockReportItem.fromJson)
          .toList(),
    );
  }
}

class CategoryBreakdownModel {
  const CategoryBreakdownModel({
    required this.categoryId,
    required this.categoryName,
    required this.productCount,
    required this.totalQuantity,
    required this.totalValue,
  });

  final int categoryId;
  final String categoryName;
  final int productCount;
  final int totalQuantity;
  final double totalValue;

  factory CategoryBreakdownModel.fromJson(Map<String, dynamic> json) =>
      CategoryBreakdownModel(
        categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
        categoryName: json['categoryName']?.toString() ?? '',
        productCount: (json['productCount'] as num?)?.toInt() ?? 0,
        totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
        totalValue: (json['totalValue'] as num?)?.toDouble() ?? 0,
      );
}

class LowStockReportItem {
  const LowStockReportItem({
    required this.productId,
    required this.name,
    required this.sku,
    required this.categoryName,
    required this.quantity,
    required this.minStockThreshold,
    required this.unit,
    required this.purchasePrice,
  });

  final int productId;
  final String name;
  final String sku;
  final String categoryName;
  final int quantity;
  final int minStockThreshold;
  final String unit;
  final double purchasePrice;

  factory LowStockReportItem.fromJson(Map<String, dynamic> json) =>
      LowStockReportItem(
        productId: (json['productId'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
        sku: json['sku']?.toString() ?? '',
        categoryName: json['categoryName']?.toString() ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        minStockThreshold: (json['minStockThreshold'] as num?)?.toInt() ?? 0,
        unit: json['unit']?.toString() ?? 'unit',
        purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0,
      );
}

/// Laporan analitik pergerakan stok pada rentang tanggal tertentu.
class StockMovementReportModel {
  const StockMovementReportModel({
    required this.startDate,
    required this.endDate,
    required this.totalStockInTransactions,
    required this.totalStockOutTransactions,
    required this.totalStockInQuantity,
    required this.totalStockOutQuantity,
    required this.dailySeries,
    required this.topMovedProducts,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int totalStockInTransactions;
  final int totalStockOutTransactions;
  final int totalStockInQuantity;
  final int totalStockOutQuantity;
  final List<StockMovementDaily> dailySeries;
  final List<TopMovedProduct> topMovedProducts;

  factory StockMovementReportModel.fromJson(Map<String, dynamic> json) =>
      StockMovementReportModel(
        startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ??
            DateTime.now(),
        endDate: DateTime.tryParse(json['endDate']?.toString() ?? '') ??
            DateTime.now(),
        totalStockInTransactions:
            (json['totalStockInTransactions'] as num?)?.toInt() ?? 0,
        totalStockOutTransactions:
            (json['totalStockOutTransactions'] as num?)?.toInt() ?? 0,
        totalStockInQuantity:
            (json['totalStockInQuantity'] as num?)?.toInt() ?? 0,
        totalStockOutQuantity:
            (json['totalStockOutQuantity'] as num?)?.toInt() ?? 0,
        dailySeries: ((json['dailySeries'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(StockMovementDaily.fromJson)
            .toList(),
        topMovedProducts:
            ((json['topMovedProducts'] as List<dynamic>?) ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(TopMovedProduct.fromJson)
                .toList(),
      );
}

class StockMovementDaily {
  const StockMovementDaily({
    required this.date,
    required this.label,
    required this.stockInQuantity,
    required this.stockOutQuantity,
  });

  final DateTime date;
  final String label;
  final int stockInQuantity;
  final int stockOutQuantity;

  factory StockMovementDaily.fromJson(Map<String, dynamic> json) =>
      StockMovementDaily(
        date: DateTime.tryParse(json['date']?.toString() ?? '') ??
            DateTime.now(),
        label: json['label']?.toString() ?? '',
        stockInQuantity: (json['stockInQuantity'] as num?)?.toInt() ?? 0,
        stockOutQuantity: (json['stockOutQuantity'] as num?)?.toInt() ?? 0,
      );
}

class TopMovedProduct {
  const TopMovedProduct({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.unit,
    required this.totalIn,
    required this.totalOut,
    required this.transactionCount,
  });

  final int productId;
  final String productName;
  final String sku;
  final String unit;
  final int totalIn;
  final int totalOut;
  final int transactionCount;

  factory TopMovedProduct.fromJson(Map<String, dynamic> json) =>
      TopMovedProduct(
        productId: (json['productId'] as num?)?.toInt() ?? 0,
        productName: json['productName']?.toString() ?? '',
        sku: json['sku']?.toString() ?? '',
        unit: json['unit']?.toString() ?? 'unit',
        totalIn: (json['totalIn'] as num?)?.toInt() ?? 0,
        totalOut: (json['totalOut'] as num?)?.toInt() ?? 0,
        transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
      );
}
