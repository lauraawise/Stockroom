using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Data;
using Stockroom.Api.DTOs.Auth;
using Stockroom.Api.Exceptions;
using Stockroom.Api.Interfaces;
using Stockroom.Api.Models;

namespace Stockroom.Api.Services;

/// <summary>
/// Handles user authentication, registration, password reset, and profile updates.
/// </summary>
public class AuthService : IAuthService
{
    private readonly StockroomDbContext _context;
    private readonly IPasswordHasher<User> _passwordHasher;
    private readonly IJwtTokenGenerator _tokenGenerator;
    private readonly IHostEnvironment _environment;

    public AuthService(
        StockroomDbContext context,
        IPasswordHasher<User> passwordHasher,
        IJwtTokenGenerator tokenGenerator,
        IHostEnvironment environment)
    {
        _context = context;
        _passwordHasher = passwordHasher;
        _tokenGenerator = tokenGenerator;
        _environment = environment;
    }

    public async Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);

        if (user is null || !user.IsActive)
        {
            throw new UnauthorizedException("Email atau kata sandi salah.");
        }

        var verifyResult = _passwordHasher.VerifyHashedPassword(user, user.PasswordHash, request.Password);
        if (verifyResult == PasswordVerificationResult.Failed)
        {
            throw new UnauthorizedException("Email atau kata sandi salah.");
        }

        if (verifyResult == PasswordVerificationResult.SuccessRehashNeeded)
        {
            user.PasswordHash = _passwordHasher.HashPassword(user, request.Password);
            user.UpdatedAt = DateTime.UtcNow;
            await _context.SaveChangesAsync(ct);
        }

        return BuildAuthResponse(user);
    }

    public async Task<AuthResponse> RegisterAsync(RegisterRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var exists = await _context.Users.AnyAsync(u => u.Email == normalizedEmail, ct);
        if (exists)
        {
            throw new ConflictException("Email sudah terdaftar. Gunakan email lain atau masuk ke akun Anda.");
        }

        var fullName = request.FullName.Trim();
        var now = DateTime.UtcNow;

        var user = new User
        {
            FullName = fullName,
            Email = normalizedEmail,
            Role = string.IsNullOrWhiteSpace(request.Role) ? "Staff" : request.Role.Trim(),
            AvatarInitials = ComputeInitials(fullName),
            IsActive = true,
            CreatedAt = now,
            UpdatedAt = now
        };
        user.PasswordHash = _passwordHasher.HashPassword(user, request.Password);

        _context.Users.Add(user);
        await _context.SaveChangesAsync(ct);

        return BuildAuthResponse(user);
    }

    public async Task<ForgotPasswordResponse> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);

        if (user is null)
        {
            return new ForgotPasswordResponse
            {
                Message = "Jika email terdaftar, kode reset kata sandi telah dibuat."
            };
        }

        var resetCode = Random.Shared.Next(100000, 999999).ToString();
        user.PasswordResetCode = resetCode;
        user.PasswordResetExpiresAt = DateTime.UtcNow.AddMinutes(15);
        user.UpdatedAt = DateTime.UtcNow;
        await _context.SaveChangesAsync(ct);

        return new ForgotPasswordResponse
        {
            Message = "Kode reset kata sandi berlaku selama 15 menit.",
            DevResetCode = _environment.IsDevelopment() ? resetCode : null
        };
    }

    public async Task ResetPasswordAsync(ResetPasswordRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);

        if (user is null ||
            string.IsNullOrWhiteSpace(user.PasswordResetCode) ||
            user.PasswordResetCode != request.ResetCode.Trim() ||
            user.PasswordResetExpiresAt is null ||
            user.PasswordResetExpiresAt < DateTime.UtcNow)
        {
            throw new BadRequestException("Kode reset tidak valid atau sudah kedaluwarsa.");
        }

        user.PasswordHash = _passwordHasher.HashPassword(user, request.NewPassword);
        user.PasswordResetCode = null;
        user.PasswordResetExpiresAt = null;
        user.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync(ct);
    }

    public async Task<UserProfileDto> GetProfileAsync(int userId, CancellationToken ct = default)
    {
        var user = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("Pengguna tidak ditemukan.");
        return MapProfile(user);
    }

    public async Task<UserProfileDto> UpdateProfileAsync(int userId, UpdateProfileRequest request, CancellationToken ct = default)
    {
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("Pengguna tidak ditemukan.");

        var normalizedEmail = request.Email.Trim().ToLowerInvariant();
        var emailInUse = await _context.Users.AnyAsync(u => u.Email == normalizedEmail && u.Id != userId, ct);
        if (emailInUse)
        {
            throw new ConflictException("Email sudah digunakan oleh pengguna lain.");
        }

        user.FullName = request.FullName.Trim();
        user.Email = normalizedEmail;
        user.AvatarInitials = ComputeInitials(user.FullName);
        user.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync(ct);
        return MapProfile(user);
    }

    public async Task ChangePasswordAsync(int userId, ChangePasswordRequest request, CancellationToken ct = default)
    {
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("Pengguna tidak ditemukan.");

        var verifyResult = _passwordHasher.VerifyHashedPassword(user, user.PasswordHash, request.CurrentPassword);
        if (verifyResult == PasswordVerificationResult.Failed)
        {
            throw new BadRequestException("Kata sandi saat ini tidak sesuai.");
        }

        user.PasswordHash = _passwordHasher.HashPassword(user, request.NewPassword);
        user.UpdatedAt = DateTime.UtcNow;
        await _context.SaveChangesAsync(ct);
    }

    private AuthResponse BuildAuthResponse(User user)
    {
        var (token, expiresAt) = _tokenGenerator.GenerateToken(user);
        return new AuthResponse
        {
            Token = token,
            ExpiresAt = expiresAt,
            User = MapProfile(user)
        };
    }

    private static UserProfileDto MapProfile(User user) => new()
    {
        Id = user.Id,
        FullName = user.FullName,
        Email = user.Email,
        Role = user.Role,
        AvatarInitials = user.AvatarInitials,
        CreatedAt = user.CreatedAt
    };

    private static string ComputeInitials(string fullName)
    {
        var parts = fullName.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length == 0) return "ST";
        if (parts.Length == 1) return parts[0][..Math.Min(2, parts[0].Length)].ToUpperInvariant();
        return $"{char.ToUpperInvariant(parts[0][0])}{char.ToUpperInvariant(parts[^1][0])}";
    }
}
