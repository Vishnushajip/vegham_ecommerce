import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../connectivity/connectivity_service.dart';
import '../session/session_service.dart';

class PaginatedPayload<T> {
  const PaginatedPayload({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<T> items;
  final String? nextCursor;
  final bool hasMore;
}

class ApiClient {
  ApiClient(this._ref) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.extra['startMs'] = DateTime.now().millisecondsSinceEpoch;
          final requiresAuth = options.extra['requiresAuth'] != false;
          if (requiresAuth) {
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              try {
                final token = await user.getIdToken();
                if (token != null && token.isNotEmpty) {
                  options.headers['Authorization'] = 'Bearer $token';
                }
              } catch (_) {}
            }
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final startMs = response.requestOptions.extra['startMs'] as int?;
          if (startMs != null) {
            final elapsed = DateTime.now().millisecondsSinceEpoch - startMs;
            _ref.read(connectivityProvider.notifier).reportSlowNetwork(
                  elapsed > AppConfig.slowNetworkThreshold.inMilliseconds,
                );
          }
          handler.next(response);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final requiresAuth =
              error.requestOptions.extra['requiresAuth'] != false;
          final isAuthEndpoint =
              error.requestOptions.path.startsWith('/auth/register-owner');
          if (status == 401 && requiresAuth && !isAuthEndpoint) {
            await _ref.read(sessionServiceProvider).handleUnauthorized();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Ref _ref;
  late final Dio _dio;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    bool requiresAuth = true,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(
          headers: headers,
          extra: {'requiresAuth': requiresAuth},
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    return _request(
      () => _dio.patch<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool requiresAuth = true,
  }) async {
    return _request(
      () => _dio.delete<Map<String, dynamic>>(
        path,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      ),
    );
  }

  Future<Map<String, dynamic>> _request(
    Future<Response<Map<String, dynamic>>> Function() runner,
  ) async {
    try {
      final response = await runner();
      final body = response.data;
      if (body == null) {
        throw const AppException(message: 'Empty response from server.');
      }
      return body;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(message: 'An unexpected error occurred.');
    }
  }

  AppException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.cancel) {
      return const AppException(
        message: 'Request cancelled.',
        errorCode: 'CANCELLED',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AppException(
        message: 'Connection timed out. Please try again.',
        errorCode: 'TIMEOUT',
      );
    }
    if (e.type == DioExceptionType.connectionError) {
      return const AppException(
        message: 'Unable to reach the server. Check your internet connection.',
        errorCode: 'NO_INTERNET',
      );
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;
    String message = 'Request failed. Please try again.';
    String errorCode = 'API_ERROR';

    if (data is Map) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        message = data['message'] as String;
      }
      if (data['errorCode'] is String) {
        errorCode = data['errorCode'] as String;
      }
    } else if (status == 401) {
      message = 'Unauthorized. Please sign in again.';
      errorCode = 'UNAUTHORIZED';
    } else if (status == 403) {
      message = 'You do not have permission for this action.';
      errorCode = 'FORBIDDEN';
    } else if (status == 429) {
      message = 'Too many requests. Please wait a moment and try again.';
      errorCode = 'RATE_LIMITED';
    }

    return AppException(
      message: message,
      statusCode: status,
      errorCode: errorCode,
    );
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref));
