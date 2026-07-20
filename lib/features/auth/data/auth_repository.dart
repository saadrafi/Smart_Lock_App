import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/app_user.dart';

/// Talks to the backend `/auth/*` endpoints and owns token persistence.
class AuthRepository {
  AuthRepository(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  /// Registers a new user. The backend emails a 6-digit verification code;
  /// no tokens are issued until the email is verified.
  Future<void> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    await _post('/auth/signup', {
      'name': name,
      'email': email,
      'password': password,
    });
  }

  /// Confirms the email with the 6-digit code and stores the returned tokens.
  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    final data = await _post('/auth/verify-email', {
      'email': email,
      'code': code,
    });
    await _persistTokens(data);
  }

  /// Requests a fresh verification code be emailed.
  Future<void> resendCode({required String email}) async {
    await _post('/auth/resend-code', {'email': email});
  }

  /// Authenticates and stores the returned tokens.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    final data = await _post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _persistTokens(data);
  }

  /// Fetches the current user using the stored access token.
  Future<AppUser> me() async {
    try {
      final res = await _dio.get('/auth/me');
      return AppUser.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// If a valid session is stored, returns the user; otherwise clears any
  /// stale tokens and returns null. Used on app launch.
  Future<AppUser?> restoreSession() async {
    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      return await me();
    } on ApiException {
      await _tokenStorage.clear();
      return null;
    }
  }

  Future<void> logout() => _tokenStorage.clear();

  /// Requests a password-reset code be emailed.
  Future<void> forgotPassword({required String email}) async {
    await _post('/auth/forgot-password', {'email': email});
  }

  /// Confirms the 6-digit reset code and returns a short-lived reset token
  /// that authorizes setting a new password.
  Future<String> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final data = await _post('/auth/verify-reset-code', {
      'email': email,
      'code': code,
    });
    return data['reset_token'] as String;
  }

  /// Sets a new password using the token from [verifyResetCode].
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    await _post('/auth/reset-password', {
      'reset_token': resetToken,
      'new_password': newPassword,
    });
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _dio.post(path, data: body);
      return (res.data as Map?)?.cast<String, dynamic>() ?? const {};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> _persistTokens(Map<String, dynamic> data) async {
    await _tokenStorage.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(dioProvider),
    ref.watch(tokenStorageProvider),
  );
});
