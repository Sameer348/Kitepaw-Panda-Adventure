import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/sim/levels.dart';
import 'package:kitepaw/sim/world.dart';

World room(String line, {int isle = 0}) => World(['#' * line.length, for (var i = 0; i < 8; i++) '.' * line.length, line, '#' * line.length], isle: isle);
void run(World w, int n, {double dx = 0, bool jump = false}) {
  for (var i = 0; i < n; i++) {
    w.pad
      ..dx = dx
      ..jump = jump;
    w.step();
  }
}

void main() {
  test('a held jump glides and stays up longer', () {
    int air(bool hold) {
      final w = room('..P.......');
      run(w, 5);
      run(w, 2, jump: true);
      var n = 0;
      while (!w.grounded && n < 400) {
        run(w, 1, jump: hold || n < 20);
        n++;
      }
      return n;
    }
    expect(air(true), greaterThan(air(false) + 15));
  });
  test('ribbon beats a hog, stomping it hurts', () {
    final w = room('..Ph......');
    w.pad.whip = true;
    w.step();
    expect(w.foes.single.dead, greaterThan(0));
    final s = room('..P.......')..foes.add(Foe(Kind.hog, 70, 9 * tile + 6));
    s.me.y -= 60;
    run(s, 40);
    expect(s.hearts, 2);
  });
  test('a stomp beats a beetle', () {
    final w = room('..P.......')..foes.add(Foe(Kind.beetle, 70, 9 * tile + 6));
    w.me.y -= 60;
    run(w, 25);
    expect(w.hearts, 3);
    expect(w.bells, 2);
  });
  test('feather, lantern and exit', () {
    final w = room('.P.*..C...E..');
    run(w, 200, dx: 1);
    expect(w.found, {0});
    expect(w.spawnX, greaterThan(6 * tile));
    expect(w.done, true);
    expect(World(w.rows, feathers: {0}).at(3, 9), '.');
  });
  test('losing every heart restarts at the lantern with full hearts', () {
    final w = room('.P.C......');
    run(w, 40, dx: 1);
    for (var i = 0; i < 3; i++) {
      w.safe = 0;
      w.hurt(1);
    }
    expect((w.hearts, w.falls, w.me.x), (3, 1, w.spawnX));
  });
  test('a shot that takes the last heart is safe', () {
    final w = room('.P........')..hearts = 1;
    w.shots.addAll([Shot(w.me.x, w.me.y, 1, 0), Shot(w.me.x, w.me.y, 1, 0)]);
    run(w, 2);
    expect(w.falls, 1);
  });
  for (var i = 0; i < 4; i++) {
    test('boss ${i + 1} can be beaten by dodging and striking', () {
      final w = openLevel(i * perIsle + 5);
      var n = 0;
      while (!w.done && n++ < 60 * 180) {
        final b = w.boss, d = b == null ? 0.0 : b.cx - w.me.cx;
        final close = d.abs() < 74, danger = b != null && (b.vx != 0 && d.abs() < 150 && d.sign != b.vx.sign || w.shots.any((s) => (s.cx - w.me.cx).abs() < 60));
        w.pad
          ..dx = b == null ? 0 : b.stun > 0 ? -d.sign : close ? (w.face == d.sign ? 0 : d.sign * .1) : d.sign
          ..jump = danger || !w.grounded && w.vy < 0
          ..whip = close && w.face == d.sign;
        w.step();
      }
      expect(w.done, true, reason: 'boss hp ${w.boss?.hp} after $n frames, falls ${w.falls}');
    });
  }
}
