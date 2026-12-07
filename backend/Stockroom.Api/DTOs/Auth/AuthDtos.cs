using System.ComponentModel.DataAnnotations;

namespace Stockroom.Api.DTOs.Auth;

public class LoginRequest
{
    [Required(ErrorMessage = "Email wajib diisi.")]
    [EmailAddress(ErrorMessage = "Format email tidak valid.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Kata sandi wajib diisi.")]
    public string Password { get; set; } = string.Empty;
}

public class RegisterRequest
{
    [Required(ErrorMessage = "Nama lengkap wajib diisi.")]
    [StringLength(120, MinimumLength = 2, ErrorMessage = "Nama minimal 2 karakter.")]
    public string FullName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email wajib diisi.")]
    [EmailAddress(ErrorMessage = "Format email tidak valid.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Kata sandi wajib diisi.")]
    [MinLength(6, ErrorMessage = "Kata sandi minimal 6 karakter.")]
    public string Password { get; set; } = string.Empty;

    [StringLength(32)]
    public string? Role { get; set; }
}

public class ForgotPasswordRequest
{
    [Required(ErrorMessage = "Email wajib diisi.")]
    [EmailAddress(ErrorMessage = "Format email tidak valid.")]
    public string Email { get; set; } = string.Empty;
}

public class ResetPasswordRequest
{
    [Required(ErrorMessage = "Email wajib diisi.")]
    [EmailAddress(ErrorMessage = "Format email tidak valid.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Kode reset wajib diisi.")]
    public string ResetCode { get; set; } = string.Empty;

    [Required(ErrorMessage = "Kata sandi baru wajib diisi.")]
    [MinLength(6, ErrorMessage = "Kata sandi baru minimal 6 karakter.")]
    public string NewPassword { get; set; } = string.Empty;
}

public class UpdateProfileRequest
{
    [Required(ErrorMessage = "Nama lengkap wajib diisi.")]
    [StringLength(120, MinimumLength = 2, ErrorMessage = "Nama minimal 2 karakter.")]
    public string FullName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email wajib diisi.")]
    [EmailAddress(ErrorMessage = "Format email tidak valid.")]
    public string Email { get; set; } = string.Empty;
}

public class ChangePasswordRequest
{
    [Required(ErrorMessage = "Kata sandi saat ini wajib diisi.")]
    public string CurrentPassword { get; set; } = string.Empty;

    [Required(ErrorMessage = "Kata sandi baru wajib diisi.")]
    [MinLength(6, ErrorMessage = "Kata sandi baru minimal 6 karakter.")]
    public string NewPassword { get; set; } = string.Empty;
}

public class UserProfileDto
{
    public int Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public string AvatarInitials { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class AuthResponse
{
    public string Token { get; set; } = string.Empty;
    public DateTime ExpiresAt { get; set; }
    public UserProfileDto User { get; set; } = new();
}

public class ForgotPasswordResponse
{
    public string Message { get; set; } = string.Empty;
    public string? DevResetCode { get; set; }
}
