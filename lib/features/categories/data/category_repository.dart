import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../domain/category.dart';

/// Repositori manajemen kategori produk.
class CategoryRepository {
  CategoryRepository(this._client);

  final ApiClient _client;

  Future<List<CategoryModel>> getAll({String? search}) async {
    final data = await _client.get(
      ApiConstants.categories,
      queryParams: search != null && search.trim().isNotEmpty
          ? {'search': search.trim()}
          : null,
    );
    final list = (data as List<dynamic>?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();
  }

  Future<CategoryModel> create({
    required String name,
    String? description,
    String iconKey = 'category',
  }) async {
    final data = await _client.post(
      ApiConstants.categories,
      body: {
        'name': name.trim(),
        'description': description?.trim(),
        'iconKey': iconKey,
      },
    );
    return CategoryModel.fromJson(data as Map<String, dynamic>);
  }

  Future<CategoryModel> update(
    int id, {
    required String name,
    String? description,
    String iconKey = 'category',
  }) async {
    final data = await _client.put(
      '${ApiConstants.categories}/$id',
      body: {
        'name': name.trim(),
        'description': description?.trim(),
        'iconKey': iconKey,
      },
    );
    return CategoryModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _client.delete('${ApiConstants.categories}/$id');
  }
}
