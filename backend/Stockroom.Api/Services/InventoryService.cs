using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Inventory;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Processes atomic stock-in and stock-out operations and queries audit history.
/// </summary>
public class InventoryService : IInventoryService
{
    private readonly StockroomDbContext _context;

    public InventoryService(StockroomDbContext context)
    {
        _context = context;
    }

    public Task<TransactionDto> RecordStockInAsync(int userId, StockMovementRequest request, CancellationToken ct = default)
        => RecordMovementAsync(userId, TransactionType.StockIn, request, ct);

    public Task<TransactionDto> RecordStockOutAsync(int userId, StockMovementRequest request, CancellationToken ct = default)
        => RecordMovementAsync(userId, TransactionType.StockOut, request, ct);

    public async Task<PagedResult<TransactionDto>> GetTransactionsAsync(TransactionQueryParams query, CancellationToken ct = default)
    {
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);

        var txQuery = _context.InventoryTransactions
            .AsNoTracking()
            .Include(t => t.Product)
            .Include(t => t.User)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var term = query.Search.Trim().ToLower();
            txQuery = txQuery.Where(t =>
                t.TransactionCode.ToLower().Contains(term) ||
                t.Product.Name.ToLower().Contains(term) ||
                t.Product.Sku.ToLower().Contains(term) ||
                (t.PartnerName != null && t.PartnerName.ToLower().Contains(term)) ||
                (t.Notes != null && t.Notes.ToLower().Contains(term)));
        }

        if (!string.IsNullOrWhiteSpace(query.Type) &&
            Enum.TryParse<TransactionType>(query.Type.Trim(), ignoreCase: true, out var parsedType))
        {
            txQuery = txQuery.Where(t => t.Type == parsedType);
        }

        if (query.ProductId.HasValue)
        {
            txQuery = txQuery.Where(t => t.ProductId == query.ProductId.Value);
        }

        if (query.StartDate.HasValue)
        {
            var start = query.StartDate.Value.Date;
            txQuery = txQuery.Where(t => t.TransactionDate >= start);
        }

        if (query.EndDate.HasValue)
        {
            var endExclusive = query.EndDate.Value.Date.AddDays(1);
            txQuery = txQuery.Where(t => t.TransactionDate < endExclusive);
        }

        txQuery = (query.SortOrder?.Trim().ToLowerInvariant()) switch
        {
            "oldest" => txQuery.OrderBy(t => t.TransactionDate).ThenBy(t => t.Id),
            "qty_desc" => txQuery.OrderByDescending(t => t.Quantity).ThenByDescending(t => t.TransactionDate),
            _ => txQuery.OrderByDescending(t => t.TransactionDate).ThenByDescending(t => t.Id)
        };

        var totalCount = await txQuery.CountAsync(ct);
        var items = await txQuery
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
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

        return new PagedResult<TransactionDto>
        {
            Items = items,
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<TransactionDto> GetTransactionByIdAsync(int id, CancellationToken ct = default)
    {
        var tx = await _context.InventoryTransactions
            .AsNoTracking()
            .Include(t => t.Product)
            .Include(t => t.User)
            .Where(t => t.Id == id)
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
            .FirstOrDefaultAsync(ct);

        return tx ?? throw new NotFoundException("Transaksi tidak ditemukan.");
    }

    private async Task<TransactionDto> RecordMovementAsync(
        int userId,
        TransactionType type,
        StockMovementRequest request,
        CancellationToken ct)
    {
        if (request.Quantity <= 0)
        {
            throw new BadRequestException("Jumlah stok harus lebih dari 0.");
        }

        IDbContextTransaction? dbTransaction = null;
        if (_context.Database.IsRelational())
        {
            dbTransaction = await _context.Database.BeginTransactionAsync(ct);
        }

        try
        {
            var product = await _context.Products
                .FirstOrDefaultAsync(p => p.Id == request.ProductId && !p.IsDeleted, ct)
                ?? throw new NotFoundException("Produk tidak ditemukan.");

            var user = await _context.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Id == userId, ct)
                ?? throw new UnauthorizedException("Pengguna tidak valid.");

            var previousStock = product.Quantity;
            var updatedStock = type == TransactionType.StockIn
                ? previousStock + request.Quantity
                : previousStock - request.Quantity;

            if (updatedStock < 0)
            {
                throw new BadRequestException(
                    $"Stok tidak mencukupi. Stok tersedia untuk '{product.Name}' hanya {previousStock} {product.Unit}.");
            }

            var now = DateTime.UtcNow;
            var txDate = request.TransactionDate ?? now;

            product.Quantity = updatedStock;
            product.UpdatedAt = now;

            var transaction = new InventoryTransaction
            {
                TransactionCode = GenerateTransactionCode(txDate),
                ProductId = product.Id,
                Type = type,
                Quantity = request.Quantity,
                PreviousStock = previousStock,
                UpdatedStock = updatedStock,
                TransactionDate = txDate,
                PartnerName = string.IsNullOrWhiteSpace(request.PartnerName) ? null : request.PartnerName.Trim(),
                Notes = string.IsNullOrWhiteSpace(request.Notes)
                    ? (type == TransactionType.StockIn ? "Stok masuk" : "Stok keluar")
                    : request.Notes.Trim(),
                UserId = user.Id,
                CreatedAt = now
            };

            _context.InventoryTransactions.Add(transaction);
            await _context.SaveChangesAsync(ct);

            if (dbTransaction is not null)
            {
                await dbTransaction.CommitAsync(ct);
            }

            return new TransactionDto
            {
                Id = transaction.Id,
                TransactionCode = transaction.TransactionCode,
                ProductId = product.Id,
                ProductName = product.Name,
                ProductSku = product.Sku,
                ProductUnit = product.Unit,
                Type = transaction.Type.ToString(),
                Quantity = transaction.Quantity,
                PreviousStock = transaction.PreviousStock,
                UpdatedStock = transaction.UpdatedStock,
                TransactionDate = transaction.TransactionDate,
                PartnerName = transaction.PartnerName,
                Notes = transaction.Notes,
                UserId = user.Id,
                UserName = user.FullName,
                CreatedAt = transaction.CreatedAt
            };
        }
        catch
        {
            if (dbTransaction is not null)
            {
                await dbTransaction.RollbackAsync(ct);
            }
            throw;
        }
        finally
        {
            if (dbTransaction is not null)
            {
                await dbTransaction.DisposeAsync();
            }
        }
    }

    private static string GenerateTransactionCode(DateTime date)
    {
        var suffix = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();
        return $"TRX-{date:yyyyMMdd}-{suffix}";
    }
}
