/// Jenis pergerakan stok inventaris.
enum TransactionType {
  stockIn,
  stockOut;

  String get apiValue => this == stockIn ? 'StockIn' : 'StockOut';
  String get label => this == stockIn ? 'Stok Masuk' : 'Stok Keluar';

  static TransactionType fromApi(String? value) {
    if (value?.toLowerCase() == 'stockout') {
      return TransactionType.stockOut;
    }
    return TransactionType.stockIn;
  }
}

/// Model catatan transaksi stok masuk/keluar untuk audit inventaris.
class InventoryTransactionModel {
  const InventoryTransactionModel({
    required this.id,
    required this.transactionCode,
    required this.productId,
    required this.productName,
    required this.productSku,
    required this.productUnit,
    required this.type,
    required this.quantity,
    required this.previousStock,
    required this.updatedStock,
    required this.transactionDate,
    this.partnerName,
    this.notes,
    required this.userId,
    required this.userName,
    required this.createdAt,
  });

  final int id;
  final String transactionCode;
  final int productId;
  final String productName;
  final String productSku;
  final String productUnit;
  final TransactionType type;
  final int quantity;
  final int previousStock;
  final int updatedStock;
  final DateTime transactionDate;
  final String? partnerName;
  final String? notes;
  final int userId;
  final String userName;
  final DateTime createdAt;

  bool get isInbound => type == TransactionType.stockIn;

  factory InventoryTransactionModel.fromJson(Map<String, dynamic> json) =>
      InventoryTransactionModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        transactionCode: json['transactionCode']?.toString() ?? '',
        productId: (json['productId'] as num?)?.toInt() ?? 0,
        productName: json['productName']?.toString() ?? '',
        productSku: json['productSku']?.toString() ?? '',
        productUnit: json['productUnit']?.toString() ?? 'unit',
        type: TransactionType.fromApi(json['type']?.toString()),
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        previousStock: (json['previousStock'] as num?)?.toInt() ?? 0,
        updatedStock: (json['updatedStock'] as num?)?.toInt() ?? 0,
        transactionDate:
            DateTime.tryParse(json['transactionDate']?.toString() ?? '') ??
                DateTime.now(),
        partnerName: json['partnerName']?.toString(),
        notes: json['notes']?.toString(),
        userId: (json['userId'] as num?)?.toInt() ?? 0,
        userName: json['userName']?.toString() ?? '-',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}
