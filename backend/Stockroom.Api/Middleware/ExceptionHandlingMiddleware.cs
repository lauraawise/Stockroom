using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.Exceptions;

namespace Stockroom.Api.Middleware;

/// <summary>
/// Catches domain, validation, and database exceptions and formats uniform JSON error responses.
/// </summary>
public class ExceptionHandlingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionHandlingMiddleware> _logger;

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    public ExceptionHandlingMiddleware(RequestDelegate next, ILogger<ExceptionHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (AppException ex)
        {
            await WriteErrorAsync(context, ex.StatusCode, ex.Message);
        }
        catch (DbUpdateException ex)
        {
            _logger.LogWarning(ex, "Database constraint violation");
            await WriteErrorAsync(
                context,
                StatusCodes.Status409Conflict,
                "Operasi gagal karena melanggar aturan integritas data (duplikasi atau relasi aktif).");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled server exception");
            await WriteErrorAsync(
                context,
                StatusCodes.Status500InternalServerError,
                "Terjadi kesalahan internal pada server.");
        }
    }

    private static async Task WriteErrorAsync(HttpContext context, int statusCode, string message)
    {
        context.Response.ContentType = "application/json";
        context.Response.StatusCode = statusCode;
        var payload = ApiResponse<object>.Fail(message);
        await context.Response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
    }
}
