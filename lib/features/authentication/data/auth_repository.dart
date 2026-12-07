import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../domain/user_profile.dart';

/// Repositori komunikasi endpoint autentikasi dan profil pengguna.
class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _client.post(
      ApiConstants.login,
      authenticated: false,
      body: {'email': email.trim(), 'password': password},
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await _client.post(
      ApiConstants.register,
      authenticated: false,
      body: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return AuthSession.fromJson(data as Map<String, dynamic>);
  }

  Future<({String message, String? devResetCode})> forgotPassword({
    required String email,
  }) async {
    final data = await _client.post(
      ApiConstants.forgotPassword,
      authenticated: false,
      body: {'email': email.trim()},
    ) as Map<String, dynamic>;
    return (
      message: data['message']?.toString() ?? 'Kode reset telah dibuat.',
      devResetCode: data['devResetCode']?.toString(),
    );
  }

  Future<void> resetPassword({
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    await _client.post(
      ApiConstants.resetPassword,
      authenticated: false,
      body: {
        'email': email.trim(),
        'resetCode': resetCode.trim(),
        'newPassword': newPassword,
      },
    );
  }

  Future<UserProfile> getProfile() async {
    final data = await _client.get(ApiConstants.profile);
    return UserProfile.fromJson(data as Map<String, dynamic>);
  }

  Future<UserProfile> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final data = await _client.put(
      ApiConstants.profile,
      body: {'fullName': fullName.trim(), 'email': email.trim()},
    );
    return UserProfile.fromJson(data as Map<String, dynamic>);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.put(
      ApiConstants.changePassword,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}
