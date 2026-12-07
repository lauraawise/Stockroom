import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paged_response.dart';
import '../domain/product.dart';

/// Repositori CRUD, pencarian, penyortiran, dan filter produk.
class ProductRepository {
  ProductRepository(this._client);

  final ApiClient _client;

  Future<PagedResponse<ProductModel>> getAll({
    String? search,
    int? categoryId,
    String? stockStatus,
    String? sortBy,
    int page = 1,
    int pageSize = 50,
  }) async {
    final data = await _client.get(
      ApiConstants.products,
      queryParams: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'categoryId': categoryId.toString(),
        if (stockStatus != null && stockStatus.isNotEmpty)
          'stockStatus': stockStatus,
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      },
    );
    return PagedResponse.fromJson(
      data as Map<String, dynamic>,
      ProductModel.fromJson,
    );
  }

  Future<ProductModel> getById(int id) async {
    final data = await _client.get('${ApiConstants.products}/$id');
    return ProductModel.fromJson(data as Map<String, dynamic>);
  }

  Future<ProductModel> create(ProductFormData form) async {
    final data = await _client.post(
      ApiConstants.products,
      body: form.toJson(),
    );
    return ProductModel.fromJson(data as Map<String, dynamic>);
  }

  Future<ProductModel> update(int id, ProductFormData form) async {
    final data = await _client.put(
      '${ApiConstants.products}/$id',
      body: form.toJson(),
    );
    return ProductModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _client.delete('${ApiConstants.products}/$id');
  }
}
