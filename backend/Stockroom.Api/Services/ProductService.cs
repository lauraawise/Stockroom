using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Products;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Manages products, unique SKU validation, filtering, sorting, and audit-safe deletion.
/// </summary>
public class ProductService : IProductService
{
    private readonly StockroomDbContext _context;

    public ProductService(StockroomDbContext context)
    {
        _context = context;
    }

    public async Task<PagedResult<ProductDto>> GetAllAsync(ProductQueryParams query, CancellationToken ct = default)
    {
        var page = Math.Max(1, query.Page);
        var pageSize = Math.Clamp(query.PageSize, 1, 100);

        var productsQuery = _context.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Where(p => !p.IsDeleted);

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var term = query.Search.Trim().ToLower();
            productsQuery = productsQuery.Where(p =>
                p.Name.ToLower().Contains(term) ||
                p.Sku.ToLower().Contains(term) ||
                (p.Description != null && p.Description.ToLower().Contains(term)));
        }

        if (query.CategoryId.HasValue)
        {
            productsQuery = productsQuery.Where(p => p.CategoryId == query.CategoryId.Value);
        }

        if (!string.IsNullOrWhiteSpace(query.StockStatus))
        {
            switch (query.StockStatus.Trim().ToLowerInvariant())
            {
                case "low":
                    productsQuery = productsQuery.Where(p => p.Quantity > 0 && p.Quantity <= p.MinStockThreshold);
                    break;
                case "out":
                    productsQuery = productsQuery.Where(p => p.Quantity == 0);
                    break;
                case "alert":
                    productsQuery = productsQuery.Where(p => p.Quantity <= p.MinStockThreshold);
                    break;
            }
        }

        productsQuery = (query.SortBy?.Trim().ToLowerInvariant()) switch
        {
            "stock_asc" => productsQuery.OrderBy(p => p.Quantity).ThenBy(p => p.Name),
            "stock_desc" => productsQuery.OrderByDescending(p => p.Quantity).ThenBy(p => p.Name),
            "price_desc" => productsQuery.OrderByDescending(p => p.PurchasePrice).ThenBy(p => p.Name),
            "price_asc" => productsQuery.OrderBy(p => p.PurchasePrice).ThenBy(p => p.Name),
            "updated" => productsQuery.OrderByDescending(p => p.UpdatedAt),
            _ => productsQuery.OrderBy(p => p.Name)
        };

        var totalCount = await productsQuery.CountAsync(ct);
        var items = await productsQuery
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(p => new ProductDto
            {
                Id = p.Id,
                Name = p.Name,
                Sku = p.Sku,
                Description = p.Description,
                CategoryId = p.CategoryId,
                CategoryName = p.Category.Name,
                CategoryIconKey = p.Category.IconKey,
                Quantity = p.Quantity,
                Unit = p.Unit,
                MinStockThreshold = p.MinStockThreshold,
                PurchasePrice = p.PurchasePrice,
                SellingPrice = p.SellingPrice,
                ImageUrl = p.ImageUrl,
                IsLowStock = p.Quantity > 0 && p.Quantity <= p.MinStockThreshold,
                IsOutOfStock = p.Quantity == 0,
                CreatedAt = p.CreatedAt,
                UpdatedAt = p.UpdatedAt
            })
            .ToListAsync(ct);

        return new PagedResult<ProductDto>
        {
            Items = items,
            TotalCount = totalCount,
            Page = page,
            PageSize = pageSize
        };
    }

    public async Task<ProductDto> GetByIdAsync(int id, CancellationToken ct = default)
    {
        var product = await _context.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Where(p => p.Id == id && !p.IsDeleted)
            .Select(p => new ProductDto
            {
                Id = p.Id,
                Name = p.Name,
                Sku = p.Sku,
                Description = p.Description,
                CategoryId = p.CategoryId,
                CategoryName = p.Category.Name,
                CategoryIconKey = p.Category.IconKey,
                Quantity = p.Quantity,
                Unit = p.Unit,
                MinStockThreshold = p.MinStockThreshold,
                PurchasePrice = p.PurchasePrice,
                SellingPrice = p.SellingPrice,
                ImageUrl = p.ImageUrl,
                IsLowStock = p.Quantity > 0 && p.Quantity <= p.MinStockThreshold,
                IsOutOfStock = p.Quantity == 0,
                CreatedAt = p.CreatedAt,
                UpdatedAt = p.UpdatedAt
            })
            .FirstOrDefaultAsync(ct);

        return product ?? throw new NotFoundException("Produk tidak ditemukan.");
    }

    public async Task<ProductDto> CreateAsync(CreateProductRequest request, CancellationToken ct = default)
    {
        var normalizedSku = request.Sku.Trim().ToUpperInvariant();
        var skuExists = await _context.Products.AnyAsync(p => !p.IsDeleted && p.Sku.ToUpper() == normalizedSku, ct);
        if (skuExists)
        {
            throw new ConflictException($"SKU '{normalizedSku}' sudah digunakan oleh produk lain.");
        }

        var categoryExists = await _context.Categories.AnyAsync(c => c.Id == request.CategoryId, ct);
        if (!categoryExists)
        {
            throw new NotFoundException("Kategori yang dipilih tidak ditemukan.");
        }

        var now = DateTime.UtcNow;
        var entity = new Product
        {
            Name = request.Name.Trim(),
            Sku = normalizedSku,
            Description = request.Description?.Trim(),
            CategoryId = request.CategoryId,
            Quantity = request.Quantity,
            Unit = string.IsNullOrWhiteSpace(request.Unit) ? "unit" : request.Unit.Trim(),
            MinStockThreshold = request.MinStockThreshold,
            PurchasePrice = request.PurchasePrice,
            SellingPrice = request.SellingPrice,
            ImageUrl = request.ImageUrl?.Trim(),
            IsDeleted = false,
            CreatedAt = now,
            UpdatedAt = now
        };

        _context.Products.Add(entity);
        await _context.SaveChangesAsync(ct);

        return await GetByIdAsync(entity.Id, ct);
    }

    public async Task<ProductDto> UpdateAsync(int id, UpdateProductRequest request, CancellationToken ct = default)
    {
        var entity = await _context.Products.FirstOrDefaultAsync(p => p.Id == id && !p.IsDeleted, ct)
            ?? throw new NotFoundException("Produk tidak ditemukan.");

        var normalizedSku = request.Sku.Trim().ToUpperInvariant();
        var skuExists = await _context.Products.AnyAsync(
            p => !p.IsDeleted && p.Id != id && p.Sku.ToUpper() == normalizedSku, ct);
        if (skuExists)
        {
            throw new ConflictException($"SKU '{normalizedSku}' sudah digunakan oleh produk lain.");
        }

        var categoryExists = await _context.Categories.AnyAsync(c => c.Id == request.CategoryId, ct);
        if (!categoryExists)
        {
            throw new NotFoundException("Kategori yang dipilih tidak ditemukan.");
        }

        entity.Name = request.Name.Trim();
        entity.Sku = normalizedSku;
        entity.Description = request.Description?.Trim();
        entity.CategoryId = request.CategoryId;
        entity.Quantity = request.Quantity;
        entity.Unit = string.IsNullOrWhiteSpace(request.Unit) ? "unit" : request.Unit.Trim();
        entity.MinStockThreshold = request.MinStockThreshold;
        entity.PurchasePrice = request.PurchasePrice;
        entity.SellingPrice = request.SellingPrice;
        entity.ImageUrl = request.ImageUrl?.Trim();
        entity.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync(ct);
        return await GetByIdAsync(entity.Id, ct);
    }

    public async Task DeleteAsync(int id, CancellationToken ct = default)
    {
        var entity = await _context.Products.FirstOrDefaultAsync(p => p.Id == id && !p.IsDeleted, ct)
            ?? throw new NotFoundException("Produk tidak ditemukan.");

        var hasTransactions = await _context.InventoryTransactions.AnyAsync(t => t.ProductId == id, ct);
        if (hasTransactions)
        {
            // Soft delete to preserve immutable transaction audit logs.
            entity.IsDeleted = true;
            entity.UpdatedAt = DateTime.UtcNow;
        }
        else
        {
            _context.Products.Remove(entity);
        }

        await _context.SaveChangesAsync(ct);
    }
}
