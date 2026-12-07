import 'package:flutter/foundation.dart';
import '../data/product_repository.dart';
import '../domain/product.dart';

/// Mengelola state daftar produk, filter kategori/status, penyortiran, dan CRUD.
class ProductsController extends ChangeNotifier {
  ProductsController(this._repository);

  final ProductRepository _repository;

  List<ProductModel> _products = const [];
  int _totalCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  String _search = '';
  int? _selectedCategoryId;
  String _stockStatus = 'all'; // all, low, out
  String _sortBy = 'name'; // name, stock_asc, stock_desc, price_desc, updated

  List<ProductModel> get products => _products;
  int get totalCount => _totalCount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  int? get selectedCategoryId => _selectedCategoryId;
  String get stockStatus => _stockStatus;
  String get sortBy => _sortBy;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getAll(
        search: _search,
        categoryId: _selectedCategoryId,
        stockStatus: _stockStatus == 'all' ? null : _stockStatus,
        sortBy: _sortBy,
        pageSize: 100,
      );
      _products = result.items;
      _totalCount = result.totalCount;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setSearch(String value) async {
    _search = value;
    await load();
  }

  Future<void> setCategoryFilter(int? categoryId) async {
    _selectedCategoryId = categoryId;
    await load();
  }

  Future<void> setStockStatus(String status) async {
    _stockStatus = status;
    await load();
  }

  Future<void> setSortBy(String sort) async {
    _sortBy = sort;
    await load();
  }

  Future<ProductModel> create(ProductFormData form) async {
    final created = await _repository.create(form);
    await load();
    return created;
  }

  Future<ProductModel> update(int id, ProductFormData form) async {
    final updated = await _repository.update(id, form);
    await load();
    return updated;
  }

  Future<void> delete(int id) async {
    await _repository.delete(id);
    await load();
  }

  Future<ProductModel> getDetail(int id) => _repository.getById(id);
}
