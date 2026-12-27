import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/main.dart';

void main() {
  test('production stages advance in order and end at Delivered', () {
    for (var i = 0; i < stages.length - 1; i++) {
      expect(nextStatus(stages[i]), stages[i + 1]);
    }
    expect(nextStatus('Delivered'), isNull);
    expect(nextStatus('Cancelled'), isNull);
    expect(nextStatus('Unknown'), isNull);
  });
  test('numeric values are parsed from database strings', () {
    expect(money('300.25'), 300.25);
    expect(money(100), 100);
    expect(money(null), 0);
  });
}
