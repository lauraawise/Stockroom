using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Options;
using Stockroom.Api.Configuration;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Auth;
using Stockroom.Api.DTOs.Categories;
using Stockroom.Api.DTOs.Inventory;
using Stockroom.Api.DTOs.Products;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Models;
using Stockroom.Api.Services;
using Xunit;

namespace Stockroom.Tests;

public class InventoryBusinessRulesTests
{
    private sealed class FakeHostEnvironment : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = Environments.Development;
        public string ApplicationName { get; set; } = "Stockroom.Api";
        public string ContentRootPath { get; set; } = string.Empty;
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    private static StockroomDbContext CreateContext()
    {
        var options = new DbContextOptionsBuilder<StockroomDbContext>()
            .UseInMemoryDatabase($"StockroomTest_{Guid.NewGuid()}")
            .Options;
        return new StockroomDbContext(options);
    }

    [Fact]
    public async Task StockIn_And_StockOut_Should_UpdateQuantity_And_RejectNegativeStock()
    {
        await using var db = CreateContext();
        var hasher = new PasswordHasher<User>();
        var user = new User
        {
            FullName = "Tester",
            Email = "tester@stockroom.id",
            Role = "Admin",
            AvatarInitials = "TS"
        };
        user.PasswordHash = hasher.HashPassword(user, "Password123");
        var category = new Category { Name = "Elektronik" };
        db.Users.Add(user);
        db.Categories.Add(category);
        await db.SaveChangesAsync();

        var productService = new ProductService(db);
        var created = await productService.CreateAsync(new CreateProductRequest
        {
            Name = "Monitor 24 Inch",
            Sku = "MON-001",
            CategoryId = category.Id,
            Quantity = 10,
            Unit = "unit",
            MinStockThreshold = 3,
            PurchasePrice = 1800000m
        });

        var inventoryService = new InventoryService(db);

        // Stock In +5 -> 15
        var inTx = await inventoryService.RecordStockInAsync(user.Id, new StockMovementRequest
        {
            ProductId = created.Id,
            Quantity = 5,
            PartnerName = "PT Pemasok",
            Notes = "Restok"
        });
        Assert.Equal(10, inTx.PreviousStock);
        Assert.Equal(15, inTx.UpdatedStock);

        // Stock Out -4 -> 11
        var outTx = await inventoryService.RecordStockOutAsync(user.Id, new StockMovementRequest
        {
            ProductId = created.Id,
            Quantity = 4,
            PartnerName = "Divisi IT"
        });
        Assert.Equal(15, outTx.PreviousStock);
        Assert.Equal(11, outTx.UpdatedStock);

        // Stock Out exceeding 11 -> rejected, stock stays 11
        await Assert.ThrowsAsync<BadRequestException>(() =>
            inventoryService.RecordStockOutAsync(user.Id, new StockMovementRequest
            {
                ProductId = created.Id,
                Quantity = 12
            }));

        var reloaded = await productService.GetByIdAsync(created.Id);
        Assert.Equal(11, reloaded.Quantity);
    }

    [Fact]
    public async Task DuplicateSku_And_CategoryInUseDelete_Should_ThrowConflict()
    {
        await using var db = CreateContext();
        var categoryService = new CategoryService(db);
        var productService = new ProductService(db);

        var cat = await categoryService.CreateAsync(new CreateCategoryRequest { Name = "ATK" });
        await productService.CreateAsync(new CreateProductRequest
        {
            Name = "Kertas A4",
            Sku = "ATK-001",
            CategoryId = cat.Id,
            Quantity = 5,
            Unit = "rim",
            MinStockThreshold = 2,
            PurchasePrice = 50000m
        });

        await Assert.ThrowsAsync<ConflictException>(() =>
            productService.CreateAsync(new CreateProductRequest
            {
                Name = "Kertas F4",
                Sku = "atk-001",
                CategoryId = cat.Id,
                Quantity = 2,
                Unit = "rim",
                MinStockThreshold = 1,
                PurchasePrice = 52000m
            }));

        await Assert.ThrowsAsync<ConflictException>(() => categoryService.DeleteAsync(cat.Id));
    }

    [Fact]
    public async Task AuthService_Register_And_Login_Should_HashPassword_And_IssueJwt()
    {
        await using var db = CreateContext();
        var hasher = new PasswordHasher<User>();
        var jwt = new JwtTokenGenerator(Options.Create(new JwtSettings
        {
            Secret = "Test_Only_Signing_Key_At_Least_32_Characters_Long",
            Issuer = "Stockroom.Api",
            Audience = "Stockroom.Mobile",
            ExpirationMinutes = 60
        }));
        var auth = new AuthService(db, hasher, jwt, new FakeHostEnvironment());

        var registered = await auth.RegisterAsync(new RegisterRequest
        {
            FullName = "Budi Santoso",
            Email = "budi@stockroom.id",
            Password = "Secret123"
        });

        Assert.False(string.IsNullOrWhiteSpace(registered.Token));
        var storedUser = await db.Users.SingleAsync();
        Assert.NotEqual("Secret123", storedUser.PasswordHash);

        var loggedIn = await auth.LoginAsync(new LoginRequest
        {
            Email = "budi@stockroom.id",
            Password = "Secret123"
        });
        Assert.Equal("BS", loggedIn.User.AvatarInitials);

        await Assert.ThrowsAsync<UnauthorizedException>(() =>
            auth.LoginAsync(new LoginRequest
            {
                Email = "budi@stockroom.id",
                Password = "WrongPassword"
            }));
    }
}
