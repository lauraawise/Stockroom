import 'package:flutter/foundation.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_transaction.dart';

/// Mengelola riwayat transaksi inventaris, filter tipe/tanggal, dan pencatatan stok.
class TransactionsController extends ChangeNotifier {
  TransactionsController(this._repository);

  final InventoryRepository _repository;

  List<InventoryTransactionModel> _transactions = const [];
  int _totalCount = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  String _search = '';
  TransactionType? _filterType;
  DateTime? _startDate;
  DateTime? _endDate;
  String _sortOrder = 'newest';

  List<InventoryTransactionModel> get transactions => _transactions;
  int get totalCount => _totalCount;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  TransactionType? get filterType => _filterType;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String get sortOrder => _sortOrder;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getTransactions(
        search: _search,
        type: _filterType,
        startDate: _startDate,
        endDate: _endDate,
        sortOrder: _sortOrder,
        pageSize: 100,
      );
      _transactions = result.items;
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

  Future<void> setTypeFilter(TransactionType? type) async {
    _filterType = type;
    await load();
  }

  Future<void> setDateRange(DateTime? start, DateTime? end) async {
    _startDate = start;
    _endDate = end;
    await load();
  }

  Future<void> setSortOrder(String order) async {
    _sortOrder = order;
    await load();
  }

  Future<InventoryTransactionModel> recordMovement({
    required TransactionType type,
    required int productId,
    required int quantity,
    DateTime? transactionDate,
    String? partnerName,
    String? notes,
  }) async {
    if (_isSubmitting) {
      throw StateError('Transaksi sedang diproses.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final created = await _repository.recordMovement(
        type: type,
        productId: productId,
        quantity: quantity,
        transactionDate: transactionDate,
        partnerName: partnerName,
        notes: notes,
      );
      await load();
      return created;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
