import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/config/firebase_bootstrap.dart';
import '../../core/errors/app_exception.dart';
import '../connectivity/connectivity_service.dart';
import '../security/payload_cipher.dart';
import '../session/session_service.dart';
import '../session/view_session_service.dart';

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
    final baseOptions = BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: {'Content-Type': 'application/json'},
    );
    _dio = Dio(baseOptions);
    _cipher = PayloadCipher(Dio(baseOptions));
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    );
  }

  final Ref _ref;
  late final Dio _dio;
  late final PayloadCipher _cipher;
  final Map<String, Future<Map<String, dynamic>>> _inFlightReads = {};

  static const Set<String> _viewSessionEndedErrors = {
    'VIEW_SESSION_EXPIRED',
    'VIEW_SESSION_INVALID',
  };

  static const Set<String> _sessionEndingTokenErrors = {
    'user-token-expired',
    'user-not-found',
    'user-disabled',
    'invalid-user-token',
    'requires-recent-login',
  };

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      String? token;
      final explicit = options.headers.remove('Authorization') as String?;
      if (explicit != null && explicit.startsWith('Bearer ')) {
        token = explicit.substring(7);
      } else if (options.extra['requiresAuth'] != false) {
        token = await _currentToken();
      }
      final viewSession = _ref.read(viewSessionProvider);
      if (viewSession != null && options.extra['requiresAuth'] != false) {
        options.headers[viewSessionHeader] = viewSession.token;
      }
      options.extra['plainBody'] ??= options.data;
      final sealed = await _cipher.seal(
        method: options.method,
        path: options.uri.path,
        body: options.extra['plainBody'],
        token: token,
      );
      options.headers.addAll(sealed.headers);
      options.data = sealed.body;
      options.extra['startMs'] = DateTime.now().millisecondsSinceEpoch;
      handler.next(options);
    } on AppException catch (e) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
          type: DioExceptionType.unknown,
        ),
      );
    } on DioException catch (e) {
      handler.reject(
        DioException(requestOptions: options, error: e.error, type: e.type),
      );
    }
  }

  Future<String?> _currentToken() async {
    final user = (await FirebaseBootstrap.auth()).currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } on FirebaseAuthException catch (e) {
      if (_sessionEndingTokenErrors.contains(e.code)) {
        await _ref.read(sessionServiceProvider).handleUnauthorized();
        throw const AppException(
          message: 'Your session has expired. Please sign in again.',
          statusCode: 401,
          errorCode: 'TOKEN_EXPIRED',
        );
      }
      return null;
    }
  }

  Future<void> _onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final startMs = response.requestOptions.extra['startMs'] as int?;
    if (startMs != null) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - startMs;
      _ref
          .read(connectivityProvider.notifier)
          .reportSlowNetwork(
            elapsed > AppConfig.slowNetworkThreshold.inMilliseconds,
          );
    }
    try {
      response.data = await _openIfEncrypted(response);
      handler.next(response);
    } catch (_) {
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          error: const AppException(
            message: 'Unable to read the server response.',
          ),
        ),
      );
    }
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final response = error.response;
    if (response != null) {
      try {
        response.data = await _openIfEncrypted(response);
      } catch (_) {
        response.data = null;
      }
    }

    final code = response?.data is Map
        ? (response!.data as Map)['errorCode']
        : null;
    final options = error.requestOptions;

    if (_viewSessionEndedErrors.contains(code)) {
      _ref.read(viewSessionProvider.notifier).clear();
    }

    if (code == 'KEY_ROTATED' && options.extra['keyRetried'] != true) {
      _cipher.reset();
      options.extra['keyRetried'] = true;
      _clearSealedHeaders(options);
      try {
        handler.resolve(await _dio.fetch<dynamic>(options));
      } on DioException catch (retryError) {
        handler.next(retryError);
      }
      return;
    }

    if (_isRetryable(error) && (options.extra['attempt'] ?? 0) < 2) {
      final attempt = (options.extra['attempt'] ?? 0) as int;
      options.extra['attempt'] = attempt + 1;
      await Future<void>.delayed(Duration(milliseconds: 350 * (attempt + 1)));
      _clearSealedHeaders(options);
      try {
        handler.resolve(await _dio.fetch<dynamic>(options));
      } on DioException catch (retryError) {
        handler.next(retryError);
      }
      return;
    }

    if (shouldEndSession(
      statusCode: response?.statusCode,
      requiresAuth: options.extra['requiresAuth'] != false,
      path: options.path,
    )) {
      await _ref.read(sessionServiceProvider).handleUnauthorized();
    }
    handler.next(error);
  }

  static bool shouldEndSession({
    required int? statusCode,
    required bool requiresAuth,
    required String path,
  }) {
    return statusCode == 401 &&
        requiresAuth &&
        !path.startsWith('/auth/register-owner');
  }

  bool _isRetryable(DioException error) {
    if (error.requestOptions.method != 'GET') return false;
    final status = error.response?.statusCode;
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.connectionError ||
        status == 502 ||
        status == 503 ||
        status == 504;
  }

  void _clearSealedHeaders(RequestOptions options) {
    for (final name in [
      'X-Client-Key',
      'X-Key-Id',
      'X-Timestamp',
      'X-Auth-Token',
    ]) {
      options.headers.remove(name);
    }
  }

  Future<dynamic> _openIfEncrypted(Response<dynamic> response) async {
    final data = response.data;
    if (response.headers.value('x-encrypted') == '1' && data is Map) {
      return _cipher.open(
        envelope: data,
        timestamp: response.requestOptions.headers['X-Timestamp'] as String,
      );
    }
    return data;
  }

  void warmUp() => _cipher.ensureSession().ignore();

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
    CancelToken? cancelToken,
  }) async {
    final key =
        '$path?${Uri(queryParameters: queryParameters?.map((k, v) => MapEntry(k, '$v'))).query}';
    if (cancelToken == null && _inFlightReads.containsKey(key)) {
      return _inFlightReads[key]!;
    }
    final future = _request(
      () => _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(extra: {'requiresAuth': requiresAuth}),
      ),
    );
    if (cancelToken == null) {
      _inFlightReads[key] = future;
      future.whenComplete(() => _inFlightReads.remove(key)).ignore();
    }
    return future;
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
    if (e.error is AppException) {
      return e.error! as AppException;
    }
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
