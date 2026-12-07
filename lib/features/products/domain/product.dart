/// Model produk inventaris dengan atribut lengkap.
class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.sku,
    this.description,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIconKey,
    required this.quantity,
    required this.unit,
    required this.minStockThreshold,
    required this.purchasePrice,
    this.sellingPrice,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String sku;
  final String? description;
  final int categoryId;
  final String categoryName;
  final String categoryIconKey;
  final int quantity;
  final String unit;
  final int minStockThreshold;
  final double purchasePrice;
  final double? sellingPrice;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOutOfStock => quantity <= 0;
  bool get isLowStock => quantity > 0 && quantity <= minStockThreshold;
  double get totalAssetValue => quantity * purchasePrice;

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
        sku: json['sku']?.toString() ?? '',
        description: json['description']?.toString(),
        categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
        categoryName: json['categoryName']?.toString() ?? '-',
        categoryIconKey: json['categoryIconKey']?.toString() ?? 'category',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        unit: json['unit']?.toString() ?? 'unit',
        minStockThreshold: (json['minStockThreshold'] as num?)?.toInt() ?? 0,
        purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0,
        sellingPrice: (json['sellingPrice'] as num?)?.toDouble(),
        imageUrl: json['imageUrl']?.toString(),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// Payload pembuatan atau pembaruan produk.
class ProductFormData {
  const ProductFormData({
    required this.name,
    required this.sku,
    this.description,
    required this.categoryId,
    required this.quantity,
    required this.unit,
    required this.minStockThreshold,
    required this.purchasePrice,
    this.sellingPrice,
    this.imageUrl,
  });

  final String name;
  final String sku;
  final String? description;
  final int categoryId;
  final int quantity;
  final String unit;
  final int minStockThreshold;
  final double purchasePrice;
  final double? sellingPrice;
  final String? imageUrl;

  Map<String, dynamic> toJson() => {
        'name': name,
        'sku': sku,
        'description': description,
        'categoryId': categoryId,
        'quantity': quantity,
        'unit': unit,
        'minStockThreshold': minStockThreshold,
        'purchasePrice': purchasePrice,
        'sellingPrice': sellingPrice,
        'imageUrl': imageUrl,
      };
}
