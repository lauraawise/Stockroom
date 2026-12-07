using System.Text;
using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Reports;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Generates inventory valuation, category breakdown, low-stock, and movement analytics reports.
/// </summary>
public class ReportService : IReportService
{
    private readonly StockroomDbContext _context;

    public ReportService(StockroomDbContext context)
    {
        _context = context;
    }

    public async Task<InventoryReportDto> GetInventoryReportAsync(CancellationToken ct = default)
    {
        var products = await _context.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Where(p => !p.IsDeleted)
            .ToListAsync(ct);

        var categories = await _context.Categories
            .AsNoTracking()
            .OrderBy(c => c.Name)
            .ToListAsync(ct);

        var categoryDistribution = categories.Select(cat =>
        {
            var catProducts = products.Where(p => p.CategoryId == cat.Id).ToList();
            return new CategoryBreakdownDto
            {
                CategoryId = cat.Id,
                CategoryName = cat.Name,
                ProductCount = catProducts.Count,
                TotalQuantity = catProducts.Sum(p => p.Quantity),
                TotalValue = catProducts.Sum(p => p.Quantity * p.PurchasePrice)
            };
        }).OrderByDescending(c => c.TotalValue).ToList();

        var lowStockItems = products
            .Where(p => p.Quantity > 0 && p.Quantity <= p.MinStockThreshold)
            .OrderBy(p => p.Quantity)
            .Select(MapLowStock)
            .ToList();

        var outOfStockItems = products
            .Where(p => p.Quantity == 0)
            .OrderBy(p => p.Name)
            .Select(MapLowStock)
            .ToList();

        return new InventoryReportDto
        {
            TotalProducts = products.Count,
            TotalCategories = categories.Count,
            TotalStockQuantity = products.Sum(p => p.Quantity),
            TotalInventoryValue = products.Sum(p => p.Quantity * p.PurchasePrice),
            LowStockCount = lowStockItems.Count,
            OutOfStockCount = outOfStockItems.Count,
            CategoryDistribution = categoryDistribution,
            LowStockItems = lowStockItems,
            OutOfStockItems = outOfStockItems
        };
    }

    public async Task<StockMovementReportDto> GetStockMovementReportAsync(
        DateTime? startDate,
        DateTime? endDate,
        CancellationToken ct = default)
    {
        var end = (endDate ?? DateTime.UtcNow).Date;
        var start = (startDate ?? end.AddDays(-13)).Date;
        if (start > end)
        {
            (start, end) = (end, start);
        }

        var endExclusive = end.AddDays(1);

        var transactions = await _context.InventoryTransactions
            .AsNoTracking()
            .Include(t => t.Product)
            .Where(t => t.TransactionDate >= start && t.TransactionDate < endExclusive)
            .ToListAsync(ct);

        var groupedByDay = transactions
            .GroupBy(t => t.TransactionDate.Date)
            .ToDictionary(g => g.Key, g => g.ToList());

        var totalDays = (end - start).Days + 1;
        var dailySeries = new List<StockMovementDailyDto>(Math.Min(totalDays, 90));
        for (var d = start; d <= end; d = d.AddDays(1))
        {
            groupedByDay.TryGetValue(d, out var dayItems);
            dailySeries.Add(new StockMovementDailyDto
            {
                Date = d,
                Label = d.ToString("dd/MM"),
                StockInQuantity = dayItems?.Where(x => x.Type == TransactionType.StockIn).Sum(x => x.Quantity) ?? 0,
                StockOutQuantity = dayItems?.Where(x => x.Type == TransactionType.StockOut).Sum(x => x.Quantity) ?? 0
            });
        }

        var topMovedProducts = transactions
            .GroupBy(t => new { t.ProductId, t.Product.Name, t.Product.Sku, t.Product.Unit })
            .Select(g => new TopMovedProductDto
            {
                ProductId = g.Key.ProductId,
                ProductName = g.Key.Name,
                Sku = g.Key.Sku,
                Unit = g.Key.Unit,
                TotalIn = g.Where(x => x.Type == TransactionType.StockIn).Sum(x => x.Quantity),
                TotalOut = g.Where(x => x.Type == TransactionType.StockOut).Sum(x => x.Quantity),
                TransactionCount = g.Count()
            })
            .OrderByDescending(p => p.TotalIn + p.TotalOut)
            .ThenByDescending(p => p.TransactionCount)
            .Take(10)
            .ToList();

        var stockInTx = transactions.Where(t => t.Type == TransactionType.StockIn).ToList();
        var stockOutTx = transactions.Where(t => t.Type == TransactionType.StockOut).ToList();

        return new StockMovementReportDto
        {
            StartDate = start,
            EndDate = end,
            TotalStockInTransactions = stockInTx.Count,
            TotalStockOutTransactions = stockOutTx.Count,
            TotalStockInQuantity = stockInTx.Sum(t => t.Quantity),
            TotalStockOutQuantity = stockOutTx.Sum(t => t.Quantity),
            DailySeries = dailySeries,
            TopMovedProducts = topMovedProducts
        };
    }

    public async Task<string> ExportInventoryCsvAsync(CancellationToken ct = default)
    {
        var products = await _context.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Where(p => !p.IsDeleted)
            .OrderBy(p => p.Name)
            .ToListAsync(ct);

        var sb = new StringBuilder();
        sb.AppendLine("ID,SKU,Nama Produk,Kategori,Stok,Satuan,Batas Minimum,Harga Beli,Harga Jual,Nilai Persediaan,Status");

        foreach (var p in products)
        {
            var status = p.Quantity == 0
                ? "Habis"
                : (p.Quantity <= p.MinStockThreshold ? "Stok Menipis" : "Aman");
            var totalValue = p.Quantity * p.PurchasePrice;

            sb.AppendLine(string.Join(",",
                p.Id,
                EscapeCsv(p.Sku),
                EscapeCsv(p.Name),
                EscapeCsv(p.Category.Name),
                p.Quantity,
                EscapeCsv(p.Unit),
                p.MinStockThreshold,
                p.PurchasePrice.ToString("F0"),
                p.SellingPrice?.ToString("F0") ?? "",
                totalValue.ToString("F0"),
                EscapeCsv(status)));
        }

        return sb.ToString();
    }

    private static LowStockReportItemDto MapLowStock(Product p) => new()
    {
        ProductId = p.Id,
        Name = p.Name,
        Sku = p.Sku,
        CategoryName = p.Category.Name,
        Quantity = p.Quantity,
        MinStockThreshold = p.MinStockThreshold,
        Unit = p.Unit,
        PurchasePrice = p.PurchasePrice
    };

    private static string EscapeCsv(string? value)
    {
        if (string.IsNullOrEmpty(value)) return "";
        if (value.Contains(',') || value.Contains('"') || value.Contains('\n'))
        {
            return $"\"{value.Replace("\"", "\"\"")}\"";
        }
        return value;
    }
}
