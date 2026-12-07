using Stockroom.Api.DTOs.Reports;

namespace Stockroom.Api.Interfaces;

public interface IReportService
{
    Task<InventoryReportDto> GetInventoryReportAsync(CancellationToken ct = default);
    Task<StockMovementReportDto> GetStockMovementReportAsync(DateTime? startDate, DateTime? endDate, CancellationToken ct = default);
    Task<string> ExportInventoryCsvAsync(CancellationToken ct = default);
}
