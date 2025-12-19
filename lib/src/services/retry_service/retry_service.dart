library ff_retry_service;

import 'dart:async';
import 'dart:math';
import 'retry_config.dart';

/// A service that retries async API calls with exponential backoff.
/// 
/// This service is completely decoupled from any specific response type,
/// using callback functions to determine retry conditions.
/// 
/// Example usage:
/// ```dart
/// final retryService = RetryService(
///   config: RetryConfig(
///     maxRetries: 3,
///     retryableStatusCodes: [500, 502, 503, 504],
///   ),
/// );
/// 
/// final response = await retryService.execute<ApiCallResponse>(
///   () => apiManager.call(options),
///   shouldRetry: (response) => !response.succeeded && 
///     retryConfig.retryableStatusCodes.contains(response.statusCode),
///   getStatusCode: (response) => response.statusCode,
/// );
/// ```
class RetryService {
  final RetryConfig config;
  final Random _random = Random();

  /// Creates a new [RetryService] with the specified configuration.
  RetryService({required this.config});

  /// Executes an async call with retry logic and exponential backoff.
  /// 
  /// [call] - The async function to execute.
  /// [shouldRetry] - Callback that determines if a response should be retried.
  ///   Return `true` to retry, `false` to return the response as-is.
  /// [getStatusCode] - Optional callback to extract HTTP status code from response.
  ///   Used for logging and debugging purposes.
  /// 
  /// Returns the response from the call, or throws the last exception if all retries fail.
  Future<T> execute<T>({
    required Future<T> Function() call,
    required bool Function(T response) shouldRetry,
    int? Function(T response)? getStatusCode,
  }) async {
    int attempt = 0;
    Exception? lastException;

    while (attempt <= config.maxRetries) {
      try {
        final response = await call();

        // Check if we should retry based on the response
        if (shouldRetry(response)) {
          // If this is the last attempt, return the response anyway
          if (attempt >= config.maxRetries) {
            return response;
          }

          // Calculate backoff and wait before retrying
          final backoff = _calculateBackoff(attempt);
          await Future.delayed(backoff);

          attempt++;
          continue;
        }

        // Response is successful or not retryable, return it
        return response;
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());

        // Check if we should retry on exceptions
        if (!config.retryOnException) {
          rethrow;
        }

        // If this is the last attempt, throw the exception
        if (attempt >= config.maxRetries) {
          rethrow;
        }

        // Calculate backoff and wait before retrying
        final backoff = _calculateBackoff(attempt);
        await Future.delayed(backoff);

        attempt++;
      }
    }

    // This should never be reached, but handle it just in case
    if (lastException != null) {
      throw lastException;
    }

    throw StateError('Retry service reached unexpected state');
  }

  /// Calculates the backoff duration for a given attempt number.
  /// 
  /// Uses exponential backoff: initialBackoff * (multiplier ^ attempt)
  /// Capped at maxBackoffDuration.
  /// Optionally adds jitter (±20% random variation).
  Duration _calculateBackoff(int attempt) {
    // Calculate exponential backoff
    final exponentialDelay = config.initialBackoffDuration.inMilliseconds *
        pow(config.backoffMultiplier, attempt);

    // Cap at max backoff duration
    final cappedDelay = min(
      exponentialDelay,
      config.maxBackoffDuration.inMilliseconds,
    );

    // Apply jitter if enabled
    if (config.jitter) {
      // Add ±20% random variation
      final jitterRange = cappedDelay * 0.2;
      final jitter = _random.nextDouble() * jitterRange * 2 - jitterRange;
      final finalDelay = (cappedDelay + jitter).round();
      return Duration(milliseconds: max(0, finalDelay));
    }

    return Duration(milliseconds: cappedDelay.round());
  }
}
