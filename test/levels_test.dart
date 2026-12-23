import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/sim/levels.dart';
import 'bot.dart';

const from = int.fromEnvironment('FROM'), to = int.fromEnvironment('TO', defaultValue: 24);

void main() {
  test('24 levels, each with 3 feathers', () {
    expect(levels.length, isles.length * perIsle);
    for (final (i, l) in levels.indexed) {
      expect(openLevel(i).featherAt.length, i % perIsle == 5 ? 0 : 3, reason: l.name);
      expect(l.rows.map((r) => r.length).toSet().length, 1);
    }
  });
  for (var i = from; i < to; i++) {
    if (i % perIsle == 5) continue;
    test('level ${i + 1} ${levels[i].name} can be finished', () {
      final w = search(terrain(openLevel(i)));
      final x = w.me.x ~/ 32;
      expect(w.done, true, reason: 'stuck at column $x of ${w.wide}\n${[for (final r in w.rows) r.substring((x - 12).clamp(0, w.wide), (x + 14).clamp(0, w.wide))].join('\n')}');
      expect(lostFeathers(() => openLevel(i)), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
