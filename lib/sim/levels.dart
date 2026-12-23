import 'world.dart';

/// Lays a level out from left to right. [g] is the row of the ground surface.
class Course {
  static const high = 34;
  final cols = <List<String>>[];
  int g = 22;

  List<String> _col([int? top]) => [for (var y = 0; y < high; y++) y >= (top ?? g) ? '#' : '.'];
  void put(int back, int row, String ch) => cols[cols.length - back][row] = ch;

  void flat(int n, [String items = '']) {
    for (var i = 0; i < n; i++) {
      cols.add(_col());
      if (i < items.length && items[i] != ' ') cols.last[g - 1] = items[i];
    }
  }

  /// A drop. [deep] 0 is bottomless; otherwise thorns lie that far down.
  void gap(int n, {int deep = 0, bool bells = true}) {
    for (var i = 0; i < n; i++) {
      cols.add(_col(deep == 0 ? high : g + deep));
      if (deep > 0) cols.last[g + deep - 1] = '^';
      if (bells) cols.last[g - 3 - (i > 0 && i < n - 1 ? 1 : 0)] = 'o';
    }
  }

  void rise(int by) => g -= by;
  void drop(int by) => g += by;

  /// Terraces up (positive) or down, each [w] wide.
  void stairs(int n, int by, {int w = 3, String items = ''}) {
    for (var i = 0; i < n; i++) {
      g -= by;
      flat(w, i.isOdd ? items : '');
    }
  }

  /// One-way ledges over the ground, one above another, with bells on them.
  void ledges(int n, {String top = 'o', String below = ''}) {
    final start = cols.length;
    flat(n * 4 + 1, below);
    for (var i = 0; i < n; i++) {
      for (var k = 0; k < 3; k++) {
        cols[start + 1 + i * 4 + k][g - 3 - i * 2] = '=';
      }
      cols[start + 2 + i * 4][g - 4 - i * 2] = i == n - 1 ? top : 'o';
    }
  }

  void crumble(int n) {
    for (var i = 0; i < n; i++) {
      cols.add(_col(high));
      cols.last[g] = 'c';
      if (i.isOdd) cols.last[g - 2] = 'o';
    }
  }

  void mover({bool up = false}) {
    final start = cols.length;
    gap(up ? 5 : 9, bells: false);
    cols[start + 1][g] = up ? 'V' : 'M';
    if (up) g -= 4;
  }

  /// Warm air over a pit, up to a plateau [by] rows higher.
  void draft(int by, {String prize = 'o'}) {
    for (var i = 0; i < 4; i++) {
      cols.add(_col(high));
      for (var y = g - by - 2; y < high; y++) {
        cols.last[y] = '~';
      }
    }
    put(2, g - by - 3, prize);
    g -= by;
  }

  /// Two facing walls to kick between.
  void chimney(int by, {String prize = 'o'}) {
    flat(3);
    final top = g - by;
    for (var i = 0; i < 2; i++) {
      cols.add([for (var y = 0; y < high; y++) y >= g || y >= top - 1 && y < g - 3 ? '#' : '.']);
    }
    flat(3);
    put(2, top, prize);
    g = top;
  }

  void crates(int n, {String prize = 'o'}) {
    flat(2);
    for (var i = 0; i < n; i++) {
      flat(1);
      for (var y = 1; y <= 4; y++) {
        put(1, g - y, 'k');
      }
      // Stone above, so the crates have to be cracked.
      for (var y = 0; y < g - 4; y++) {
        put(1, y, '#');
      }
    }
    flat(2, ' $prize');
  }

  void spring(int by) {
    flat(3, ' j ');
    put(2, g - by - 1, 'o');
    g -= by;
  }

  void thorns(int n) => flat(n + 2, ' ${'^' * n} ');

  void lantern() => flat(3, ' C ');
  void start() => flat(6, '  P');
  void end() => flat(8, '    E');

  void arena() {
    flat(5, '  P');
    flat(6);
    flat(14, '        K');
    flat(4);
    // High walls keep the fight in one place.
    for (var i = 0; i < 2; i++) {
      cols.add(_col(0));
    }
    for (final x in [9, 10, 11, 20, 21, 22]) {
      cols[x][g - 3] = '=';
    }
  }

  List<String> get rows => [for (var y = 0; y < high; y++) cols.map((c) => c[y]).join()];
}

class Level {
  const Level(this.name, this.plan);
  final String name;
  final void Function(Course) plan;
  List<String> get rows => (Course().._run(plan)).rows;
}

extension on Course {
  void _run(void Function(Course) plan) => plan(this);
}

const isles = ['Tea Terraces', 'Lantern Hollows', 'Glass Peaks', 'The Hush'];
const perIsle = 6;

World openLevel(int i, {Set<int> feathers = const {}}) => World(levels[i].rows, isle: i ~/ perIsle, feathers: feathers);

final levels = <Level>[
  // Tea Terraces: running, jumping, first glide, first ribbon.
  Level('First Breeze', (c) => c
    ..start()..flat(4, ' ooo')..stairs(2, 1)..flat(5, '  b  ')..gap(3, deep: 2)..flat(4)
    ..ledges(2, top: '*')..lantern()..gap(4)..flat(6, '  b ooo')..stairs(3, -1)..crates(1, prize: '*')
    ..flat(4)..gap(3, deep: 2)..flat(3)..ledges(3, top: '*')..end()),
  Level('Over the Hedges', (c) => c
    ..start()..thorns(2)..flat(3)..stairs(3, 1, items: ' b ')..gap(7)..flat(6, '  o b ')..ledges(3, top: '*')
    ..lantern()..stairs(2, -2)..gap(5, deep: 2)..flat(5, '  h  ')..crates(2, prize: '*')..thorns(3)..flat(4)
    ..gap(8)..flat(3)..ledges(2, top: '*', below: '    b')..end()),
  Level('Warm Air', (c) => c
    ..start()..flat(4, ' oo ')..draft(4)..flat(6, '  b  o')..stairs(2, -2)..thorns(2)..lantern()
    ..draft(6, prize: '*')..flat(5, '   m ')..gap(9)..flat(4)..crates(1, prize: '*')..stairs(3, -2)
    ..flat(5, '  b b')..ledges(3, top: '*')..end()),
  Level('Terrace Climb', (c) => c
    ..start()..chimney(4)..flat(5, '  b  ')..gap(5)..flat(3)..chimney(3, prize: '*')..lantern()..gap(10)
    ..drop(3)..flat(7, '  h  b ')..thorns(3)..ledges(3, top: '*')..stairs(2, -1)..crates(2, prize: '*')
    ..gap(4)..flat(4)..end()),
  Level('Beetle Market', (c) => c
    ..start()..flat(7, '  b  b ')..mover()..flat(6, '  oh  ')..spring(5)..flat(4, '*')..gap(6, deep: 3)
    ..flat(5, '  b  ')..lantern()..drop(3)..crates(2, prize: '*')..mover()..flat(5, '  s  ')
    ..thorns(3)..ledges(3, top: '*', below: '     b')..gap(5)..end()),
  Level('Old Bramblehorn', (c) => c.arena()),

  // Lantern Hollows: crumbling ledges, chimneys, spitters.
  Level('Below the Roots', (c) => c
    ..start()..crumble(5)..flat(5, '  b  ')..stairs(2, -1)..flat(5, '  s  ')..gap(6)..flat(3)
    ..ledges(3, top: '*')..lantern()..chimney(5, prize: '*')..crumble(7)..flat(6, '  h  o')..drop(2)
    ..crates(2, prize: '*')..thorns(3)..end()),
  Level('Drip and Drop', (c) => c
    ..start()..mover(up: true)..flat(5, '  s  ')..gap(8)..drop(2)..flat(4, ' o*o')..crumble(6)..flat(4, '  b')
    ..lantern()..draft(5, prize: '*')..flat(4)..crumble(4)..flat(3)..stairs(3, -2)..thorns(4)
    ..ledges(3, top: '*', below: '    h')..end()),
  Level('Echo Chimneys', (c) => c
    ..start()..chimney(5, prize: '*')..flat(4, '  s ')..drop(4)..flat(4)..chimney(6)..gap(9)..lantern()
    ..drop(4)..flat(6, '  m  h')..crates(3, prize: '*')..mover()..flat(4)..spring(6)..flat(4, ' *')
    ..gap(5)..end()),
  Level('Moth Lamps', (c) => c
    ..start()..flat(8, '   m  m')..gap(7)..flat(4, '  s')..crumble(8)..flat(3)..mover(up: true)..flat(5, '  m*')
    ..lantern()..gap(11)..drop(3)..thorns(4)..flat(4, '  b')..draft(4, prize: '*')..flat(5, '  h ')
    ..crates(2, prize: '*')..end()),
  Level('The Long Dark', (c) => c
    ..start()..mover()..flat(5, '  h  ')..crumble(6)..flat(4, '  s ')..chimney(5, prize: '*')..gap(10)
    ..lantern()..drop(4)..flat(4)..mover(up: true)..flat(4, '  b')..crumble(9)..flat(4)
    ..crates(2, prize: '*')..thorns(4)..ledges(3, top: '*', below: '   b   h')..end()),
  Level('Grandfather Toad', (c) => c.arena()),

  // Glass Peaks: long glides and tall drafts.
  Level('Thin Air', (c) => c
    ..start()..draft(5)..flat(4, '  m ')..gap(12)..drop(2)..flat(5, '  h  ')..stairs(2, 2)..gap(9, deep: 3)
    ..flat(3, ' * ')..lantern()..drop(3)..crates(2, prize: '*')..draft(6)..flat(4, '  s ')..gap(12)
    ..drop(3)..ledges(3, top: '*')..end()),
  Level('Icicle Steps', (c) => c
    ..start()..stairs(3, 2, items: ' b ')..crumble(8)..flat(4, ' s')..drop(4)..thorns(4)..flat(3)
    ..chimney(6, prize: '*')..lantern()..gap(13)..drop(4)..flat(5, '  h  ')..mover()..flat(4)
    ..crates(3, prize: '*')..ledges(3, top: '*', below: '    s')..end()),
  Level('Cloud Ferry', (c) => c
    ..start()..mover()..flat(3, ' b ')..mover()..flat(4, ' s')..mover(up: true)..flat(4, '  *')..gap(11)
    ..lantern()..drop(3)..crumble(9)..flat(5, '  h  ')..draft(5, prize: '*')..flat(4, '  m')..drop(3)
    ..crates(2, prize: '*')..thorns(4)..end()),
  Level('Whistling Wall', (c) => c
    ..start()..chimney(6)..drop(3)..flat(4, '  h')..chimney(5, prize: '*')..gap(12)..drop(4)..lantern()
    ..flat(5, ' s  b')..spring(6)..flat(3)..crumble(7)..flat(4, ' *')..drop(4)..crates(3, prize: '*')
    ..gap(8, deep: 2)..end()),
  Level('Above the Birds', (c) => c
    ..start()..draft(6, prize: '*')..flat(3)..gap(13)..drop(3)..flat(4, '  s ')..mover(up: true)
    ..flat(4, '  h ')..crumble(10)..lantern()..drop(4)..chimney(6, prize: '*')..gap(12)..drop(5)
    ..flat(5, '  b h')..ledges(3, top: '*')..end()),
  Level('The Frost Heron', (c) => c.arena()),

  // The Hush: everything together.
  Level('Into Silence', (c) => c
    ..start()..flat(6, '  h  h')..crumble(8)..flat(4, '  s ')..chimney(6, prize: '*')..gap(12)..drop(4)
    ..lantern()..mover()..flat(5, '  m h')..draft(6, prize: '*')..flat(3)..gap(10)..drop(3)
    ..crates(3, prize: '*')..thorns(4)..end()),
  Level('Bottled North', (c) => c
    ..start()..mover(up: true)..flat(4, '  s ')..mover()..flat(4, '  h')..gap(12)..drop(4)..flat(3, ' *')
    ..draft(6)..flat(4, '  m')..lantern()..crumble(11)..flat(4, '  s ')..drop(4)..crates(3, prize: '*')
    ..chimney(6, prize: '*')..gap(9)..end()),
  Level('Bottled East', (c) => c
    ..start()..chimney(6, prize: '*')..crumble(9)..flat(4, ' h')..drop(4)..mover()..flat(4, '  s')
    ..spring(6)..gap(13)..drop(3)..lantern()..thorns(4)..flat(5, '  h m')..crates(3, prize: '*')
    ..draft(5)..flat(3)..crumble(8)..drop(4)..ledges(3, top: '*', below: '   h')..end()),
  Level('Bottled South', (c) => c
    ..start()..draft(6)..flat(4, '  s')..crumble(10)..drop(3)..flat(4, '  h')..mover(up: true)..flat(3, ' *')
    ..gap(13)..drop(4)..lantern()..chimney(6, prize: '*')..mover()..drop(3)..flat(5, '  s h')
    ..crates(3, prize: '*')..gap(11)..end()),
  Level('The Loudest Song', (c) => c
    ..start()..flat(6, '  h s ')..chimney(6)..gap(13)..drop(4)..crumble(11)..flat(3, ' *')..draft(6, prize: '*')
    ..flat(4, '  h')..lantern()..mover()..flat(4, '  s')..drop(4)..thorns(4)..mover(up: true)..flat(4, '  m')
    ..crumble(9)..drop(3)..crates(3, prize: '*')..gap(12)..end()),
  Level('Heart of the Hush', (c) => c.arena()),
];
