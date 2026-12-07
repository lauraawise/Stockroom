import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paged_response.dart';
import '../domain/inventory_transaction.dart';

/// Repositori pencatatan stok masuk/keluar dan riwayat transaksi inventaris.
class InventoryRepository {
  InventoryRepository(this._client);

  final ApiClient _client;

  Future<InventoryTransactionModel> recordMovement({
    required TransactionType type,
    required int productId,
    required int quantity,
    DateTime? transactionDate,
    String? partnerName,
    String? notes,
  }) async {
    final endpoint = type == TransactionType.stockIn
        ? ApiConstants.stockIn
        : ApiConstants.stockOut;

    final data = await _client.post(
      endpoint,
      body: {
        'productId': productId,
        'quantity': quantity,
        if (transactionDate != null)
          'transactionDate': transactionDate.toUtc().toIso8601String(),
        if (partnerName != null && partnerName.trim().isNotEmpty)
          'partnerName': partnerName.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return InventoryTransactionModel.fromJson(data as Map<String, dynamic>);
  }

  Future<PagedResponse<InventoryTransactionModel>> getTransactions({
    String? search,
    TransactionType? type,
    int? productId,
    DateTime? startDate,
    DateTime? endDate,
    String? sortOrder,
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _client.get(
      ApiConstants.transactions,
      queryParams: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (type != null) 'type': type.apiValue,
        if (productId != null) 'productId': productId.toString(),
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      },
    );
    return PagedResponse.fromJson(
      data as Map<String, dynamic>,
      InventoryTransactionModel.fromJson,
    );
  }

  Future<InventoryTransactionModel> getTransactionById(int id) async {
    final data = await _client.get('${ApiConstants.transactions}/$id');
    return InventoryTransactionModel.fromJson(data as Map<String, dynamic>);
  }
}
