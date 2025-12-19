import 'package:flutter_test/flutter_test.dart';
import 'package:ff_helpers/ff_helpers.dart';
import 'package:ff_helpers/src/services/hashmap_service/typed_map.dart';

void main() {
  group('HashMapService', () {
    late HashMapService service;

    setUp(() {
      // Get a fresh instance and clear any existing maps
      service = HashMapService();
      // Clear all maps before each test
      final mapNames = service.activeMapNames.toList();
      for (final name in mapNames) {
        service.deleteHashmap(name);
      }
    });

    group('Singleton Pattern', () {
      test('should return the same instance', () {
        final instance1 = HashMapService();
        final instance2 = HashMapService();
        expect(instance1, same(instance2));
      });

      test('should maintain state across instances', () {
        final instance1 = HashMapService();
        instance1.put<String, int>('test', 'key1', 42);

        final instance2 = HashMapService();
        expect(instance2.get<String, int>('test', 'key1'), 42);
      });
    });

    group('createHashmap', () {
      test('should create a new map', () {
        service.createHashmap<String, int>('scores');
        expect(service.mapExists('scores'), true);
      });

      test('should not throw when creating existing map', () {
        service.createHashmap<String, int>('scores');
        expect(() => service.createHashmap<String, int>('scores'), returnsNormally);
      });

      test('should create multiple maps with different names', () {
        service.createHashmap<String, int>('scores');
        service.createHashmap<String, String>('names');
        expect(service.activeMapNames.length, 2);
        expect(service.activeMapNames, contains('scores'));
        expect(service.activeMapNames, contains('names'));
      });
    });

    group('put', () {
      test('should create map automatically if it does not exist', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.mapExists('scores'), true);
        expect(service.get<String, int>('scores', 'player1'), 100);
      });

      test('should add new key-value pair', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.get<String, int>('scores', 'player1'), 100);
      });

      test('should update existing key-value pair', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, int>('scores', 'player1', 200);
        expect(service.get<String, int>('scores', 'player1'), 200);
      });

      test('should enforce type safety for keys', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(
          () => service.put<int, int>('scores', 123, 200),
          throwsA(isA<TypeMismatchException>()),
        );
      });

      test('should enforce type safety for values', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(
          () => service.put<String, String>('scores', 'player2', 'high'),
          throwsA(isA<TypeMismatchException>()),
        );
      });

      test('should handle null values', () {
        service.put<String, int?>('nullable', 'key1', null);
        expect(service.get<String, int?>('nullable', 'key1'), isNull);
      });

      test('should work with different types', () {
        service.put<String, int>('ints', 'one', 1);
        service.put<String, String>('strings', 'hello', 'world');
        service.put<int, bool>('bools', 1, true);

        expect(service.get<String, int>('ints', 'one'), 1);
        expect(service.get<String, String>('strings', 'hello'), 'world');
        expect(service.get<int, bool>('bools', 1), true);
      });
    });

    group('get', () {
      test('should return null for non-existent map', () {
        expect(service.get<String, int>('nonexistent', 'key'), isNull);
      });

      test('should return null for non-existent key', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.get<String, int>('scores', 'player2'), isNull);
      });

      test('should return correct value for existing key', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.get<String, int>('scores', 'player1'), 100);
      });

      test('should enforce type safety for keys', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(
          () => service.get<int, int>('scores', 123),
          throwsA(isA<TypeMismatchException>()),
        );
      });

      test('should handle different value types correctly', () {
        service.put<String, String>('names', 'id1', 'Alice');
        expect(service.get<String, String>('names', 'id1'), 'Alice');
      });
    });

    group('containsKey', () {
      test('should return false for non-existent map', () {
        expect(service.containsKey<String>('nonexistent', 'key'), false);
      });

      test('should return false for non-existent key', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.containsKey<String>('scores', 'player2'), false);
      });

      test('should return true for existing key', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.containsKey<String>('scores', 'player1'), true);
      });

      test('should enforce type safety for keys', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(
          () => service.containsKey<int>('scores', 123),
          throwsA(isA<TypeMismatchException>()),
        );
      });
    });

    group('remove', () {
      test('should do nothing for non-existent map', () {
        expect(() => service.remove<String>('nonexistent', 'key'), returnsNormally);
      });

      test('should remove existing key', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, int>('scores', 'player2', 200);
        service.remove<String>('scores', 'player1');
        expect(service.containsKey<String>('scores', 'player1'), false);
        expect(service.get<String, int>('scores', 'player2'), 200);
      });

      test('should do nothing for non-existent key', () {
        service.put<String, int>('scores', 'player1', 100);
        service.remove<String>('scores', 'player2');
        expect(service.get<String, int>('scores', 'player1'), 100);
      });

      test('should enforce type safety for keys', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(
          () => service.remove<int>('scores', 123),
          throwsA(isA<TypeMismatchException>()),
        );
      });
    });

    group('clear', () {
      test('should do nothing for non-existent map', () {
        expect(() => service.clear('nonexistent'), returnsNormally);
      });

      test('should clear all entries but keep map', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, int>('scores', 'player2', 200);
        service.clear('scores');
        expect(service.mapExists('scores'), true);
        expect(service.getSize('scores'), 0);
        expect(service.containsKey<String>('scores', 'player1'), false);
      });
    });

    group('deleteHashmap', () {
      test('should do nothing for non-existent map', () {
        expect(() => service.deleteHashmap('nonexistent'), returnsNormally);
      });

      test('should delete entire map', () {
        service.put<String, int>('scores', 'player1', 100);
        service.deleteHashmap('scores');
        expect(service.mapExists('scores'), false);
        expect(service.get<String, int>('scores', 'player1'), isNull);
      });

      test('should remove map from activeMapNames', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, String>('names', 'id1', 'Alice');
        service.deleteHashmap('scores');
        expect(service.activeMapNames, isNot(contains('scores')));
        expect(service.activeMapNames, contains('names'));
      });
    });

    group('activeMapNames', () {
      test('should return empty list when no maps exist', () {
        expect(service.activeMapNames, isEmpty);
      });

      test('should return all map names', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, String>('names', 'id1', 'Alice');
        final names = service.activeMapNames;
        expect(names.length, 2);
        expect(names, contains('scores'));
        expect(names, contains('names'));
      });
    });

    group('getSize', () {
      test('should return null for non-existent map', () {
        expect(service.getSize('nonexistent'), isNull);
      });

      test('should return 0 for empty map', () {
        service.createHashmap<String, int>('empty');
        expect(service.getSize('empty'), 0);
      });

      test('should return correct size', () {
        service.put<String, int>('scores', 'player1', 100);
        service.put<String, int>('scores', 'player2', 200);
        expect(service.getSize('scores'), 2);
      });
    });

    group('mapExists', () {
      test('should return false for non-existent map', () {
        expect(service.mapExists('nonexistent'), false);
      });

      test('should return true for existing map', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.mapExists('scores'), true);
      });
    });

    group('getKeyType and getValueType', () {
      test('should return null for non-existent map', () {
        expect(service.getKeyType('nonexistent'), isNull);
        expect(service.getValueType('nonexistent'), isNull);
      });

      test('should return correct types', () {
        service.put<String, int>('scores', 'player1', 100);
        expect(service.getKeyType('scores'), String);
        expect(service.getValueType('scores'), int);
      });

      test('should return correct types for different maps', () {
        service.put<String, String>('names', 'id1', 'Alice');
        service.put<int, bool>('flags', 1, true);
        expect(service.getKeyType('names'), String);
        expect(service.getValueType('names'), String);
        expect(service.getKeyType('flags'), int);
        expect(service.getValueType('flags'), bool);
      });
    });

    group('Edge Cases', () {
      test('should handle empty string keys and values', () {
        service.put<String, String>('empty', '', '');
        expect(service.get<String, String>('empty', ''), '');
      });

      test('should handle large numbers', () {
        service.put<String, int>('large', 'big', 999999999);
        expect(service.get<String, int>('large', 'big'), 999999999);
      });

      test('should handle negative numbers', () {
        service.put<String, int>('negative', 'neg', -100);
        expect(service.get<String, int>('negative', 'neg'), -100);
      });

      test('should handle multiple operations on same map', () {
        service.put<String, int>('scores', 'p1', 10);
        service.put<String, int>('scores', 'p2', 20);
        service.put<String, int>('scores', 'p3', 30);
        service.remove<String>('scores', 'p2');
        service.put<String, int>('scores', 'p1', 15);
        expect(service.getSize('scores'), 2);
        expect(service.get<String, int>('scores', 'p1'), 15);
        expect(service.get<String, int>('scores', 'p3'), 30);
      });
    });

    group('Type Safety', () {
      test('should prevent mixing String and int keys', () {
        service.put<String, int>('map1', 'key1', 100);
        expect(
          () => service.put<int, int>('map1', 1, 200),
          throwsA(isA<TypeMismatchException>()),
        );
      });

      test('should prevent mixing int and String values', () {
        service.put<String, int>('map1', 'key1', 100);
        expect(
          () => service.put<String, String>('map1', 'key2', 'value'),
          throwsA(isA<TypeMismatchException>()),
        );
      });

      test('should allow same types across different maps', () {
        service.put<String, int>('map1', 'key1', 100);
        service.put<String, int>('map2', 'key1', 200);
        expect(service.get<String, int>('map1', 'key1'), 100);
        expect(service.get<String, int>('map2', 'key1'), 200);
      });
    });
  });
}

