import 'dart:collection';
import 'package:kitepaw/sim/world.dart';

const moves = [(1.0, true), (1.0, false), (-1.0, true), (-1.0, false), (0.0, true), (0.0, false)];

/// Foes are removed for the search; everything else is the real physics.
World terrain(World w) => w..foes.clear();

/// Greedy search towards column [to], or the right end; returns the furthest world reached.
World search(World first, {int limit = 400000, bool Function(World)? goal, int? to}) {
  bool ok(World w) => goal?.call(w) ?? w.done;
  final buckets = SplayTreeMap<int, List<World>>(), seen = <int>{};
  void add(World w) => (buckets[to == null ? -(w.me.x ~/ 16) : (w.me.x - to * tile).abs() ~/ 16] ??= []).add(w);
  add(first);
  var best = first;
  for (var i = 0; i < limit && buckets.isNotEmpty; i++) {
    final k = buckets.firstKey()!, list = buckets[k]!, node = list.removeLast();
    if (list.isEmpty) buckets.remove(k);
    for (final (dx, jump) in moves) {
      final w = node.copy();
      for (var f = 0; f < 6 && !ok(w); f++) {
        w.pad
          ..dx = dx
          ..jump = jump
          ..whip = f == 0 && w.solidCrate;
        w.step();
      }
      if (ok(w)) return w;
      if (w.falls > 0 || w.hearts < 3) continue;
      if (w.me.x > best.me.x) best = w;
      final key = Object.hash(w.me.x ~/ 10, w.me.y ~/ 10, w.vy ~/ 2.5, w.vx ~/ 2.5, jump, w.movers.any((m) => (m.homeX + 80 - w.me.x).abs() < 300) ? w.clock % Mover.period ~/ 20 : 0, w.wall);
      if (seen.add(key)) add(w);
    }
  }
  return best;
}

/// The numbers of the feathers in [level] that cannot be reached from the start.
List<int> lostFeathers(World Function() level) => [
  for (final (i, (x, _)) in level().featherAt.indexed)
    if (!search(terrain(level()), goal: (w) => w.found.contains(i), to: x).found.contains(i)) i,
];
