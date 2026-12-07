using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Categories;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Manages product categories and enforces safe deletion rules.
/// </summary>
public class CategoryService : ICategoryService
{
    private readonly StockroomDbContext _context;

    public CategoryService(StockroomDbContext context)
    {
        _context = context;
    }

    public async Task<IReadOnlyList<CategoryDto>> GetAllAsync(string? search = null, CancellationToken ct = default)
    {
        var query = _context.Categories.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(c =>
                c.Name.ToLower().Contains(term) ||
                (c.Description != null && c.Description.ToLower().Contains(term)));
        }

        return await query
            .OrderBy(c => c.Name)
            .Select(c => new CategoryDto
            {
                Id = c.Id,
                Name = c.Name,
                Description = c.Description,
                IconKey = c.IconKey,
                ProductCount = c.Products.Count(p => !p.IsDeleted),
                CreatedAt = c.CreatedAt,
                UpdatedAt = c.UpdatedAt
            })
            .ToListAsync(ct);
    }

    public async Task<CategoryDto> GetByIdAsync(int id, CancellationToken ct = default)
    {
        var category = await _context.Categories
            .AsNoTracking()
            .Where(c => c.Id == id)
            .Select(c => new CategoryDto
            {
                Id = c.Id,
                Name = c.Name,
                Description = c.Description,
                IconKey = c.IconKey,
                ProductCount = c.Products.Count(p => !p.IsDeleted),
                CreatedAt = c.CreatedAt,
                UpdatedAt = c.UpdatedAt
            })
            .FirstOrDefaultAsync(ct);

        return category ?? throw new NotFoundException("Kategori tidak ditemukan.");
    }

    public async Task<CategoryDto> CreateAsync(CreateCategoryRequest request, CancellationToken ct = default)
    {
        var name = request.Name.Trim();
        var duplicate = await _context.Categories.AnyAsync(c => c.Name.ToLower() == name.ToLower(), ct);
        if (duplicate)
        {
            throw new ConflictException($"Kategori '{name}' sudah ada.");
        }

        var now = DateTime.UtcNow;
        var entity = new Category
        {
            Name = name,
            Description = request.Description?.Trim(),
            IconKey = string.IsNullOrWhiteSpace(request.IconKey) ? "category" : request.IconKey.Trim(),
            CreatedAt = now,
            UpdatedAt = now
        };

        _context.Categories.Add(entity);
        await _context.SaveChangesAsync(ct);

        return new CategoryDto
        {
            Id = entity.Id,
            Name = entity.Name,
            Description = entity.Description,
            IconKey = entity.IconKey,
            ProductCount = 0,
            CreatedAt = entity.CreatedAt,
            UpdatedAt = entity.UpdatedAt
        };
    }

    public async Task<CategoryDto> UpdateAsync(int id, UpdateCategoryRequest request, CancellationToken ct = default)
    {
        var entity = await _context.Categories.FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException("Kategori tidak ditemukan.");

        var name = request.Name.Trim();
        var duplicate = await _context.Categories.AnyAsync(
            c => c.Name.ToLower() == name.ToLower() && c.Id != id, ct);
        if (duplicate)
        {
            throw new ConflictException($"Kategori '{name}' sudah digunakan.");
        }

        entity.Name = name;
        entity.Description = request.Description?.Trim();
        entity.IconKey = string.IsNullOrWhiteSpace(request.IconKey) ? "category" : request.IconKey.Trim();
        entity.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync(ct);
        return await GetByIdAsync(id, ct);
    }

    public async Task DeleteAsync(int id, CancellationToken ct = default)
    {
        var entity = await _context.Categories.FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException("Kategori tidak ditemukan.");

        var activeProductsCount = await _context.Products.CountAsync(p => p.CategoryId == id && !p.IsDeleted, ct);
        if (activeProductsCount > 0)
        {
            throw new ConflictException(
                $"Kategori '{entity.Name}' masih digunakan oleh {activeProductsCount} produk. Pindahkan atau hapus produk tersebut terlebih dahulu.");
        }

        var hasArchivedProducts = await _context.Products.AnyAsync(p => p.CategoryId == id, ct);
        if (hasArchivedProducts)
        {
            throw new ConflictException(
                $"Kategori '{entity.Name}' memiliki riwayat produk terarsip untuk keperluan audit dan tidak dapat dihapus.");
        }

        _context.Categories.Remove(entity);
        await _context.SaveChangesAsync(ct);
    }
}
