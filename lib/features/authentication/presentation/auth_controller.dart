import 'package:flutter/foundation.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/token_storage.dart';
import '../data/auth_repository.dart';
import '../domain/user_profile.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Mengelola sesi autentikasi JWT, login, registrasi, dan pembaruan profil.
class AuthController extends ChangeNotifier {
  AuthController({
    required AuthRepository repository,
    required TokenStorage tokenStorage,
  })  : _repository = repository,
        _tokenStorage = tokenStorage;

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;

  AuthStatus _status = AuthStatus.unknown;
  UserProfile? _user;
  bool _isBusy = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserProfile? get user => _user;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated && _user != null;

  Future<void> restoreSession() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      _status = AuthStatus.unauthenticated;
      _user = null;
      notifyListeners();
      return;
    }

    try {
      _user = await _repository.getProfile();
      _status = AuthStatus.authenticated;
    } on UnauthorizedException {
      await _tokenStorage.clearToken();
      _user = null;
      _status = AuthStatus.unauthenticated;
    } catch (_) {
      // Jika jaringan sedang bermasalah saat startup, tetap tampilkan layar login agar aman.
      _user = null;
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    return _runAuthAction(() async {
      final session = await _repository.login(email: email, password: password);
      await _tokenStorage.saveToken(session.token);
      _user = session.user;
      _status = AuthStatus.authenticated;
    });
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return _runAuthAction(() async {
      final session = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      await _tokenStorage.saveToken(session.token);
      _user = session.user;
      _status = AuthStatus.authenticated;
    });
  }

  Future<({String message, String? devResetCode})> forgotPassword(String email) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      return await _repository.forgotPassword(email: email);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> resetPassword({
    required String email,
    required String resetCode,
    required String newPassword,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.resetPassword(
        email: email,
        resetCode: resetCode,
        newPassword: newPassword,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String fullName,
    required String email,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _repository.updateProfile(fullName: fullName, email: email);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    notifyListeners();
  }

  void handleUnauthorized() {
    if (_status == AuthStatus.unauthenticated) return;
    _tokenStorage.clearToken();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = 'Sesi login berakhir. Silakan masuk kembali.';
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
