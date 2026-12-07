using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Dashboard;
using Stockroom.Api.DTOs.Inventory;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Computes real-time dashboard metrics, movement charts, and low-stock alerts from SQL Server.
/// </summary>
public class DashboardService : IDashboardService
{
    private readonly StockroomDbContext _context;

    public DashboardService(StockroomDbContext context)
    {
        _context = context;
    }

    public async Task<DashboardSummaryDto> GetSummaryAsync(int days = 7, CancellationToken ct = default)
    {
        var clampedDays = Math.Clamp(days, 1, 90);
        var todayUtc = DateTime.UtcNow.Date;
        var tomorrowUtc = todayUtc.AddDays(1);
        var periodStartUtc = todayUtc.AddDays(-(clampedDays - 1));

        var activeProducts = await _context.Products
            .AsNoTracking()
            .Where(p => !p.IsDeleted)
            .Select(p => new
            {
                p.Quantity,
                p.MinStockThreshold,
                p.PurchasePrice
            })
            .ToListAsync(ct);

        var totalCategories = await _context.Categories.AsNoTracking().CountAsync(ct);

        var todayTransactionsCount = await _context.InventoryTransactions
            .AsNoTracking()
            .CountAsync(t => t.TransactionDate >= todayUtc && t.TransactionDate < tomorrowUtc, ct);

        var periodMovements = await _context.InventoryTransactions
            .AsNoTracking()
            .Where(t => t.TransactionDate >= periodStartUtc)
            .Select(t => new { t.Type, t.Quantity })
            .ToListAsync(ct);

        var recentTransactions = await _context.InventoryTransactions
            .AsNoTracking()
            .Include(t => t.Product)
            .Include(t => t.User)
            .OrderByDescending(t => t.TransactionDate)
            .ThenByDescending(t => t.Id)
            .Take(5)
            .Select(t => new TransactionDto
            {
                Id = t.Id,
                TransactionCode = t.TransactionCode,
                ProductId = t.ProductId,
                ProductName = t.Product.Name,
                ProductSku = t.Product.Sku,
                ProductUnit = t.Product.Unit,
                Type = t.Type.ToString(),
                Quantity = t.Quantity,
                PreviousStock = t.PreviousStock,
                UpdatedStock = t.UpdatedStock,
                TransactionDate = t.TransactionDate,
                PartnerName = t.PartnerName,
                Notes = t.Notes,
                UserId = t.UserId,
                UserName = t.User.FullName,
                CreatedAt = t.CreatedAt
            })
            .ToListAsync(ct);

        var stockIn = periodMovements.Where(m => m.Type == TransactionType.StockIn).ToList();
        var stockOut = periodMovements.Where(m => m.Type == TransactionType.StockOut).ToList();

        return new DashboardSummaryDto
        {
            TotalProducts = activeProducts.Count,
            TotalCategories = totalCategories,
            TotalStockQuantity = activeProducts.Sum(p => p.Quantity),
            TotalInventoryValue = activeProducts.Sum(p => p.Quantity * p.PurchasePrice),
            LowStockCount = activeProducts.Count(p => p.Quantity > 0 && p.Quantity <= p.MinStockThreshold),
            OutOfStockCount = activeProducts.Count(p => p.Quantity == 0),
            TodayTransactionsCount = todayTransactionsCount,
            StockInCountPeriod = stockIn.Count,
            StockInQuantityPeriod = stockIn.Sum(x => x.Quantity),
            StockOutCountPeriod = stockOut.Count,
            StockOutQuantityPeriod = stockOut.Sum(x => x.Quantity),
            RecentTransactions = recentTransactions
        };
    }

    public async Task<IReadOnlyList<StockMovementChartPointDto>> GetStockMovementsAsync(int days = 7, CancellationToken ct = default)
    {
        var clampedDays = Math.Clamp(days, 1, 30);
        var today = DateTime.UtcNow.Date;
        var startDate = today.AddDays(-(clampedDays - 1));

        var rawMovements = await _context.InventoryTransactions
            .AsNoTracking()
            .Where(t => t.TransactionDate >= startDate)
            .Select(t => new { t.TransactionDate, t.Type, t.Quantity })
            .ToListAsync(ct);

        var grouped = rawMovements
            .GroupBy(m => m.TransactionDate.Date)
            .ToDictionary(g => g.Key, g => g.ToList());

        string[] indonesianDays = ["Min", "Sen", "Sel", "Rab", "Kam", "Jum", "Sab"];

        var result = new List<StockMovementChartPointDto>(clampedDays);
        for (var i = 0; i < clampedDays; i++)
        {
            var date = startDate.AddDays(i);
            grouped.TryGetValue(date, out var dayItems);
            var label = clampedDays <= 7
                ? indonesianDays[(int)date.DayOfWeek]
                : date.ToString("dd/MM");

            result.Add(new StockMovementChartPointDto
            {
                Date = date,
                Label = label,
                StockIn = dayItems?.Where(x => x.Type == TransactionType.StockIn).Sum(x => x.Quantity) ?? 0,
                StockOut = dayItems?.Where(x => x.Type == TransactionType.StockOut).Sum(x => x.Quantity) ?? 0
            });
        }

        return result;
    }

    public async Task<IReadOnlyList<LowStockItemDto>> GetLowStockItemsAsync(int limit = 10, CancellationToken ct = default)
    {
        var clampedLimit = Math.Clamp(limit, 1, 50);

        return await _context.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Where(p => !p.IsDeleted && p.Quantity <= p.MinStockThreshold)
            .OrderBy(p => p.Quantity)
            .ThenBy(p => p.Name)
            .Take(clampedLimit)
            .Select(p => new LowStockItemDto
            {
                ProductId = p.Id,
                Name = p.Name,
                Sku = p.Sku,
                CategoryName = p.Category.Name,
                Quantity = p.Quantity,
                MinStockThreshold = p.MinStockThreshold,
                Unit = p.Unit,
                IsOutOfStock = p.Quantity == 0
            })
            .ToListAsync(ct);
    }
}
