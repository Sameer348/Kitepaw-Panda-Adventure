import 'dart:math';
import 'package:flutter/material.dart';
import '../sim/world.dart';
import 'figures.dart';
import 'look.dart';

class _Bit {
  _Bit(this.x, this.y, this.vx, this.vy, this.life, this.size, this.color) : full = life;
  double x, y, vx, vy;
  int life;
  final int full;
  final double size;
  final Color color;
}

/// Draws one world. [tick] runs once per simulation step, [paint] once per frame.
class Scene {
  Scene(this.w, {this.calm = false}) : look = looks[w.isle] {
    camX = w.me.cx;
    camY = w.me.cy;
  }
  final World w;
  final bool calm;
  final Look look;
  final bits = <_Bit>[];
  final _rng = Random(7);
  double camX = 0, camY = 0, _shake = 0, _squash = 0, _run = 0;
  int t = 0, _freeze = 0;

  /// A few held frames make a hit land. Returns true while the world should wait.
  bool get frozen => _freeze > 0 && _freeze-- > 0;

  void _burst(double x, double y, int n, Color c, {double speed = 2.4, double size = 4}) {
    for (var i = 0; i < (calm ? n ~/ 2 : n); i++) {
      final a = _rng.nextDouble() * 2 * pi, v = speed * (.4 + _rng.nextDouble() * .8);
      bits.add(_Bit(x, y, cos(a) * v, sin(a) * v - 1, 22 + _rng.nextInt(16), size * (.6 + _rng.nextDouble() * .7), c));
    }
  }

  void tick() {
    t++;
    final m = w.me;
    camX += (m.cx + w.face * 46 - camX) * .07;
    camY += (m.cy - 26 - camY) * (w.grounded ? .1 : .06);
    _shake *= .86;
    _squash *= .8;
    _run += ((w.vx.abs() / 3.7).clamp(0.0, 1.0) - _run) * .25;
    for (final c in w.cues) {
      switch (c) {
        case Cue.jump: _squash = -.9; _burst(m.cx, m.y + m.h, 5, paper, speed: 1.3, size: 3);
        case Cue.land: _squash = 1; _burst(m.cx, m.y + m.h, 6, paper, speed: 1.6, size: 3.4);
        case Cue.hit: _burst(m.cx + w.face * 26, m.cy, 14, kiteGold); _freeze = calm ? 0 : 3;
        case Cue.crack: _burst(m.cx + w.face * 30, m.cy, 16, const Color(0xFFB98A5E), size: 6); _shake = 3;
        case Cue.hurt: _burst(m.cx, m.cy, 12, kiteRed); _shake = 7; _freeze = calm ? 0 : 4;
        case Cue.bell: _burst(m.cx, m.cy - 6, 5, kiteGold, speed: 1.5, size: 2.6);
        case Cue.feather || Cue.lantern: _burst(m.cx, m.cy, 22, look.accent, speed: 3.2);
        case Cue.spring: _squash = -1.2; _burst(m.cx, m.y + m.h, 8, leaf);
        case Cue.bossHit: _burst(w.boss?.cx ?? m.cx, w.boss?.cy ?? m.cy, 20, kiteGold, speed: 4); _shake = 6; _freeze = calm ? 0 : 5;
        case Cue.bossDown: _burst(w.boss?.cx ?? m.cx, w.boss?.cy ?? m.cy, 60, kiteGold, speed: 6, size: 7); _shake = 12;
        case Cue.win: _burst(m.cx, m.cy - 20, 40, kiteGold, speed: 4.5);
        default:
      }
    }
    if (calm) _shake = 0;
    for (final b in bits) {
      b
        ..x += b.vx
        ..y += b.vy
        ..vy += .18
        ..life -= 1;
    }
    bits.removeWhere((b) => b.life <= 0);
  }

  static const _view = 330.0;

  void paint(Canvas c, Size size) {
    final k = size.height / _view, vw = size.width / k;
    final wide = w.wide * tile, high = w.high * tile;
    final x = (camX - vw / 2).clamp(0.0, max<double>(0, wide - vw)), y = min(camY - _view * .5, high - _view);
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    _backdrop(c, vw, x, y);
    c.translate(-x + sin(t * 2.1) * _shake, -y + cos(t * 1.7) * _shake);
    final x0 = max(0, x ~/ tile - 2), x1 = min(w.wide - 1, (x + vw) ~/ tile + 2), y0 = max(0, y ~/ tile - 1), y1 = min(w.high - 1, (y + _view) ~/ tile + 1);
    _tiles(c, x0, x1, y0, y1);
    for (final m in w.movers) {
      _ferry(c, m);
    }
    for (final f in w.foes) {
      c.save();
      c.translate(f.cx, f.cy + f.dead * f.dead * .12);
      if (f.dead > 0) c.rotate(f.dead * .16);
      c.scale(f.dir > 0 ? 1.0 : -1.0, 1);
      foe(c, f.kind, f.t.toDouble(), look.accent);
      c.restore();
    }
    for (final s in w.shots) {
      oval(c, s.cx, s.cy, 17, 17, look.accent.withValues(alpha: .35));
      oval(c, s.cx, s.cy, 11, 11, look.accent);
      oval(c, s.cx - 2, s.cy - 2, 4, 4, paper);
    }
    final b = w.boss;
    if (b != null) {
      final beat = b.angry ? 150 : 200;
      c.save();
      c.translate(b.cx, b.cy + b.dead * .3);
      c.scale((b.dir > 0 ? 1.0 : -1.0) * (1 - b.dead / 110), 1 - b.dead / 110);
      if (b.stun > 0 && b.stun ~/ 4 % 2 == 0) c.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop));
      guardian(c, b.isle, t.toDouble(), angry: b.angry, windUp: b.t % beat < 45 && b.t % beat > 12, air: b.vy);
      if (b.stun > 0 && b.stun ~/ 4 % 2 == 0) c.restore();
      c.restore();
    }
    if (w.safe == 0 || w.safe ~/ 5 % 2 == 0) {
      c.save();
      c.translate(w.me.cx, w.me.y + w.me.h);
      c.scale(w.face * 1.12, 1.12);
      zuno(c, t: t.toDouble(), run: w.grounded ? _run : 0, vy: w.vy, ground: w.grounded, glide: w.gliding, whip: w.whip / 12, wall: w.wall != 0, squash: _squash);
      c.restore();
    }
    for (final p in bits) {
      final a = p.life / p.full;
      c.drawCircle(Offset(p.x, p.y), p.size * a, fill(p.color.withValues(alpha: min(1, a * 1.6))));
    }
    c.restore();
  }

  /// Only the sky and hills, for the title screen.
  void backdrop(Canvas c, Size size, double x) {
    final k = size.height / _view;
    c.save();
    c.scale(k);
    _backdrop(c, size.width / k, x, 0);
    c.restore();
  }

  static double _hash(int a, [int b = 0]) {
    final v = sin(a * 127.1 + b * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  void _backdrop(Canvas c, double vw, double x, double y) {
    final r = Rect.fromLTWH(0, 0, vw, _view);
    c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: look.sky).createShader(r));
    final sun = Offset(vw * .72 - x * .01, 78 - y * .02);
    c.drawCircle(sun, 90, Paint()..shader = RadialGradient(colors: [look.sun.withValues(alpha: .6), look.sun.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: sun, radius: 90)));
    c.drawCircle(sun, 27, fill(look.sun));
    if (w.isle == 1 || w.isle == 3) {
      for (var i = 0; i < 40; i++) {
        final tw = calm ? .5 : .35 + .35 * sin(t * .03 + i);
        c.drawCircle(Offset(_hash(i) * vw, _hash(i, 3) * 190), 1 + _hash(i, 5), fill(paper.withValues(alpha: tw)));
      }
    }
    for (var i = 0; i < 5; i++) {
      final cx = (_hash(i, 9) * (vw + 300) - x * .05 + (calm ? 0 : t * .08)) % (vw + 300) - 150, cy = 34.0 + _hash(i, 11) * 90;
      for (final (dx, dy, s) in const [(-26.0, 4.0, 34.0), (0.0, 0.0, 48.0), (28.0, 5.0, 32.0)]) {
        c.drawOval(Rect.fromCenter(center: Offset(cx + dx, cy + dy), width: s * 1.5, height: s * .55), fill(paper.withValues(alpha: w.isle == 0 || w.isle == 2 ? .42 : .1)));
      }
    }
    _ridge(c, vw, x * .12, 196 - y * .05, look.far, 86, 1);
    _ridge(c, vw, x * .26, 236 - y * .09, look.mid, 60, 2);
    _ridge(c, vw, x * .45, 282 - y * .14, look.near, 42, 3);
  }

  /// One layer of hills with its own small landmarks.
  void _ridge(Canvas c, double vw, double off, double base, Color col, double amp, int layer) {
    double h(double u) => base - amp * (.5 + .3 * sin(u * .011 * layer) + .2 * sin(u * .023 * layer + layer * 2));
    final p = Path()..moveTo(-10, _view + 10);
    for (var s = -10.0; s <= vw + 14; s += 12) {
      p.lineTo(s, w.isle == 2 ? base - amp * (1 - ((((s + off) / (150 / layer + 60)) % 2) - 1).abs() * (.7 + .3 * _hash(((s + off) / (300 / layer + 120)).floor(), layer))) : h(s + off));
    }
    c.drawPath(p..lineTo(vw + 14, _view + 10)..close(), fill(col));
    if (w.isle == 2) return;
    final gap = 210.0 / layer + 40;
    for (var i = (off / gap).floor() - 1; i < (off + vw) / gap + 1; i++) {
      final u = (i + _hash(i, layer) * .7) * gap, px = u - off, py = h(u) + 3, s = 1.5 - layer * .22 + _hash(i, 4) * .5;
      switch (w.isle) {
        case 0:
          // Umbrella trees.
          c.drawLine(Offset(px, py), Offset(px + 3, py - 30 * s), line(col, 3 * s));
          oval(c, px + 3, py - 32 * s, 46 * s, 15 * s, col);
          oval(c, px - 8, py - 26 * s, 26 * s, 10 * s, col);
        case 1:
          // Hanging lamps.
          final top = -20.0, low = 60 + _hash(i, 6) * 80 + layer * 10;
          c.drawLine(Offset(px, top), Offset(px, low), line(col, 2));
          oval(c, px, low + 9, 16 * s, 20 * s, col);
          oval(c, px, low + 9, 7 * s, 11 * s, look.sun.withValues(alpha: .25 + layer * .15));
        default:
          // Silent bell towers.
          c.drawRect(Rect.fromLTWH(px, py - 52 * s, 20 * s, 60 * s), fill(col));
          poly(c, [Offset(px - 5 * s, py - 52 * s), Offset(px + 10 * s, py - 74 * s), Offset(px + 25 * s, py - 52 * s)], col);
          oval(c, px + 10 * s, py - 38 * s, 9 * s, 13 * s, look.sky[2].withValues(alpha: .45));
      }
    }
  }

  void _tiles(Canvas c, int x0, int x1, int y0, int y1) {
    final soil = fill(look.soil), deep = fill(look.deep);
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        final ch = w.at(x, y), px = x * tile, py = y * tile;
        if (ch == '.') continue;
        switch (ch) {
          case '#':
            var d = 0;
            while (d < 4 && w.at(x, y - d - 1) == '#') {
              d++;
            }
            c.drawRect(Rect.fromLTWH(px - .3, py - .3, tile + .6, tile + .6), d > 2 ? deep : soil);
            if (d == 2) {
              c.drawPath(Path()..moveTo(px - .3, py + tile + .5)..lineTo(px - .3, py + 18)..quadraticBezierTo(px + 8, py + 4 + _hash(x) * 10, px + 16, py + 18)..quadraticBezierTo(px + 24, py + 28 - _hash(x, 2) * 8, px + tile + .3, py + 18)..lineTo(px + tile + .3, py + tile + .5)..close(), deep);
            }
            if (_hash(x, y) > .7) oval(c, px + 8 + _hash(y, x) * 14, py + 17, 9, 6, (d > 2 ? look.soil : look.deep).withValues(alpha: .45));
            if (d == 0) _turf(c, x, px, py);
          case '=':
            c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(px, py, tile, 9), const Radius.circular(3)), fill(const Color(0xFF9A6A43)));
            c.drawRect(Rect.fromLTWH(px, py, tile, 3), fill(const Color(0xFFD9A66B)));
          case 'c':
            final n = w.crumbling[(x, y)] ?? 0, j = n > 0 ? sin(n * 1.9) * 1.6 : 0.0;
            poly(c, [Offset(px + 1 + j, py), Offset(px + 31 + j, py), Offset(px + 27 + j, py + 13), Offset(px + 17 + j, py + 9), Offset(px + 6 + j, py + 15)], look.soil);
            c.drawLine(Offset(px + 3 + j, py + 1.5), Offset(px + 29 + j, py + 1.5), line(look.top, 3.4));
            c.drawPath(Path()..moveTo(px + 11 + j, py + 2)..lineTo(px + 14 + j, py + 7)..lineTo(px + 20 + j, py + 4), line(look.deep, 1.4));
          case '^':
            for (var i = 0; i < 3; i++) {
              final a = px + 1 + i * 10.3, hgt = 17 + _hash(x, i) * 7;
              poly(c, [Offset(a, py + tile), Offset(a + 5 + sin(i + x) * 2, py + tile - hgt), Offset(a + 10, py + tile)], i == 1 ? const Color(0xFF8E2F55) : const Color(0xFF6D2347));
              c.drawLine(Offset(a + 4, py + tile - 4), Offset(a + 5 + sin(i + x) * 2, py + tile - hgt + 3), line(const Color(0xFFF08BA5), 1.3));
            }
          case '~':
            for (var i = 0; i < 2; i++) {
              final v = (py + i * 16 + 4 * tile - t * (calm ? .6 : 1.5) + _hash(x, i) * 128) % 32;
              final q = Offset(px + 6 + _hash(x, i + y % 3) * 20, py + v);
              c.drawPath(Path()..moveTo(q.dx, q.dy + 9)..quadraticBezierTo(q.dx + 4 * sin(t * .06 + y), q.dy + 4, q.dx, q.dy - 5), line(paper.withValues(alpha: .5), 1.8));
            }
          case 'o':
            final s = sin(t * .08 + x) * .16;
            c.save();
            c.translate(px + 16, py + 10 + sin(t * .05 + x * .7) * 2);
            c.rotate(s);
            c.drawPath(Path()..moveTo(-7, 11)..quadraticBezierTo(-6, -3, 0, -4)..quadraticBezierTo(6, -3, 7, 11)..close(), fill(kiteGold));
            c.drawLine(const Offset(-8, 11), const Offset(8, 11), line(const Color(0xFFD98B22), 2.6));
            oval(c, 0, 14, 4, 4, const Color(0xFFD98B22));
            c.drawLine(const Offset(-2.6, 0), const Offset(-3.6, 7), line(paper, 1.8));
            c.restore();
          case '*': feather(c, Offset(px + 16, py + 16 + sin(t * .05) * 3), t.toDouble(), look.accent);
          case 'C' || 'L': _post(c, px + 16, py + tile, ch == 'L');
          case 'j':
            c.drawPath(Path()..moveTo(px + 4, py + 16)..lineTo(px + 8, py + 32)..lineTo(px + 24, py + 32)..lineTo(px + 28, py + 16)..close(), fill(kiteRed));
            for (var i = 0; i < 4; i++) {
              c.drawLine(Offset(px + 6 + i * 6, py + 18), Offset(px + 9 + i * 5, py + 30), line(kiteGold, 1.6));
            }
            oval(c, px + 16, py + 16, 27, 9, paper);
            c.drawOval(Rect.fromCenter(center: Offset(px + 16, py + 16), width: 27, height: 9), line(ink, 1.6));
          case 'k':
            final box = RRect.fromRectAndRadius(Rect.fromLTWH(px + 1, py + 1, 30, 30), const Radius.circular(4));
            c.drawRRect(box, fill(const Color(0xFFC08B57)));
            c.drawLine(Offset(px + 5, py + 26), Offset(px + 27, py + 6), line(const Color(0xFF8F5F38), 4));
            c.drawRRect(box, line(const Color(0xFF6B4226), 2.6));
            c.drawPath(Path()..moveTo(px + 10, py + 4)..lineTo(px + 14, py + 12)..lineTo(px + 9, py + 17), line(ink, 1.5));
          case 'E': _gate(c, px + 16, py + tile);
        }
      }
    }
  }

  void _turf(Canvas c, int x, double px, double py) {
    c.drawRect(Rect.fromLTWH(px - .3, py, tile + .6, 7), fill(look.top));
    for (var i = 0; i < 4; i++) {
      oval(c, px + 4 + i * 8, py + 7, 9, 5 + _hash(x, i) * 7, look.top);
    }
    c.drawRect(Rect.fromLTWH(px - .3, py, tile + .6, 2), fill(paper.withValues(alpha: .35)));
    final r = _hash(x, 17);
    if (r > .62) {
      final sway = sin(t * .04 + x) * 2;
      for (final d in const [-4.0, 0.0, 4.0]) {
        c.drawLine(Offset(px + 14 + d, py + 1), Offset(px + 14 + d * 1.7 + sway, py - 8 - r * 4), line(look.top, 2.2));
      }
      if (r > .84) oval(c, px + 14 + sway, py - 12, 6, 6, look.accent);
    }
  }

  void _post(Canvas c, double x, double y, bool lit) {
    c.drawLine(Offset(x - 6, y), Offset(x - 6, y - 40), line(const Color(0xFF6B4226), 4));
    c.drawLine(Offset(x - 6, y - 38), Offset(x + 7, y - 38), line(const Color(0xFF6B4226), 3));
    if (lit) c.drawCircle(Offset(x + 6, y - 24), 40, Paint()..shader = RadialGradient(colors: [kiteGold.withValues(alpha: .5), kiteGold.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(x + 6, y - 24), radius: 40)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x + 6, y - 25), width: 16, height: 20), const Radius.circular(6)), fill(lit ? kiteGold : const Color(0xFF7D7488)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x + 6, y - 25), width: 16, height: 20), const Radius.circular(6)), line(ink, 2));
  }

  /// The way out: a tall wind gate strung with pennants.
  void _gate(Canvas c, double x, double y) {
    for (final s in const [-1.0, 1.0]) {
      c.drawLine(Offset(x + s * 26, y), Offset(x + s * 24, y - 78), line(kiteRed, 7));
    }
    c.drawPath(Path()..moveTo(x - 38, y - 78)..quadraticBezierTo(x, y - 90, x + 38, y - 78), line(kiteRed, 8));
    c.drawLine(Offset(x - 26, y - 62), Offset(x + 26, y - 62), line(kiteRed, 4));
    for (var i = 0; i < 5; i++) {
      final a = x - 20 + i * 10, f = sin(t * .12 + i) * 3;
      poly(c, [Offset(a - 4, y - 60), Offset(a + 4, y - 60), Offset(a + f, y - 44)], i.isEven ? kiteGold : const Color(0xFF2F9C95));
    }
    for (var i = 0; i < 3; i++) {
      final r = (t * .5 + i * 14) % 42;
      c.drawOval(Rect.fromCenter(center: Offset(x, y - 26), width: r, height: r * 1.2), line(paper.withValues(alpha: (1 - r / 42) * .8), 2));
    }
  }

  void _ferry(Canvas c, Mover m) {
    kite(c, Offset(m.cx, m.y - 74), t.toDouble(), size: .8);
    for (final s in const [-1.0, 1.0]) {
      c.drawLine(Offset(m.cx + s * 44, m.y + 2), Offset(m.cx + s * 4, m.y - 54), line(ink.withValues(alpha: .5), 1.4));
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(m.x, m.y, m.w, m.h), const Radius.circular(5)), fill(const Color(0xFFA8713F)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(m.x, m.y, m.w, 5), const Radius.circular(3)), fill(const Color(0xFFE5B878)));
  }
}

void feather(Canvas c, Offset o, double t, Color col, {bool ghost = false}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(.5 + sin(t * .05) * .15);
  if (!ghost) c.drawCircle(Offset.zero, 24, Paint()..shader = RadialGradient(colors: [paper.withValues(alpha: .7), paper.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset.zero, radius: 24)));
  final p = Path()..moveTo(0, 13)..quadraticBezierTo(-10, 0, 0, -15)..quadraticBezierTo(10, 0, 0, 13)..close();
  c.drawPath(p, fill(ghost ? ink.withValues(alpha: .25) : col));
  c.drawPath(p, line(ghost ? paper.withValues(alpha: .5) : ink, 1.6));
  if (!ghost) c.drawLine(const Offset(0, 17), const Offset(0, -9), line(paper, 1.8));
  c.restore();
}
