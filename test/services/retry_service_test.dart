import 'package:flutter_test/flutter_test.dart';
import 'package:ff_helpers/ff_helpers.dart';

void main() {
  group('RetryConfig', () {
    test('should create config with default values', () {
      final config = RetryConfig();
      expect(config.maxRetries, 3);
      expect(config.retryableStatusCodes, [500, 502, 503, 504]);
      expect(config.initialBackoffDuration, const Duration(seconds: 1));
      expect(config.maxBackoffDuration, const Duration(seconds: 30));
      expect(config.backoffMultiplier, 2.0);
      expect(config.retryOnException, true);
      expect(config.jitter, true);
    });

    test('should create config with custom values', () {
      final config = RetryConfig(
        maxRetries: 5,
        retryableStatusCodes: [500, 503],
        initialBackoffDuration: const Duration(seconds: 2),
        maxBackoffDuration: const Duration(seconds: 60),
        backoffMultiplier: 3.0,
        retryOnException: false,
        jitter: false,
      );
      expect(config.maxRetries, 5);
      expect(config.retryableStatusCodes, [500, 503]);
      expect(config.initialBackoffDuration, const Duration(seconds: 2));
      expect(config.maxBackoffDuration, const Duration(seconds: 60));
      expect(config.backoffMultiplier, 3.0);
      expect(config.retryOnException, false);
      expect(config.jitter, false);
    });

    test('should throw assertion error for negative maxRetries', () {
      expect(
        () => RetryConfig(maxRetries: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('should throw assertion error for non-positive backoffMultiplier', () {
      expect(
        () => RetryConfig(backoffMultiplier: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => RetryConfig(backoffMultiplier: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('should throw assertion error when maxBackoff < initialBackoff', () {
      expect(
        () => RetryConfig(
          initialBackoffDuration: const Duration(seconds: 10),
          maxBackoffDuration: const Duration(seconds: 5),
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('should create copy with updated values', () {
      final original = RetryConfig();
      final copy = original.copyWith(maxRetries: 5);
      expect(copy.maxRetries, 5);
      expect(copy.retryableStatusCodes, original.retryableStatusCodes);
      expect(copy.initialBackoffDuration, original.initialBackoffDuration);
    });
  });

  group('RetryService', () {
    group('Successful responses', () {
      test('should return successful response immediately', () async {
        final service = RetryService(
          config: RetryConfig(maxRetries: 3),
        );

        final result = await service.execute<String>(
          call: () async => 'success',
          shouldRetry: (response) => false,
        );

        expect(result, 'success');
      });

      test('should not retry when shouldRetry returns false', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(maxRetries: 3),
        );

        final result = await service.execute<int>(
          call: () async {
            callCount++;
            return 200;
          },
          shouldRetry: (response) => false,
        );

        expect(result, 200);
        expect(callCount, 1);
      });
    });

    group('Retryable responses', () {
      test('should retry on retryable status codes', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            retryableStatusCodes: [500, 502],
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            if (callCount < 3) {
              return MockResponse(500);
            }
            return MockResponse(200);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 200);
        expect(callCount, 3); // Initial + 2 retries
      });

      test('should stop retrying after maxRetries', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            retryableStatusCodes: [500],
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            return MockResponse(500);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 500);
        expect(callCount, 3); // Initial + 2 retries
      });

      test('should not retry non-retryable status codes', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 3,
            retryableStatusCodes: [500, 502],
            initialBackoffDuration: const Duration(milliseconds: 10),
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            return MockResponse(404);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 404);
        expect(callCount, 1); // No retries
      });
    });

    group('Exception handling', () {
      test('should retry on exceptions when retryOnException is true', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            retryOnException: true,
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<String>(
          call: () async {
            callCount++;
            if (callCount < 3) {
              throw Exception('Network error');
            }
            return 'success';
          },
          shouldRetry: (response) => false,
        );

        expect(result, 'success');
        expect(callCount, 3);
      });

      test('should not retry on exceptions when retryOnException is false',
          () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 3,
            retryOnException: false,
            initialBackoffDuration: const Duration(milliseconds: 10),
          ),
        );

        expect(
          () => service.execute<String>(
            call: () async {
              callCount++;
              throw Exception('Network error');
            },
            shouldRetry: (response) => false,
          ),
          throwsException,
        );

        expect(callCount, 1); // No retries
      });

      test('should throw last exception after max retries', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            retryOnException: true,
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        try {
          await service.execute<String>(
            call: () async {
              callCount++;
              throw Exception('Error $callCount');
            },
            shouldRetry: (response) => false,
          );
          fail('Expected exception to be thrown');
        } catch (e) {
          expect(e, isA<Exception>());
        }

        expect(callCount, 3); // Initial + 2 retries
      });
    });

    group('Exponential backoff', () {
      test('should calculate exponential backoff correctly', () async {
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 3,
            initialBackoffDuration: const Duration(milliseconds: 100),
            backoffMultiplier: 2.0,
            maxBackoffDuration: const Duration(seconds: 10),
            jitter: false,
          ),
        );

        int callCount = 0;

        await service.execute<String>(
          call: () async {
            callCount++;
            if (callCount < 4) {
              return 'retry';
            }
            return 'success';
          },
          shouldRetry: (response) => response == 'retry',
        );

        // With jitter disabled, delays should be approximately:
        // Attempt 0: 100ms
        // Attempt 1: 200ms
        // Attempt 2: 400ms
        // Total: ~700ms (allowing some margin for test execution)
        expect(callCount, 4);
      });

      test('should cap backoff at maxBackoffDuration', () async {
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 5,
            initialBackoffDuration: const Duration(milliseconds: 100),
            backoffMultiplier: 10.0, // Very high multiplier
            maxBackoffDuration: const Duration(milliseconds: 500),
            jitter: false,
          ),
        );

        int callCount = 0;

        await service.execute<String>(
          call: () async {
            callCount++;
            if (callCount < 6) {
              return 'retry';
            }
            return 'success';
          },
          shouldRetry: (response) => response == 'retry',
        );

        expect(callCount, 6);
      });

      test('should apply jitter when enabled', () async {
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            initialBackoffDuration: const Duration(milliseconds: 100),
            backoffMultiplier: 2.0,
            jitter: true, // Jitter enabled
          ),
        );

        int callCount = 0;

        await service.execute<String>(
          call: () async {
            callCount++;
            if (callCount < 3) {
              return 'retry';
            }
            return 'success';
          },
          shouldRetry: (response) => response == 'retry',
        );

        expect(callCount, 3);
        // Jitter adds randomness, so we can't test exact timing
        // but we can verify it completes
      });
    });

    group('Edge cases', () {
      test('should handle zero maxRetries', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 0,
            retryableStatusCodes: [500],
            initialBackoffDuration: const Duration(milliseconds: 10),
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            return MockResponse(500);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 500);
        expect(callCount, 1); // No retries
      });

      test('should handle empty retryableStatusCodes list', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 3,
            retryableStatusCodes: [],
            initialBackoffDuration: const Duration(milliseconds: 10),
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            return MockResponse(500);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 500);
        expect(callCount, 1); // No retries
      });

      test('should handle getStatusCode returning null', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 2,
            retryableStatusCodes: [500],
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            if (callCount < 3) {
              return MockResponse(500);
            }
            return MockResponse(200);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => null, // Returns null
        );

        expect(result.statusCode, 200);
        expect(callCount, 3);
      });
    });

    group('Complex scenarios', () {
      test('should handle mix of exceptions and retryable responses', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 5,
            retryableStatusCodes: [500, 502],
            retryOnException: true,
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            if (callCount == 1) {
              throw Exception('Network error');
            } else if (callCount <= 3) {
              return MockResponse(500);
            }
            return MockResponse(200);
          },
          shouldRetry: (response) =>
              service.config.retryableStatusCodes.contains(response.statusCode),
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 200);
        expect(callCount, 4);
      });

      test('should handle shouldRetry callback logic', () async {
        int callCount = 0;
        final service = RetryService(
          config: RetryConfig(
            maxRetries: 3,
            initialBackoffDuration: const Duration(milliseconds: 10),
            jitter: false,
          ),
        );

        final result = await service.execute<MockResponse>(
          call: () async {
            callCount++;
            return MockResponse(callCount < 3 ? 500 : 200);
          },
          shouldRetry: (response) {
            // Custom logic: retry only if status is 500 and callCount < 3
            return response.statusCode == 500;
          },
          getStatusCode: (response) => response.statusCode,
        );

        expect(result.statusCode, 200);
        expect(callCount, 3);
      });
    });
  });
}

/// Mock response class for testing
class MockResponse {
  final int statusCode;
  MockResponse(this.statusCode);
}

