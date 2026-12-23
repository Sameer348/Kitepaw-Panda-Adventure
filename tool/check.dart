// Fast level check without the Flutter test runner: dart compile exe, then pass level numbers.
import 'dart:io';
import 'package:kitepaw/sim/levels.dart';
import '../test/bot.dart';

void main(List<String> a) {
  for (final n in a.map(int.parse)) {
    final t = Stopwatch()..start(), w = search(terrain(openLevel(n - 1)));
    stdout.writeln('$n ${levels[n - 1].name}: ${w.done ? 'ok' : 'STUCK x=${w.me.x / 32} y=${w.me.y / 32} vy=${w.vy} ground=${w.grounded} hearts=${w.hearts} clock=${w.clock}'} ${t.elapsedMilliseconds} ms, lost feathers ${lostFeathers(() => openLevel(n - 1)).map((i) => w.featherAt[i])} ${t.elapsedMilliseconds} ms');
  }
}
