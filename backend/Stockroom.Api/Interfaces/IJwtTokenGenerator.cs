using Stockroom.Api.Models;

namespace Stockroom.Api.Interfaces;

public interface IJwtTokenGenerator
{
    (string Token, DateTime ExpiresAt) GenerateToken(User user);
}
