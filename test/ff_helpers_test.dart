import 'package:flutter_test/flutter_test.dart';

import 'package:ff_helpers/ff_helpers.dart';

void main() {
  test('HashMapService is exported and accessible', () {
    final service = HashMapService();
    expect(service, isNotNull);
    expect(service, isA<HashMapService>());
  });
}
