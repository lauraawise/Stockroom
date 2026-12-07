using Stockroom.Api.DTOs.Inventory;

namespace Stockroom.Api.DTOs.Dashboard;

public class DashboardSummaryDto
{
    public int TotalProducts { get; set; }
    public int TotalCategories { get; set; }
    public int TotalStockQuantity { get; set; }
    public decimal TotalInventoryValue { get; set; }
    public int LowStockCount { get; set; }
    public int OutOfStockCount { get; set; }
    public int TodayTransactionsCount { get; set; }
    public int StockInCountPeriod { get; set; }
    public int StockInQuantityPeriod { get; set; }
    public int StockOutCountPeriod { get; set; }
    public int StockOutQuantityPeriod { get; set; }
    public IReadOnlyList<TransactionDto> RecentTransactions { get; set; } = Array.Empty<TransactionDto>();
}

public class StockMovementChartPointDto
{
    public DateTime Date { get; set; }
    public string Label { get; set; } = string.Empty;
    public int StockIn { get; set; }
    public int StockOut { get; set; }
}

public class LowStockItemDto
{
    public int ProductId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string CategoryName { get; set; } = string.Empty;
    public int Quantity { get; set; }
    public int MinStockThreshold { get; set; }
    public string Unit { get; set; } = "unit";
    public bool IsOutOfStock { get; set; }
}
