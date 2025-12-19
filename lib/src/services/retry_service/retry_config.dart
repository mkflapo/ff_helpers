/// Configuration for retry behavior with exponential backoff.
class RetryConfig {
  /// Maximum number of retry attempts (excluding the initial attempt).
  /// Default: 3
  final int maxRetries;

  /// List of HTTP status codes that should trigger retries.
  /// Default: [500, 502, 503, 504]
  final List<int> retryableStatusCodes;

  /// Initial delay before the first retry.
  /// Default: 1 second
  final Duration initialBackoffDuration;

  /// Maximum delay between retries.
  /// Default: 30 seconds
  final Duration maxBackoffDuration;

  /// Multiplier for exponential backoff.
  /// Each retry delay is calculated as: initialBackoff * (multiplier ^ attempt)
  /// Default: 2.0
  final double backoffMultiplier;

  /// Whether to retry on exceptions.
  /// Default: true
  final bool retryOnException;

  /// Whether to add random jitter to backoff durations to prevent thundering herd.
  /// Jitter adds ±20% random variation to the calculated backoff.
  /// Default: true
  final bool jitter;

  /// Creates a new [RetryConfig] with the specified parameters.
  RetryConfig({
    this.maxRetries = 3,
    this.retryableStatusCodes = const [500, 502, 503, 504],
    this.initialBackoffDuration = const Duration(seconds: 1),
    this.maxBackoffDuration = const Duration(seconds: 30),
    this.backoffMultiplier = 2.0,
    this.retryOnException = true,
    this.jitter = true,
  })  : assert(maxRetries >= 0, 'maxRetries must be non-negative'),
        assert(backoffMultiplier > 0, 'backoffMultiplier must be positive'),
        assert(
          maxBackoffDuration.inMilliseconds >=
              initialBackoffDuration.inMilliseconds,
          'maxBackoffDuration must be >= initialBackoffDuration',
        );

  /// Creates a copy of this config with optionally updated parameters.
  RetryConfig copyWith({
    int? maxRetries,
    List<int>? retryableStatusCodes,
    Duration? initialBackoffDuration,
    Duration? maxBackoffDuration,
    double? backoffMultiplier,
    bool? retryOnException,
    bool? jitter,
  }) {
    return RetryConfig(
      maxRetries: maxRetries ?? this.maxRetries,
      retryableStatusCodes: retryableStatusCodes ?? this.retryableStatusCodes,
      initialBackoffDuration:
          initialBackoffDuration ?? this.initialBackoffDuration,
      maxBackoffDuration: maxBackoffDuration ?? this.maxBackoffDuration,
      backoffMultiplier: backoffMultiplier ?? this.backoffMultiplier,
      retryOnException: retryOnException ?? this.retryOnException,
      jitter: jitter ?? this.jitter,
    );
  }
}
