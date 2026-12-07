import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../domain/report_models.dart';

/// Repositori pengambilan data laporan analitik dan ekspor CSV.
class ReportRepository {
  ReportRepository(this._client);

  final ApiClient _client;

  Future<InventoryReportModel> getInventoryReport() async {
    final data = await _client.get(ApiConstants.reportsInventory);
    return InventoryReportModel.fromJson(data as Map<String, dynamic>);
  }

  Future<StockMovementReportModel> getStockMovementReport({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final data = await _client.get(
      ApiConstants.reportsMovements,
      queryParams: {
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
      },
    );
    return StockMovementReportModel.fromJson(data as Map<String, dynamic>);
  }

  Future<String> exportInventoryCsv() async {
    return _client.getRaw(ApiConstants.reportsExportCsv);
  }
}
