import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Shared Dio instance for talking to the SmartLock backend.
///
/// An interceptor attaches the stored access token to every request, so
/// authenticated endpoints (e.g. `/auth/me`) work without per-call wiring.
final dioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      // We handle non-2xx responses ourselves via ApiException.
      validateStatus: (status) => status != null && status < 400,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.readAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      // On a 401 from an authenticated endpoint, try once to exchange the
      // stored refresh token for a new access token and replay the request.
      onError: (error, handler) async {
        final isUnauthorized = error.response?.statusCode == 401;
        final path = error.requestOptions.path;
        final isAuthRoute = path.startsWith('/auth/');
        if (!isUnauthorized || isAuthRoute) {
          return handler.next(error);
        }

        final refreshToken = await tokenStorage.readRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          return handler.next(error);
        }

        try {
          final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
          final res = await refreshDio.post(
            '/auth/refresh',
            data: {'refresh_token': refreshToken},
          );
          final data = res.data as Map<String, dynamic>;
          await tokenStorage.saveTokens(
            accessToken: data['access_token'] as String,
            refreshToken: data['refresh_token'] as String,
          );

          final retryOptions = error.requestOptions
            ..headers['Authorization'] = 'Bearer ${data['access_token']}';
          final retryResponse = await dio.fetch(retryOptions);
          return handler.resolve(retryResponse);
        } catch (_) {
          await tokenStorage.clear();
          return handler.next(error);
        }
      },
    ),
  );

  return dio;
});
