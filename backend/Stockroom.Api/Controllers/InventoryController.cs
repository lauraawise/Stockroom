using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Inventory;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Interfaces;

namespace Stockroom.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/inventory")]
public class InventoryController : ControllerBase
{
    private readonly IInventoryService _inventoryService;

    public InventoryController(IInventoryService inventoryService)
    {
        _inventoryService = inventoryService;
    }

    [HttpPost("stock-in")]
    public async Task<ActionResult<ApiResponse<TransactionDto>>> StockIn(
        [FromBody] StockMovementRequest request,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var tx = await _inventoryService.RecordStockInAsync(userId, request, ct);
        return StatusCode(StatusCodes.Status201Created,
            ApiResponse<TransactionDto>.Ok(tx, "Stok masuk berhasil dicatat."));
    }

    [HttpPost("stock-out")]
    public async Task<ActionResult<ApiResponse<TransactionDto>>> StockOut(
        [FromBody] StockMovementRequest request,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var tx = await _inventoryService.RecordStockOutAsync(userId, request, ct);
        return StatusCode(StatusCodes.Status201Created,
            ApiResponse<TransactionDto>.Ok(tx, "Stok keluar berhasil dicatat."));
    }

    [HttpGet("transactions")]
    public async Task<ActionResult<ApiResponse<PagedResult<TransactionDto>>>> GetTransactions(
        [FromQuery] TransactionQueryParams query,
        CancellationToken ct)
    {
        var result = await _inventoryService.GetTransactionsAsync(query, ct);
        return Ok(ApiResponse<PagedResult<TransactionDto>>.Ok(result));
    }

    [HttpGet("transactions/{id:int}")]
    public async Task<ActionResult<ApiResponse<TransactionDto>>> GetTransactionById(int id, CancellationToken ct)
    {
        var tx = await _inventoryService.GetTransactionByIdAsync(id, ct);
        return Ok(ApiResponse<TransactionDto>.Ok(tx));
    }

    private int GetCurrentUserId()
    {
        var claim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!int.TryParse(claim, out var userId))
        {
            throw new UnauthorizedException("Token pengguna tidak valid.");
        }
        return userId;
    }
}
