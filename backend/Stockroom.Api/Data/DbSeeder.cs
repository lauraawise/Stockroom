using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Models;

namespace Stockroom.Api.Data;

/// <summary>
/// Populates initial categories, demo admin account, products, and sample stock history
/// when the database is empty.
/// </summary>
public static class DbSeeder
{
    public static async Task SeedAsync(StockroomDbContext context, IPasswordHasher<User> passwordHasher)
    {
        if (await context.Users.AnyAsync())
        {
            return;
        }

        var now = DateTime.UtcNow;

        var admin = new User
        {
            FullName = "Admin Gudang",
            Email = "admin@stockroom.id",
            Role = "Admin",
            AvatarInitials = "AG",
            IsActive = true,
            CreatedAt = now,
            UpdatedAt = now
        };
        admin.PasswordHash = passwordHasher.HashPassword(admin, "Stockroom123!");

        context.Users.Add(admin);
        await context.SaveChangesAsync();

        var elektronik = new Category
        {
            Name = "Elektronik",
            Description = "Perangkat keras, laptop, aksesori komputer, dan periferal.",
            IconKey = "devices",
            CreatedAt = now,
            UpdatedAt = now
        };
        var atk = new Category
        {
            Name = "ATK",
            Description = "Alat tulis kantor, kertas, tinta printer, dan perlengkapan dokumen.",
            IconKey = "edit_note",
            CreatedAt = now,
            UpdatedAt = now
        };
        var perlengkapan = new Category
        {
            Name = "Perlengkapan",
            Description = "Furnitur kerja, rak penyimpanan, dan perlengkapan operasional.",
            IconKey = "chair",
            CreatedAt = now,
            UpdatedAt = now
        };
        var kemasan = new Category
        {
            Name = "Kemasan & Logistik",
            Description = "Kardus pengiriman, lakban, bubble wrap, dan label barcode.",
            IconKey = "local_shipping",
            CreatedAt = now,
            UpdatedAt = now
        };

        context.Categories.AddRange(elektronik, atk, perlengkapan, kemasan);
        await context.SaveChangesAsync();

        var products = new List<Product>
        {
            new()
            {
                Name = "Laptop Lenovo ThinkPad E14",
                Sku = "PRD-1001",
                Description = "Laptop operasional tim dengan prosesor Core i5 dan RAM 16GB.",
                CategoryId = elektronik.Id,
                Quantity = 18,
                Unit = "unit",
                MinStockThreshold = 5,
                PurchasePrice = 12500000m,
                SellingPrice = 14200000m,
                CreatedAt = now.AddDays(-14),
                UpdatedAt = now.AddDays(-1)
            },
            new()
            {
                Name = "Mouse Wireless Logitech M331",
                Sku = "PRD-1002",
                Description = "Mouse nirkabel silent click untuk workstation.",
                CategoryId = elektronik.Id,
                Quantity = 4,
                Unit = "unit",
                MinStockThreshold = 8,
                PurchasePrice = 185000m,
                SellingPrice = 245000m,
                CreatedAt = now.AddDays(-12),
                UpdatedAt = now.AddDays(-1)
            },
            new()
            {
                Name = "Kertas A4 Premium 80gsm",
                Sku = "PRD-1003",
                Description = "Kertas HVS A4 isi 500 lembar per rim.",
                CategoryId = atk.Id,
                Quantity = 32,
                Unit = "rim",
                MinStockThreshold = 10,
                PurchasePrice = 58000m,
                SellingPrice = 72000m,
                CreatedAt = now.AddDays(-10),
                UpdatedAt = now.AddDays(-2)
            },
            new()
            {
                Name = "Tinta Printer Hitam Epson 003",
                Sku = "PRD-1004",
                Description = "Botol tinta refill original 65ml warna hitam.",
                CategoryId = atk.Id,
                Quantity = 2,
                Unit = "botol",
                MinStockThreshold = 6,
                PurchasePrice = 85000m,
                SellingPrice = 110000m,
                CreatedAt = now.AddDays(-9),
                UpdatedAt = now.AddDays(-1)
            },
            new()
            {
                Name = "Kursi Kerja Ergonomis",
                Sku = "PRD-1005",
                Description = "Kursi kantor sandaran jaring dengan penyangga pinggang.",
                CategoryId = perlengkapan.Id,
                Quantity = 11,
                Unit = "unit",
                MinStockThreshold = 3,
                PurchasePrice = 1750000m,
                SellingPrice = 2150000m,
                CreatedAt = now.AddDays(-8),
                UpdatedAt = now.AddDays(-3)
            },
            new()
            {
                Name = "Keyboard Mechanical Keychron",
                Sku = "PRD-1006",
                Description = "Keyboard wireless hot-swappable layout 75%.",
                CategoryId = elektronik.Id,
                Quantity = 0,
                Unit = "unit",
                MinStockThreshold = 4,
                PurchasePrice = 980000m,
                SellingPrice = 1250000m,
                CreatedAt = now.AddDays(-7),
                UpdatedAt = now.AddDays(-2)
            },
            new()
            {
                Name = "Kardus Packing 40x30x25 cm",
                Sku = "PRD-1007",
                Description = "Kardus double wall untuk pengiriman paket gudang.",
                CategoryId = kemasan.Id,
                Quantity = 45,
                Unit = "pcs",
                MinStockThreshold = 20,
                PurchasePrice = 14000m,
                SellingPrice = 18000m,
                CreatedAt = now.AddDays(-6),
                UpdatedAt = now.AddDays(-1)
            }
        };

        context.Products.AddRange(products);
        await context.SaveChangesAsync();

        var transactions = new List<InventoryTransaction>
        {
            new()
            {
                TransactionCode = "TRX-20261201-001",
                ProductId = products[0].Id,
                Type = TransactionType.StockIn,
                Quantity = 10,
                PreviousStock = 8,
                UpdatedStock = 18,
                TransactionDate = now.AddDays(-3),
                PartnerName = "PT Distribusi Teknologi Nusantara",
                Notes = "Restok batch Q4 untuk pengadaan kantor",
                UserId = admin.Id,
                CreatedAt = now.AddDays(-3)
            },
            new()
            {
                TransactionCode = "TRX-20261201-002",
                ProductId = products[1].Id,
                Type = TransactionType.StockOut,
                Quantity = 5,
                PreviousStock = 9,
                UpdatedStock = 4,
                TransactionDate = now.AddDays(-2),
                PartnerName = "Divisi Operasional",
                Notes = "Distribusi perlengkapan tim baru",
                UserId = admin.Id,
                CreatedAt = now.AddDays(-2)
            },
            new()
            {
                TransactionCode = "TRX-20261202-003",
                ProductId = products[2].Id,
                Type = TransactionType.StockIn,
                Quantity = 20,
                PreviousStock = 12,
                UpdatedStock = 32,
                TransactionDate = now.AddDays(-1),
                PartnerName = "CV Sinar Kertas",
                Notes = "Pengiriman rutin bulanan ATK",
                UserId = admin.Id,
                CreatedAt = now.AddDays(-1)
            },
            new()
            {
                TransactionCode = "TRX-20261203-004",
                ProductId = products[3].Id,
                Type = TransactionType.StockOut,
                Quantity = 4,
                PreviousStock = 6,
                UpdatedStock = 2,
                TransactionDate = now.AddHours(-12),
                PartnerName = "Tim Administrasi",
                Notes = "Penggantian tinta printer lantai 2",
                UserId = admin.Id,
                CreatedAt = now.AddHours(-12)
            },
            new()
            {
                TransactionCode = "TRX-20261204-005",
                ProductId = products[6].Id,
                Type = TransactionType.StockIn,
                Quantity = 25,
                PreviousStock = 20,
                UpdatedStock = 45,
                TransactionDate = now.AddHours(-4),
                PartnerName = "PT Kemas Jaya",
                Notes = "Tambahan stok kemasan pengiriman",
                UserId = admin.Id,
                CreatedAt = now.AddHours(-4)
            },
            new()
            {
                TransactionCode = "TRX-20261204-006",
                ProductId = products[5].Id,
                Type = TransactionType.StockOut,
                Quantity = 3,
                PreviousStock = 3,
                UpdatedStock = 0,
                TransactionDate = now.AddHours(-2),
                PartnerName = "Tim Engineering",
                Notes = "Penyerahan unit workstation baru",
                UserId = admin.Id,
                CreatedAt = now.AddHours(-2)
            }
        };

        context.InventoryTransactions.AddRange(transactions);
        await context.SaveChangesAsync();
    }
}
