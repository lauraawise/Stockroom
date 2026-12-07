import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../domain/dashboard_data.dart';

/// Repositori pengambilan statistik dashboard, grafik, dan peringatan stok menipis.
class DashboardRepository {
  DashboardRepository(this._client);

  final ApiClient _client;

  Future<DashboardSummary> getSummary({int days = 7}) async {
    final data = await _client.get(
      ApiConstants.dashboardSummary,
      queryParams: {'days': days.toString()},
    );
    return DashboardSummary.fromJson(data as Map<String, dynamic>);
  }

  Future<List<StockMovementPoint>> getStockMovements({int days = 7}) async {
    final data = await _client.get(
      ApiConstants.dashboardMovements,
      queryParams: {'days': days.toString()},
    );
    final list = (data as List<dynamic>?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(StockMovementPoint.fromJson)
        .toList();
  }

  Future<List<LowStockItem>> getLowStockItems({int limit = 10}) async {
    final data = await _client.get(
      ApiConstants.dashboardLowStock,
      queryParams: {'limit': limit.toString()},
    );
    final list = (data as List<dynamic>?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(LowStockItem.fromJson)
        .toList();
  }
}
