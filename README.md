# ff_helpers

A Flutter package providing helper services and utilities for FlutterFlow projects. This package includes type-safe HashMap management and robust retry logic for API calls.

## Features

- **HashMapService**: A singleton service for managing named, type-safe HashMaps globally with runtime type checking
- **RetryService**: A flexible retry service for async operations with exponential backoff, configurable retry conditions, and jitter support

## Getting started

### Installation

Add `ff_helpers` to your `pubspec.yaml` directly from GitHub:

```yaml
dependencies:
  ff_helpers:
    git:
      url: https://github.com/mkflapo/ff_helpers.git
      ref: main  # or specify a branch/tag
```

your repository's default branch or a specific tag/commit.

Then run:

```bash
flutter pub get
```

## Usage

### HashMapService

The `HashMapService` provides a singleton instance for managing multiple named HashMaps with type safety. Types are automatically inferred from the first operation and enforced on subsequent operations.

#### Basic Usage

```dart
import 'package:ff_helpers/ff_helpers.dart';

// Get the singleton instance
final service = HashMapService();

// Create a map (or it will be created automatically on first put)
service.createHashmap<String, int>('scores');

// Add values
service.put<String, int>('scores', 'player1', 100);
service.put<String, int>('scores', 'player2', 200);

// Retrieve values
final score = service.get<String, int>('scores', 'player1'); // Returns 100

// Check if key exists
if (service.containsKey<String>('scores', 'player1')) {
  print('Player 1 exists');
}

// Remove a key
service.remove<String>('scores', 'player1');

// Get map size
final size = service.getSize('scores'); // Returns 1

// Clear all entries (keeps the map)
service.clear('scores');

// Delete the entire map
service.deleteHashmap('scores');
```

#### Type Safety

The service enforces type safety at runtime. Once a map is created with specific key and value types, all subsequent operations must use the same types:

```dart
// Create a map with String keys and int values
service.put<String, int>('scores', 'player1', 100);

// This will throw TypeMismatchException
service.put<int, int>('scores', 123, 200); // Wrong key type
service.put<String, String>('scores', 'player2', 'high'); // Wrong value type
```

#### Multiple Maps

You can manage multiple independent maps:

```dart
service.put<String, int>('scores', 'player1', 100);
service.put<String, String>('names', 'id1', 'Alice');
service.put<int, bool>('flags', 1, true);

// Get all active map names
final mapNames = service.activeMapNames; // ['scores', 'names', 'flags']
```

### RetryService

The `RetryService` provides robust retry logic for async operations with exponential backoff, configurable retry conditions, and optional jitter.

#### Basic Usage

```dart
import 'package:ff_helpers/ff_helpers.dart';

// Create a retry service with default configuration
final retryService = RetryService(
  config: RetryConfig(
    maxRetries: 3,
    retryableStatusCodes: [500, 502, 503, 504],
  ),
);

// Execute an API call with retry logic
final response = await retryService.execute<ApiResponse>(
  call: () => apiManager.call(options),
  shouldRetry: (response) => !response.succeeded && 
    retryService.config.retryableStatusCodes.contains(response.statusCode),
  getStatusCode: (response) => response.statusCode,
);
```

#### Custom Configuration

```dart
final retryService = RetryService(
  config: RetryConfig(
    maxRetries: 5,
    retryableStatusCodes: [500, 503],
    initialBackoffDuration: const Duration(seconds: 2),
    maxBackoffDuration: const Duration(seconds: 60),
    backoffMultiplier: 2.0,
    retryOnException: true,
    jitter: true, // Adds ±20% random variation to prevent thundering herd
  ),
);
```

#### Retry Configuration Options

- `maxRetries`: Maximum number of retry attempts (default: 3)
- `retryableStatusCodes`: List of HTTP status codes that trigger retries (default: [500, 502, 503, 504])
- `initialBackoffDuration`: Initial delay before first retry (default: 1 second)
- `maxBackoffDuration`: Maximum delay between retries (default: 30 seconds)
- `backoffMultiplier`: Multiplier for exponential backoff (default: 2.0)
- `retryOnException`: Whether to retry on exceptions (default: true)
- `jitter`: Whether to add random variation to backoff (default: true)

#### Custom Retry Logic

The `shouldRetry` callback allows you to implement custom retry logic:

```dart
final response = await retryService.execute<CustomResponse>(
  call: () => myApiCall(),
  shouldRetry: (response) {
    // Custom logic: retry if status is 500 or if response indicates temporary failure
    return response.statusCode == 500 || 
           (response.isTemporaryFailure && response.retryCount < 3);
  },
);
```

#### Exception Handling

The service can retry on exceptions when `retryOnException` is enabled:

```dart
final result = await retryService.execute<String>(
  call: () async {
    // This might throw a network exception
    return await fetchData();
  },
  shouldRetry: (response) => false, // Only retry on exceptions
);
```

## API Reference

### HashMapService

- `createHashmap<K, V>(String name)`: Creates a new named HashMap
- `put<K, V>(String mapName, K key, V value)`: Adds or updates a value (creates map if needed)
- `get<K, V>(String mapName, K key)`: Retrieves a value by key
- `containsKey<K>(String mapName, K key)`: Checks if a key exists
- `remove<K>(String mapName, K key)`: Removes a key-value pair
- `clear(String mapName)`: Clears all entries in a map
- `deleteHashmap(String mapName)`: Deletes the entire map
- `getSize(String mapName)`: Returns the size of a map
- `mapExists(String mapName)`: Checks if a map exists
- `getKeyType(String mapName)`: Returns the key type of a map
- `getValueType(String mapName)`: Returns the value type of a map
- `activeMapNames`: Returns a list of all active map names

### RetryService

- `execute<T>({required Future<T> Function() call, required bool Function(T) shouldRetry, int? Function(T)? getStatusCode})`: Executes an async call with retry logic

### RetryConfig

- `copyWith({...})`: Creates a copy with optionally updated parameters

## Additional information

This package is designed specifically for FlutterFlow projects but can be used in any Flutter/Dart application that needs these utilities.

### Type Safety Notes

The `HashMapService` uses runtime type checking. Types are inferred from the first `put` operation and enforced on all subsequent operations. This provides a balance between type safety and flexibility.

### Retry Strategy

The `RetryService` uses exponential backoff with the formula: `initialBackoff * (multiplier ^ attempt)`, capped at `maxBackoffDuration`. When jitter is enabled, ±20% random variation is added to prevent thundering herd problems.

## License

See the [LICENSE](LICENSE) file for details.
