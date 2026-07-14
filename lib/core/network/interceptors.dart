import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:collection/collection.dart';

class RequestInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.addAll({
      'Accept': 'application/json',
      'X-App-Name': 'Crop Analyzer',
      'X-Request-Timestamp': DateTime.now().toIso8601String(),
    });
    options.queryParameters['ts'] = DateTime.now().millisecondsSinceEpoch;
    if (options.data is Map<String, dynamic>) {
      (options.data as Map<String, dynamic>)['client'] = 'CropAnalyzerApp';
    }
    debugPrint('➡️ [REQUEST] ${options.method} ${options.uri}');
    handler.next(options);
  }
}

class ResponseInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final metadata = {
      'timestamp': DateTime.now().toIso8601String(),
      'status_code': response.statusCode,
      'url': response.requestOptions.uri.toString(),
    };
    if (response.data is Map<String, dynamic>) {
      response.data['metadata'] = metadata;
    }
    debugPrint('✅ [RESPONSE] ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final message = parseErrorMessage(err);
    debugPrint('❌ [ERROR] ${err.requestOptions.uri} → $message');
    handler.next(err);
  }

  String parseErrorMessage(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout) {
      return 'Connection timeout. Please try again.';
    } else if (error.type == DioExceptionType.receiveTimeout) {
      return 'Server took too long to respond.';
    } else if (error.type == DioExceptionType.sendTimeout) {
      return 'Request timed out.';
    } else if (error.type == DioExceptionType.badResponse) {
      final status = error.response?.statusCode ?? 0;
      final msg = error.response?.data?['message'] ?? 'Server error';
      return 'HTTP $status: $msg';
    } else if (error.type == DioExceptionType.connectionError) {
      return 'No internet connection.';
    } else if (error.type == DioExceptionType.cancel) {
      return 'Request cancelled.';
    } else {
      return 'Unexpected error: ${error.message}';
    }
  }
}

class AuthInterceptor extends Interceptor {
  final Future<String?> Function() getToken;
  final Future<String?> Function()? refreshToken;
  AuthInterceptor({required this.getToken, this.refreshToken});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 && refreshToken != null) {
      final newToken = await refreshToken!();
      if (newToken != null) {
        err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
        final dio = Dio();
        final retryResponse = await dio.fetch(err.requestOptions);
        return handler.resolve(retryResponse);
      }
    }
    handler.next(err);
  }
}

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('📤 [REQUEST] ${options.method} ${options.uri}');
    debugPrint('Headers: ${options.headers}');
    if (options.data != null) {
      debugPrint('Body: ${_prettyJson(options.data)}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('📥 [RESPONSE] ${response.statusCode} ${response.requestOptions.uri}');
    debugPrint('Data: ${_prettyJson(response.data)}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('⚠️ [ERROR] ${err.message}');
    handler.next(err);
  }

  String _prettyJson(dynamic data) {
    try {
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(data);
    } catch (_) {
      return data.toString();
    }
  }
}

class ConnectivityInterceptor extends Interceptor {
  final Connectivity _connectivity = Connectivity();
  final List<QueuedRequest> _queuedRequests = [];
  bool _isOnline = true;

  ConnectivityInterceptor() {
    _connectivity.onConnectivityChanged.listen((status) {
      _isOnline = status != ConnectivityResult.none;
      if (_isOnline) _processQueue();
    });
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final connectivity = await _connectivity.checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      debugPrint('📴 [OFFLINE] Queuing request: ${options.uri}');
      _queuedRequests.add(QueuedRequest(options, handler));
    } else {
      handler.next(options);
    }
  }

  void _processQueue() {
    for (final queued in _queuedRequests) {
      debugPrint('🔁 [RETRY] ${queued.options.uri}');
      queued.handler.next(queued.options);
    }
    _queuedRequests.clear();
  }
}

class QueuedRequest {
  final RequestOptions options;
  final RequestInterceptorHandler handler;
  QueuedRequest(this.options, this.handler);
}

class RateLimitInterceptor extends Interceptor {
  final int maxRequestsPerSecond;
  final Queue<DateTime> _requestTimestamps = Queue<DateTime>();

  RateLimitInterceptor({this.maxRequestsPerSecond = 5});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final now = DateTime.now();
    _requestTimestamps.addLast(now);
    _requestTimestamps.removeWhere((t) => now.difference(t).inSeconds >= 1);
    if (_requestTimestamps.length > maxRequestsPerSecond) {
      final delay = 1000 ~/ maxRequestsPerSecond;
      debugPrint('⏳ [RATE LIMIT] Delaying request by ${delay}ms');
      await Future.delayed(Duration(milliseconds: delay));
    }
    handler.next(options);
  }
}

class RetryInterceptor extends Interceptor {
  final int maxRetries;
  final int baseDelayMs;

  RetryInterceptor({this.maxRetries = 3, this.baseDelayMs = 500});

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (shouldRetry(err)) {
      for (int attempt = 1; attempt <= maxRetries; attempt++) {
        final delay = getRetryDelay(attempt);
        debugPrint('🔁 [RETRY] Attempt $attempt after ${delay}ms');
        await Future.delayed(Duration(milliseconds: delay));
        try {
          final dio = Dio();
          final response = await dio.fetch(err.requestOptions);
          return handler.resolve(response);
        } catch (_) {
          if (attempt == maxRetries) rethrow;
        }
      }
    }
    handler.next(err);
  }

  bool shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
  }

  int getRetryDelay(int attempt) => baseDelayMs * (1 << (attempt - 1));
}

class CacheInterceptor extends Interceptor {
  final Map<String, CachedResponse> _cache = {};
  final Duration cacheDuration;

  CacheInterceptor({this.cacheDuration = const Duration(minutes: 10)});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() == 'GET') {
      final key = options.uri.toString();
      final cached = _cache[key];
      if (cached != null && DateTime.now().isBefore(cached.expiry)) {
        debugPrint('📦 [CACHE HIT] ${options.uri}');
        return handler.resolve(cached.response);
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.requestOptions.method.toUpperCase() == 'GET') {
      final key = response.requestOptions.uri.toString();
      _cache[key] = CachedResponse(
        response,
        DateTime.now().add(cacheDuration),
      );
      debugPrint('💾 [CACHE STORE] ${response.requestOptions.uri}');
    }
    handler.next(response);
  }
}

class CachedResponse {
  final Response response;
  final DateTime expiry;
  CachedResponse(this.response, this.expiry);
}

class AnalyticsInterceptor extends Interceptor {
  final Map<String, int> _apiCallCount = {};
  final Map<String, int> _errorCount = {};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _apiCallCount.update(options.path, (v) => v + 1, ifAbsent: () => 1);
    options.extra['start_time'] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final startTime = response.requestOptions.extra['start_time'] as DateTime?;
    final duration = startTime != null ? DateTime.now().difference(startTime).inMilliseconds : 0;
    debugPrint('📊 [ANALYTICS] ${response.requestOptions.path} → ${duration}ms');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _errorCount.update(err.requestOptions.path, (v) => v + 1, ifAbsent: () => 1);
    debugPrint('📉 [ANALYTICS ERROR] ${err.requestOptions.path}');
    handler.next(err);
  }

  void printAnalyticsSummary() {
    debugPrint('📈 API Analytics Summary:');
    for (final entry in _apiCallCount.entries) {
      final errors = _errorCount[entry.key] ?? 0;
      debugPrint('Endpoint: ${entry.key} | Calls: ${entry.value} | Errors: $errors');
    }
  }
}