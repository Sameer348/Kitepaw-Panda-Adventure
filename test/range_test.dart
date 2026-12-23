import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/sim/levels.dart';

void main() => test('ground stays inside the world', () {
  for (final l in levels) {
    final c = Course();
    l.plan(c);
    for (final col in c.cols) {
      final top = col.indexWhere((ch) => ch == '#' || ch == '=');
      expect(top == -1 || top == 0 || top > 4, true, reason: '${l.name}: ground at row $top');
    }
    expect(c.g, inInclusiveRange(8, 30), reason: l.name);
  }
});
