import 'package:flutter_test/flutter_test.dart';
import 'package:ecocoins/services/services.dart';

void main() {
  group('normalizeStateFilter', () {
    test('normalizes ACTIVO and INACTIVO to backend values', () {
      expect(normalizeStateFilter('ACTIVO'), 'activo');
      expect(normalizeStateFilter('INACTIVO'), 'inactivo');
      expect(normalizeStateFilter('TODOS'), '');
      expect(normalizeStateFilter(null), '');
    });
  });
}
