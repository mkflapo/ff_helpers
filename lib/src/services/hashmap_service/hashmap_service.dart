library ff_hashmap_service;

import 'typed_map.dart';

/// A Singleton service to manage named HashMaps globally with type safety.
class HashMapService {
  // --- Singleton Boilerplate ---
  static final HashMapService _instance = HashMapService._internal();

  factory HashMapService() {
    return _instance;
  }

  HashMapService._internal();

  // --- Storage ---
  // Stores maps by name. The values are TypedMap instances that preserve type information.
  final Map<String, TypedMap<dynamic, dynamic>> _maps = {};

  // --- API ---

  /// Creates a new Hashmap with specified key and value types.
  /// Usage: HashMapService().createHashmap<String, int>("myScores");
  /// 
  /// Note: Types are inferred from the first put operation.
  /// This method is mainly for API compatibility and documentation purposes.
  void createHashmap<K, V>(String name) {
    if (!_maps.containsKey(name)) {
      // Types will be inferred from the first put operation
      // We can't get types from generic parameters at runtime in Dart
      // So we create an untyped map that will be typed on first put
      _maps[name] = TypedMap<dynamic, dynamic>(dynamic, dynamic);
    }
    // If map exists, this is a no-op to maintain API compatibility
  }

  /// Deletes a Hashmap entirely by name.
  void deleteHashmap(String name) {
    _maps.remove(name);
  }

  /// Adds or updates a value with type checking.
  /// Automatically creates the map if it doesn't exist.
  /// Types are inferred from the first key and value.
  void put<K, V>(String mapName, K key, V value) {
    final map = _maps[mapName];
    if (map == null) {
      // Create the map with types inferred from the first key and value
      final keyType = key.runtimeType;
      final valueType = value.runtimeType;
      _maps[mapName] = TypedMap<dynamic, dynamic>(keyType, valueType);
      _maps[mapName]!.put(key, value);
    } else {
      // Validate types before putting
      map.validateKeyType(key);
      map.validateValueType(value);
      map.put(key, value);
    }
  }

  /// Retrieves a value with type safety.
  V? get<K, V>(String mapName, K key) {
    final map = _maps[mapName];
    if (map == null) return null;

    // Validate key type
    map.validateKeyType(key);

    // Return the value with type cast
    // Type safety is enforced by the generic return type
    return map.get(key) as V?;
  }

  /// Checks if a key exists in a specific map.
  bool containsKey<K>(String mapName, K key) {
    final map = _maps[mapName];
    if (map == null) return false;

    // Validate key type
    map.validateKeyType(key);

    return map.containsKey(key);
  }

  /// Removes a specific entry.
  void remove<K>(String mapName, K key) {
    final map = _maps[mapName];
    if (map == null) return;

    // Validate key type
    map.validateKeyType(key);

    map.remove(key);
  }

  /// Clears all data in a map but keeps the map instance.
  void clear(String mapName) {
    _maps[mapName]?.clear();
  }

  /// Debugging helper to print all current map names.
  List<String> get activeMapNames => _maps.keys.toList();

  /// Gets the size of a specific map.
  int? getSize(String mapName) {
    return _maps[mapName]?.size;
  }

  /// Checks if a map exists.
  bool mapExists(String mapName) {
    return _maps.containsKey(mapName);
  }

  /// Gets the key type of a specific map.
  Type? getKeyType(String mapName) {
    return _maps[mapName]?.keyType;
  }

  /// Gets the value type of a specific map.
  Type? getValueType(String mapName) {
    return _maps[mapName]?.valueType;
  }
}
