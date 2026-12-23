import 'dart:math';

const tile = 32.0, _gravity = .52, _maxFall = 10.5, _run = 3.7, _jump = -10.4;

enum Cue { jump, land, step, glide, whip, hit, hurt, bell, feather, lantern, spring, crumble, crack, win, bossHit, bossDown }

enum Kind { beetle, hog, moth, spitter }

class Pad {
  double dx = 0;
  bool jump = false, whip = false;
  void clear() {
    dx = 0;
    jump = whip = false;
  }
}

class Box {
  Box(this.x, this.y, this.w, this.h);
  double x, y, w, h;
  double get cx => x + w / 2;
  double get cy => y + h / 2;
  bool hits(Box o) => x < o.x + o.w && x + w > o.x && y < o.y + o.h && y + h > o.y;
}

class Foe extends Box {
  Foe(this.kind, double x, double y) : homeX = x, homeY = y, super(x, y, 28, 26);
  final Kind kind;
  final double homeX, homeY;
  double dir = -1;
  int t = 0, dead = 0;
}

class Shot extends Box {
  Shot(double x, double y, this.vx, this.vy) : super(x, y, 12, 12);
  double vx, vy;
  int life = 240;
}

/// A platform that slides out and back; its place depends only on the clock.
class Mover extends Box {
  Mover(double x, double y, this.up) : homeX = x, homeY = y, super(x, y, tile * 3, 14);
  final bool up;
  final double homeX, homeY;
  static const period = 240;
  void place(int t) {
    final s = (1 - cos(t % period / period * 2 * pi)) / 2 * tile * 4;
    x = homeX + (up ? 0 : s);
    y = homeY - (up ? s : 0);
  }
}

class Boss extends Box {
  Boss(double x, double y, this.isle) : homeX = x, homeY = y, super(x, y, 72, 72);
  final int isle;
  final double homeX, homeY;
  static const maxHp = 6;
  int hp = maxHp, t = 0, stun = 0, dead = 0;
  double vx = 0, vy = 0, dir = -1;
  bool get angry => hp <= maxHp ~/ 2;
}

/// One level in play. [step] advances exactly 1/60 s, so runs are repeatable.
class World {
  World(this.rows, {this.isle = 0, Set<int> feathers = const {}}) : cells = [for (final r in rows) r.split('')] {
    for (var y = 0; y < high; y++) {
      for (var x = 0; x < wide; x++) {
        final px = x * tile, py = y * tile, ch = cells[y][x];
        switch (ch) {
          case 'P': me = Box(px + 6, py + 2, 20, 30); spawnX = me.x; spawnY = me.y;
          case 'b': foes.add(Foe(Kind.beetle, px + 2, py + 6));
          case 'h': foes.add(Foe(Kind.hog, px + 2, py + 6));
          case 'm': foes.add(Foe(Kind.moth, px + 2, py + 3));
          case 's': foes.add(Foe(Kind.spitter, px + 2, py + 6));
          case 'M': movers.add(Mover(px, py, false));
          case 'V': movers.add(Mover(px, py, true));
          case 'K': boss = Boss(px, py + tile - 72, isle);
          case '*': featherAt.add((x, y));
        }
        if ('PbhmsMVK'.contains(ch)) _set(x, y, '.');
      }
    }
    for (final f in feathers) {
      if (f < featherAt.length) _set(featherAt[f].$1, featherAt[f].$2, '.');
    }
    found.addAll(feathers);
  }

  World._(this.rows, this.isle, this.cells);

  final List<String> rows;
  final int isle;
  final List<List<String>> cells;
  final pad = Pad();
  late Box me;
  double vx = 0, vy = 0, spawnX = 0, spawnY = 0;
  int face = 1, clock = 0, hearts = 3, bells = 0, safe = 0, whip = 0, whipWait = 0, falls = 0, wall = 0, won = 0;
  int _coyote = 0, _buffer = 0, _lock = 0;
  bool grounded = false, gliding = false, _held = false;
  Mover? _ride;
  Boss? boss;
  final foes = <Foe>[], shots = <Shot>[], movers = <Mover>[], cues = <Cue>[];
  final featherAt = <(int, int)>[], found = <int>{}, crumbling = <(int, int), int>{};

  /// A separate world in the same state, without foes, shots or boss. For the level checks.
  World copy() {
    final o = World._(rows, isle, [...cells])
      ..me = Box(me.x, me.y, me.w, me.h)
      ..vx = vx
      ..vy = vy
      ..spawnX = spawnX
      ..spawnY = spawnY
      ..face = face
      ..clock = clock
      ..hearts = hearts
      ..falls = falls
      ..won = won
      ..whip = whip
      ..whipWait = whipWait
      ..grounded = grounded
      ..gliding = gliding
      .._coyote = _coyote
      .._buffer = _buffer
      .._lock = _lock
      .._held = _held
      ..featherAt.addAll(featherAt)
      ..found.addAll(found)
      ..crumbling.addAll(crumbling);
    for (final (i, m) in movers.indexed) {
      o.movers.add(Mover(m.homeX, m.homeY, m.up)..place(clock));
      if (_ride == m) o._ride = o.movers[i];
    }
    return o;
  }

  bool get solidCrate => [for (var y = _c(me.y); y <= _c(me.y + me.h - 1); y++) at(_c(me.cx + face * 30), y)].contains('k');

  int get high => rows.length;
  int get wide => rows[0].length;
  bool get done => won > 0;

  /// Rows are replaced, never changed, so copies can share them.
  void _set(int x, int y, String ch) => cells[y] = [...cells[y]]..[x] = ch;

  String at(int x, int y) => x < 0 || x >= wide ? '#' : y < 0 || y >= high ? '.' : cells[y][x];
  bool solid(int x, int y) => '#k'.contains(at(x, y));
  static int _c(double v) => (v / tile).floor();

  bool _blocked(Box b) {
    for (var y = _c(b.y); y <= _c(b.y + b.h - .01); y++) {
      for (var x = _c(b.x); x <= _c(b.x + b.w - .01); x++) {
        if (solid(x, y)) return true;
      }
    }
    return false;
  }

  void _moveX(Box b, double d) {
    b.x += d;
    if (!_blocked(b)) return;
    b.x = d > 0 ? _c(b.x + b.w - .01) * tile - b.w : (_c(b.x) + 1) * tile;
  }

  /// Moves down or up; true when something stopped it.
  bool _moveY(Box b, double d, {bool ledges = true}) {
    final feet = b.y + b.h;
    b.y += d;
    if (_blocked(b)) {
      b.y = d > 0 ? _c(b.y + b.h - .01) * tile - b.h : (_c(b.y) + 1) * tile;
      return true;
    }
    if (d < 0 || !ledges) return false;
    final row = _c(b.y + b.h - .01);
    if (feet <= row * tile + .01) {
      for (var x = _c(b.x); x <= _c(b.x + b.w - .01); x++) {
        if ('=c'.contains(at(x, row))) {
          b.y = row * tile - b.h;
          return true;
        }
      }
    }
    return false;
  }

  void step() {
    cues.clear();
    clock++;
    if (won > 0) {
      won++;
      return;
    }
    _platforms();
    _player();
    _touch();
    _foes();
    _shots();
    if (boss != null) _boss(boss!);
  }

  void _platforms() {
    for (final m in movers) {
      final ox = m.x, oy = m.y;
      m.place(clock);
      if (_ride == m) {
        _moveX(me, m.x - ox);
        _moveY(me, m.y - oy, ledges: false);
      }
    }
    // Crumbling ledges fall after half a second and grow back.
    for (final e in crumbling.entries.toList()) {
      final n = e.value + 1;
      final (x, y) = e.key;
      crumbling[e.key] = n;
      if (n == 32) {
        _set(x, y, '.');
        cues.add(Cue.crumble);
      }
      if (n == 200) {
        _set(x, y, 'c');
        crumbling.remove(e.key);
      }
    }
  }

  void _player() {
    if (safe > 0) safe--;
    if (whipWait > 0) whipWait--;
    if (whip > 0) whip--;
    if (_lock > 0) _lock--;
    final pressed = pad.jump && !_held;
    _held = pad.jump;
    _buffer = pressed ? 7 : max(0, _buffer - 1);
    _coyote = grounded ? 7 : max(0, _coyote - 1);

    if (_lock == 0) {
      final want = pad.dx.clamp(-1.0, 1.0) * _run, rate = grounded ? .55 : .4;
      vx += (want - vx).clamp(-rate, rate);
      if (pad.dx != 0) face = pad.dx > 0 ? 1 : -1;
    }

    wall = 0;
    if (!grounded) {
      for (final s in const [-1, 1]) {
        if (_blocked(Box(me.x + s * 2, me.y + 4, me.w, me.h - 8))) wall = s;
      }
    }
    if (_buffer > 0 && _coyote > 0) {
      vy = _jump;
      _buffer = _coyote = 0;
      cues.add(Cue.jump);
    } else if (_buffer > 0 && wall != 0) {
      vy = _jump * .94;
      vx = -wall * _run * 1.15;
      face = -wall;
      _lock = 9;
      _buffer = 0;
      cues.add(Cue.jump);
    }

    final draft = at(_c(me.cx), _c(me.cy)) == '~', was = gliding;
    gliding = pad.jump && !grounded && (vy > 0 || draft) && _buffer == 0;
    if (gliding && !was) cues.add(Cue.glide);
    // Letting go early makes a short hop.
    vy += !pad.jump && vy < -3 ? _gravity * 2.1 : _gravity;
    if (gliding) vy = draft ? max(vy - 1.15, -5.2) : min(vy, 1.7);
    if (wall != 0 && pad.dx.sign == wall && vy > 2.2) vy = 2.2;
    vy = min(vy, _maxFall);

    _moveX(me, vx);
    final fall = vy, feet = me.y + me.h;
    var stopped = _moveY(me, vy);
    _ride = null;
    if (vy >= 0 && !stopped) {
      for (final m in movers) {
        if (me.x + me.w > m.x && me.x < m.x + m.w && feet <= m.y + 5 && me.y + me.h >= m.y) {
          me.y = m.y - me.h;
          _ride = m;
          stopped = true;
        }
      }
    }
    if (stopped && fall > 4 && !grounded) cues.add(Cue.land);
    grounded = stopped && fall >= 0;
    if (stopped) vy = 0;
    if (grounded && vx.abs() > 1 && clock % 16 == 0) cues.add(Cue.step);

    if (pad.whip && whipWait == 0) {
      whip = 12;
      whipWait = 24;
      cues.add(Cue.whip);
    }
    pad.whip = false;
    if (whip > 0) _crack();
    if (me.y + me.h > high * tile) _fell();
  }

  Box get reach => Box(face > 0 ? me.x + me.w - 4 : me.x - 48, me.y - 8, 52, 44);

  void _crack() {
    final r = reach;
    for (var y = _c(r.y); y <= _c(r.y + r.h); y++) {
      for (var x = _c(r.x); x <= _c(r.x + r.w); x++) {
        if (at(x, y) == 'k') {
          _set(x, y, '.');
          bells += 3;
          cues.add(Cue.crack);
        }
      }
    }
    shots.removeWhere(r.hits);
  }

  void _touch() {
    final under = _c(me.y + me.h + 1);
    for (var x = _c(me.x + 3); x <= _c(me.x + me.w - 3); x++) {
      if (grounded && at(x, under) == 'c') crumbling.putIfAbsent((x, under), () => 0);
      for (var y = _c(me.y); y <= _c(me.y + me.h - 1); y++) {
        switch (at(x, y)) {
          case 'o':
            _set(x, y, '.');
            bells++;
            cues.add(Cue.bell);
          case '*':
            _set(x, y, '.');
            found.add(featherAt.indexOf((x, y)));
            cues.add(Cue.feather);
          case 'C':
            _set(x, y, 'L');
            spawnX = x * tile + 6;
            spawnY = y * tile + 2;
            hearts = 3;
            cues.add(Cue.lantern);
          case 'j' when vy >= 0 && me.y + me.h > y * tile + 14:
            vy = -14.6;
            grounded = false;
            cues.add(Cue.spring);
          case '^' when me.y + me.h > y * tile + 14:
            hurt(-face);
          case 'E' when boss == null:
            _win();
        }
      }
    }
  }

  void _win() {
    won = 1;
    cues.add(Cue.win);
  }

  void hurt(int push) {
    if (safe > 0 || won > 0) return;
    safe = 80;
    hearts--;
    cues.add(Cue.hurt);
    if (hearts <= 0) return _respawn();
    vy = -6;
    vx = push * 4.0;
    _lock = 12;
  }

  void _fell() {
    hearts--;
    cues.add(Cue.hurt);
    _respawn();
  }

  void _respawn() {
    falls++;
    if (hearts <= 0) {
      hearts = 3;
      final b = boss;
      if (b != null && b.dead == 0) boss = Boss(b.homeX, b.homeY, b.isle);
    }
    me
      ..x = spawnX
      ..y = spawnY;
    vx = vy = 0;
    safe = 80;
    _lock = 0;
    _ride = null;
    shots.clear();
  }

  void _foes() {
    for (final f in foes) {
      if (f.dead > 0) {
        f.dead++;
        continue;
      }
      f.t++;
      final near = (f.cx - me.cx).abs() < 420;
      switch (f.kind) {
        case Kind.beetle || Kind.hog:
          final sp = f.kind == Kind.hog ? 1.5 : 1.0, ahead = _c(f.cx + f.dir * 18), row = _c(f.cy);
          if (solid(ahead, row) || !(solid(ahead, row + 1) || '=c'.contains(at(ahead, row + 1)))) {
            f.dir = -f.dir;
          } else {
            f.x += f.dir * sp;
          }
        case Kind.moth:
          f.x = f.homeX + sin(f.t / 50) * 56;
          f.y = f.homeY + sin(f.t / 21) * 22;
          f.dir = cos(f.t / 50).sign;
        case Kind.spitter:
          f.dir = me.cx < f.cx ? -1 : 1;
          if (near && f.t % 130 == 0) shots.add(Shot(f.cx - 6, f.y + 2, f.dir * 2.7, 0));
      }
      if (whip > 0 && reach.hits(f)) {
        _defeat(f);
      } else if (me.hits(f)) {
        // Hogs have spines: only the ribbon works on them.
        if (vy > 1 && me.y + me.h < f.cy + 4 && f.kind != Kind.hog) {
          _defeat(f);
          vy = pad.jump ? -10.5 : -7;
        } else {
          hurt(me.cx < f.cx ? -1 : 1);
        }
      }
    }
    foes.removeWhere((f) => f.dead > 40);
  }

  void _defeat(Foe f) {
    f.dead = 1;
    bells += 2;
    cues.add(Cue.hit);
  }

  void _shots() {
    for (final s in shots.toList()) {
      s
        ..x += s.vx
        ..y += s.vy
        ..life -= 1;
      if (solid(_c(s.cx), _c(s.cy))) s.life = 0;
      if (s.life > 0 && s.hits(me)) {
        hurt(s.vx.sign.toInt());
        s.life = 0;
      }
    }
    shots.removeWhere((s) => s.life <= 0);
  }

  /// All bosses rest after each attack; that is when they can be struck.
  void _boss(Boss b) {
    if (b.dead > 0) {
      if (++b.dead > 100) {
        boss = null;
        _win();
      }
      return;
    }
    if (b.stun > 0) b.stun--;
    if ((b.cx - me.cx).abs() > 520 && b.t == 0) return;
    b.t++;
    final beat = b.angry ? 150 : 200, k = b.t % beat, turn = b.t ~/ beat % 2;
    if (k == 1) b.dir = me.cx < b.cx ? -1 : 1;
    final act = turn == 0 ? b.isle % 2 : 1 - b.isle % 2;
    if (act == 0) {
      // Charge, after a clear wind-up.
      b.vx = k > 45 && k < 95 ? b.dir * (b.angry ? 6.4 : 5) : 0;
    } else {
      b.vx = 0;
      if (k == 45) b.vy = -9.5;
      if (k == 75 || b.angry && k == 95) {
        for (final a in b.isle < 2 ? const [-1, 1] : const [-2, -1, 1, 2]) {
          shots.add(Shot(b.cx - 6, b.y + b.h - 24, a * 2.6, a.abs() == 2 ? -.7 : 0));
        }
      }
    }
    b.vy = min(b.vy + _gravity, _maxFall);
    _moveX(b, b.vx);
    if (_moveY(b, b.vy)) b.vy = 0;
    if (whip > 0 && b.stun == 0 && reach.hits(b)) {
      b.hp--;
      b.stun = 45;
      cues.add(Cue.bossHit);
      if (b.hp <= 0) {
        b.dead = 1;
        shots.clear();
        cues.add(Cue.bossDown);
      }
    } else if (b.stun == 0 && me.hits(b)) {
      hurt(me.cx < b.cx ? -1 : 1);
    }
  }
}
