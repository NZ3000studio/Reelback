import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

enum TmdbErrorKind {
  unauthorized,
  rateLimited,
  network,
  server,
  client,
  parse,
  unknown,
}

/// A single error type for everything that can go wrong talking to TMDB.
class TmdbException implements Exception {
  const TmdbException(
    this.message, {
    this.statusCode,
    this.kind = TmdbErrorKind.unknown,
  });

  const TmdbException.unauthorized([
    String message = 'TMDB rejected the API token.',
  ]) : this(message, statusCode: 401, kind: TmdbErrorKind.unauthorized);

  const TmdbException.network([
    String message = "Couldn't reach TMDB. Check your connection.",
  ]) : this(message, kind: TmdbErrorKind.network);

  const TmdbException.rateLimited([
    String message = 'TMDB is rate limiting requests. Please wait a moment.',
  ]) : this(message, statusCode: 429, kind: TmdbErrorKind.rateLimited);

  final String message;
  final int? statusCode;
  final TmdbErrorKind kind;

  bool get isUnauthorized => kind == TmdbErrorKind.unauthorized;
  bool get isNetwork => kind == TmdbErrorKind.network;
  bool get isRateLimited => kind == TmdbErrorKind.rateLimited;

  @override
  String toString() => 'TmdbException(${statusCode ?? kind.name}): $message';
}

typedef TmdbSleep = Future<void> Function(Duration duration);

/// Thin, testable wrapper around dio for TMDB API v3.
///
/// - Adds the bearer token on every request (never stored in this class).
/// - Retries HTTP 429 with exponential backoff, honouring `Retry-After`.
/// - Retries transient network failures and 5xx responses.
/// - Turns every failure into [TmdbException].
class TmdbClient {
  TmdbClient({
    Dio? dio,
    required this.tokenProvider,
    this.maxRetries = 4,
    TmdbSleep? sleep,
    Random? random,
  }) : _dio = dio ?? _defaultDio(),
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  static const String baseUrl = 'https://api.themoviedb.org/3';

  static Dio _defaultDio() {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        responseType: ResponseType.json,
      ),
    );
  }

  final Dio _dio;
  final String? Function() tokenProvider;
  final int maxRetries;
  final TmdbSleep _sleep;
  final Random _random;

  /// Computes the wait before retry number [attempt] (0-based).
  static Duration retryDelay({
    required int attempt,
    Duration? retryAfter,
    Random? random,
  }) {
    if (retryAfter != null) {
      const cap = Duration(seconds: 60);
      return retryAfter > cap ? cap : retryAfter;
    }
    final baseMs = 400 * pow(2, attempt).toInt();
    final jitter = random == null ? 0 : random.nextInt(200);
    return Duration(milliseconds: baseMs + jitter);
  }

  /// Parses a `Retry-After` header (seconds or HTTP date).
  static Duration? parseRetryAfter(Object? headerValue) {
    if (headerValue == null) return null;
    final raw = headerValue.toString().trim();
    if (raw.isEmpty) return null;
    final seconds = int.tryParse(raw);
    if (seconds != null) {
      return Duration(seconds: seconds < 0 ? 0 : seconds);
    }
    try {
      final date = HttpDateParser.parse(raw);
      final delta = date.difference(DateTime.now());
      return delta.isNegative ? Duration.zero : delta;
    } catch (_) {
      return null;
    }
  }

  /// Performs a GET and returns the decoded JSON object.
  ///
  /// Pass [token] to override the stored token (used when validating a new one).
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    String? token,
  }) async {
    final effectiveToken = (token ?? tokenProvider())?.trim() ?? '';
    if (effectiveToken.isEmpty) {
      throw const TmdbException.unauthorized(
        'No TMDB token is configured yet.',
      );
    }

    final parameters = <String, dynamic>{};
    query?.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        final joined = value.map((e) => e.toString()).join(',');
        if (joined.isNotEmpty) parameters[key] = joined;
      } else if (value is bool) {
        parameters[key] = value ? 'true' : 'false';
      } else {
        parameters[key] = value.toString();
      }
    });

    TmdbException? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final response = await _dio.get<dynamic>(
          path,
          queryParameters: parameters.isEmpty ? null : parameters,
          options: Options(
            headers: <String, dynamic>{
              'Authorization': 'Bearer $effectiveToken',
              'accept': 'application/json',
            },
            validateStatus: (_) => true,
            responseType: ResponseType.json,
          ),
        );

        final code = response.statusCode ?? 0;
        if (code == 200) {
          final data = response.data;
          if (data is Map<String, dynamic>) return data;
          if (data is Map) return Map<String, dynamic>.from(data);
          throw const TmdbException(
            'TMDB returned an unexpected response.',
            kind: TmdbErrorKind.parse,
          );
        }

        if (code == 401) {
          throw const TmdbException.unauthorized(
            'TMDB rejected this Read Access Token. Check that it is the API '
            'Read Access Token (not the API Key).',
          );
        }

        if (code == 429) {
          lastError = const TmdbException.rateLimited();
          if (attempt < maxRetries) {
            final retryAfter = parseRetryAfter(
              response.headers.value('retry-after'),
            );
            await _sleep(
              retryDelay(
                attempt: attempt,
                retryAfter: retryAfter,
                random: _random,
              ),
            );
            continue;
          }
          break;
        }

        if (code >= 500) {
          lastError = TmdbException(
            'TMDB is having trouble right now. Please try again shortly.',
            statusCode: code,
            kind: TmdbErrorKind.server,
          );
          if (attempt < maxRetries) {
            await _sleep(retryDelay(attempt: attempt, random: _random));
            continue;
          }
          break;
        }

        // Other 4xx errors are not retryable.
        throw TmdbException(
          _messageFromBody(response.data) ??
              'TMDB request failed (HTTP $code).',
          statusCode: code,
          kind: TmdbErrorKind.client,
        );
      } on TmdbException {
        rethrow;
      } on DioException catch (error) {
        lastError = TmdbException.network(
          error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.receiveTimeout ||
                  error.type == DioExceptionType.sendTimeout
              ? 'TMDB took too long to respond. Check your connection and try again.'
              : "Couldn't reach TMDB. Check your connection and try again.",
        );
        if (attempt < maxRetries) {
          await _sleep(retryDelay(attempt: attempt, random: _random));
          continue;
        }
        break;
      } catch (_) {
        lastError = const TmdbException(
          'Something went wrong while talking to TMDB.',
        );
        break;
      }
    }

    throw lastError ?? const TmdbException('TMDB request failed.');
  }

  String? _messageFromBody(Object? body) {
    if (body is Map) {
      final message = body['status_message'] ?? body['error'];
      if (message is String && message.trim().isNotEmpty) return message;
    }
    return null;
  }

  /// Calls `/configuration` with [token] to verify it is a valid v3 token.
  Future<void> validateToken(String token) async {
    await getJson('/configuration', token: token);
  }
}

/// Minimal HTTP-date parser so we do not need dart:io (keeps tests/web simple).
abstract final class HttpDateParser {
  static DateTime parse(String value) {
    // IMF-fixdate: "Wed, 21 Oct 2015 07:28:00 GMT"
    const months = <String, int>{
      'Jan': 1,
      'Feb': 2,
      'Mar': 3,
      'Apr': 4,
      'May': 5,
      'Jun': 6,
      'Jul': 7,
      'Aug': 8,
      'Sep': 9,
      'Oct': 10,
      'Nov': 11,
      'Dec': 12,
    };
    final parts = value.split(RegExp(r'\s+'));
    if (parts.length < 5) throw const FormatException('Invalid HTTP date');
    final day = int.parse(parts[1]);
    final month = months[parts[2]];
    final year = int.parse(parts[3]);
    final time = parts[4].split(':');
    if (month == null || time.length != 3) {
      throw const FormatException('Invalid HTTP date');
    }
    return DateTime.utc(
      year,
      month,
      day,
      int.parse(time[0]),
      int.parse(time[1]),
      int.parse(time[2]),
    );
  }
}
