namespace Stockroom.Api.DTOs.Reports;

public class InventoryReportDto
{
    public int TotalProducts { get; set; }
    public int TotalCategories { get; set; }
    public int TotalStockQuantity { get; set; }
    public decimal TotalInventoryValue { get; set; }
    public int LowStockCount { get; set; }
    public int OutOfStockCount { get; set; }
    public IReadOnlyList<CategoryBreakdownDto> CategoryDistribution { get; set; } = Array.Empty<CategoryBreakdownDto>();
    public IReadOnlyList<LowStockReportItemDto> LowStockItems { get; set; } = Array.Empty<LowStockReportItemDto>();
    public IReadOnlyList<LowStockReportItemDto> OutOfStockItems { get; set; } = Array.Empty<LowStockReportItemDto>();
}

public class CategoryBreakdownDto
{
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public int ProductCount { get; set; }
    public int TotalQuantity { get; set; }
    public decimal TotalValue { get; set; }
}

public class LowStockReportItemDto
{
    public int ProductId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string CategoryName { get; set; } = string.Empty;
    public int Quantity { get; set; }
    public int MinStockThreshold { get; set; }
    public string Unit { get; set; } = "unit";
    public decimal PurchasePrice { get; set; }
}

public class StockMovementReportDto
{
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public int TotalStockInTransactions { get; set; }
    public int TotalStockOutTransactions { get; set; }
    public int TotalStockInQuantity { get; set; }
    public int TotalStockOutQuantity { get; set; }
    public IReadOnlyList<StockMovementDailyDto> DailySeries { get; set; } = Array.Empty<StockMovementDailyDto>();
    public IReadOnlyList<TopMovedProductDto> TopMovedProducts { get; set; } = Array.Empty<TopMovedProductDto>();
}

public class StockMovementDailyDto
{
    public DateTime Date { get; set; }
    public string Label { get; set; } = string.Empty;
    public int StockInQuantity { get; set; }
    public int StockOutQuantity { get; set; }
}

public class TopMovedProductDto
{
    public int ProductId { get; set; }
    public string ProductName { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string Unit { get; set; } = "unit";
    public int TotalIn { get; set; }
    public int TotalOut { get; set; }
    public int TransactionCount { get; set; }
}
