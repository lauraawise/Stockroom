import 'package:flutter/foundation.dart';
import '../data/report_repository.dart';
import '../domain/report_models.dart';

/// Mengelola analitik laporan inventaris, pergerakan stok, dan ekspor CSV.
class ReportsController extends ChangeNotifier {
  ReportsController(this._repository);

  final ReportRepository _repository;

  InventoryReportModel? _inventoryReport;
  StockMovementReportModel? _movementReport;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 13));
  DateTime _endDate = DateTime.now();
  bool _isLoading = false;
  String? _errorMessage;

  InventoryReportModel? get inventoryReport => _inventoryReport;
  StockMovementReportModel? get movementReport => _movementReport;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load({DateTime? startDate, DateTime? endDate}) async {
    if (startDate != null) _startDate = startDate;
    if (endDate != null) _endDate = endDate;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.getInventoryReport(),
        _repository.getStockMovementReport(
          startDate: _startDate,
          endDate: _endDate,
        ),
      ]);
      _inventoryReport = results[0] as InventoryReportModel;
      _movementReport = results[1] as StockMovementReportModel;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> exportCsv() => _repository.exportInventoryCsv();
}
