import 'package:flutter/foundation.dart';
import '../data/category_repository.dart';
import '../domain/category.dart';

/// Mengelola state daftar dan operasi CRUD kategori.
class CategoriesController extends ChangeNotifier {
  CategoriesController(this._repository);

  final CategoryRepository _repository;

  List<CategoryModel> _categories = const [];
  bool _isLoading = false;
  String? _errorMessage;
  String _search = '';

  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get search => _search;

  Future<void> load({String? search}) async {
    if (search != null) _search = search;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _categories = await _repository.getAll(search: _search);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CategoryModel> create({
    required String name,
    String? description,
    String iconKey = 'category',
  }) async {
    final created = await _repository.create(
      name: name,
      description: description,
      iconKey: iconKey,
    );
    await load();
    return created;
  }

  Future<CategoryModel> update(
    int id, {
    required String name,
    String? description,
    String iconKey = 'category',
  }) async {
    final updated = await _repository.update(
      id,
      name: name,
      description: description,
      iconKey: iconKey,
    );
    await load();
    return updated;
  }

  Future<void> delete(int id) async {
    await _repository.delete(id);
    await load();
  }
}
