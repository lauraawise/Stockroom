using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Dashboard;
using Stockroom.Api.Interfaces;

namespace Stockroom.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/dashboard")]
public class DashboardController : ControllerBase
{
    private readonly IDashboardService _dashboardService;

    public DashboardController(IDashboardService dashboardService)
    {
        _dashboardService = dashboardService;
    }

    [HttpGet("summary")]
    public async Task<ActionResult<ApiResponse<DashboardSummaryDto>>> GetSummary(
        [FromQuery] int days = 7,
        CancellationToken ct = default)
    {
        var summary = await _dashboardService.GetSummaryAsync(days, ct);
        return Ok(ApiResponse<DashboardSummaryDto>.Ok(summary));
    }

    [HttpGet("stock-movements")]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<StockMovementChartPointDto>>>> GetStockMovements(
        [FromQuery] int days = 7,
        CancellationToken ct = default)
    {
        var points = await _dashboardService.GetStockMovementsAsync(days, ct);
        return Ok(ApiResponse<IReadOnlyList<StockMovementChartPointDto>>.Ok(points));
    }

    [HttpGet("low-stock")]
    public async Task<ActionResult<ApiResponse<IReadOnlyList<LowStockItemDto>>>> GetLowStock(
        [FromQuery] int limit = 10,
        CancellationToken ct = default)
    {
        var items = await _dashboardService.GetLowStockItemsAsync(limit, ct);
        return Ok(ApiResponse<IReadOnlyList<LowStockItemDto>>.Ok(items));
    }
}
