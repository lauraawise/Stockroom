import 'package:flutter/foundation.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_data.dart';

/// Mengelola data real-time Dashboard dari REST API.
class DashboardController extends ChangeNotifier {
  DashboardController(this._repository);

  final DashboardRepository _repository;

  DashboardSummary? _summary;
  List<StockMovementPoint> _chartPoints = const [];
  List<LowStockItem> _lowStockItems = const [];
  int _selectedDays = 7;
  bool _isLoading = false;
  String? _errorMessage;

  DashboardSummary? get summary => _summary;
  List<StockMovementPoint> get chartPoints => _chartPoints;
  List<LowStockItem> get lowStockItems => _lowStockItems;
  int get selectedDays => _selectedDays;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load({int? days}) async {
    if (days != null) _selectedDays = days;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.getSummary(days: _selectedDays),
        _repository.getStockMovements(days: _selectedDays),
        _repository.getLowStockItems(limit: 5),
      ]);
      _summary = results[0] as DashboardSummary;
      _chartPoints = results[1] as List<StockMovementPoint>;
      _lowStockItems = results[2] as List<LowStockItem>;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
