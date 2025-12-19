/// Exception thrown when a type mismatch occurs.
class TypeMismatchException implements Exception {
  final String message;
  TypeMismatchException(this.message);
  @override
  String toString() => 'TypeMismatchException: $message';
}

/// A type-safe wrapper for a Map that preserves type information at runtime.
class TypedMap<K, V> {
  final Map<K, V> _map;
  final Type keyType;
  final Type valueType;

  /// Creates a new TypedMap with the specified key and value types.
  TypedMap(this.keyType, this.valueType) : _map = <K, V>{};

  /// Creates a TypedMap from an existing map, inferring types from the map.
  TypedMap.fromMap(Map<K, V> map, this.keyType, this.valueType)
      : _map = Map<K, V>.from(map);

  /// Adds or updates a value in the map.
  void put(K key, V value) {
    _map[key] = value;
  }

  /// Retrieves a value from the map.
  V? get(K key) {
    return _map[key];
  }

  /// Checks if a key exists in the map.
  bool containsKey(K key) {
    return _map.containsKey(key);
  }

  /// Removes a key-value pair from the map.
  void remove(K key) {
    _map.remove(key);
  }

  /// Clears all entries from the map.
  void clear() {
    _map.clear();
  }

  /// Returns the number of entries in the map.
  int get size => _map.length;

  /// Returns whether the map is empty.
  bool get isEmpty => _map.isEmpty;

  /// Returns whether the map is not empty.
  bool get isNotEmpty => _map.isNotEmpty;

  /// Validates that the provided key's runtime type matches this map's key type.
  void validateKeyType(dynamic key) {
    // Skip validation if keyType is dynamic (untyped map)
    // In Dart, we check if the type name is 'dynamic'
    if (_isDynamicType(keyType)) return;
    
    final keyRuntimeType = key.runtimeType;
    if (keyRuntimeType != keyType) {
      throw TypeMismatchException(
        'Type mismatch: Expected key type $keyType, but got $keyRuntimeType',
      );
    }
  }

  /// Validates that the provided value's runtime type matches this map's value type.
  void validateValueType(dynamic value) {
    // Skip validation if valueType is dynamic (untyped map)
    if (_isDynamicType(valueType)) return;
    
    final valueRuntimeType = value.runtimeType;
    if (valueRuntimeType != valueType) {
      throw TypeMismatchException(
        'Type mismatch: Expected value type $valueType, but got $valueRuntimeType',
      );
    }
  }

  /// Checks if a type is dynamic.
  bool _isDynamicType(Type type) {
    return type.toString() == 'dynamic';
  }
}
