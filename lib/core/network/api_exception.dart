import 'package:dio/dio.dart';

/// A user-presentable error raised by the data layer.
///
/// FastAPI returns errors as `{"detail": "..."}` (a string) or, for request
/// validation, `{"detail": [{"msg": "...", ...}]}`. This normalises both into
/// a single message we can show in the UI.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;

  factory ApiException.fromDio(DioException e) {
    final response = e.response;

    if (response != null) {
      final message = _extractDetail(response.data) ??
          _defaultForStatus(response.statusCode);
      return ApiException(message, statusCode: response.statusCode);
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('The server took too long to respond.');
      case DioExceptionType.connectionError:
        return ApiException(
            'Could not reach the server. Check your connection and try again.');
      default:
        return ApiException('Something went wrong. Please try again.');
    }
  }

  static String? _extractDetail(dynamic data) {
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) return first['msg'] as String;
      }
    }
    return null;
  }

  static String _defaultForStatus(int? status) {
    switch (status) {
      case 400:
      case 401:
      case 403:
        return 'Invalid request. Please check your details and try again.';
      case 500:
        return 'Server error. Please try again later.';
      default:
        return 'Request failed${status != null ? ' ($status)' : ''}.';
    }
  }
}
