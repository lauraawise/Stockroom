using Stockroom.Api.DTOs.Dashboard;

namespace Stockroom.Api.Interfaces;

public interface IDashboardService
{
    Task<DashboardSummaryDto> GetSummaryAsync(int days = 7, CancellationToken ct = default);
    Task<IReadOnlyList<StockMovementChartPointDto>> GetStockMovementsAsync(int days = 7, CancellationToken ct = default);
    Task<IReadOnlyList<LowStockItemDto>> GetLowStockItemsAsync(int limit = 10, CancellationToken ct = default);
}
