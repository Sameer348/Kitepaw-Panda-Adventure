import 'dart:math';
import 'package:flutter/material.dart';
import '../sim/world.dart';
import 'look.dart';

Paint fill(Color c) => Paint()..color = c;
Paint line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
void oval(Canvas c, double x, double y, double w, double h, Color col) => c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h), fill(col));
void poly(Canvas c, List<Offset> p, Color col) => c.drawPath(Path()..addPolygon(p, true), fill(col));

const _fur = Color(0xFFC9542C), _dark = Color(0xFF4A2320), _cream = Color(0xFFFFEBD2);

/// Zuno, drawn facing right with the feet at the origin.
void zuno(Canvas c, {double t = 0, double run = 0, double vy = 0, bool ground = true, bool glide = false, double whip = 0, bool wall = false, double squash = 0}) {
  final step = sin(t * .32) * run, bob = ground ? (sin(t * .32 * 2).abs() * run * 1.6 + sin(t * .06) * .5) : 0.0;
  c.save();
  c.scale(1 + squash * .18, 1 - squash * .18);
  if (glide) kite(c, const Offset(0, -62), t);
  c.translate(0, -bob);
  if (!ground && !glide) c.rotate((vy * .012).clamp(-.12, .16));

  // Ringed tail, always a beat behind the body.
  final sway = sin(t * .1) * 3 - vy * 1.1;
  for (var i = 7; i >= 0; i--) {
    final k = i / 7;
    oval(c, -8 - k * 19, -9 - sin(k * 2.3) * 9 + sway * k * k, 12 + sin(k * pi) * 4, 11 + sin(k * pi) * 4, i == 7 ? _dark : i.isOdd ? const Color(0xFFE9925E) : _fur);
  }
  // Legs.
  final tuck = ground ? 0.0 : 3.0;
  for (final s in const [-1.0, 1.0]) {
    c.drawLine(Offset(s * 3.5, -9), Offset(s * 3.5 + s * step * 7 + tuck, -2 - max(0, s * step) * 3 - tuck * .5), line(_dark, 6));
  }
  // Body and scarf.
  oval(c, 0, -14, 19, 19, _fur);
  oval(c, 3, -12, 11, 13, _dark);
  final arm = glide ? const Offset(4, -34) : whip > 0 ? const Offset(14, -18) : wall ? const Offset(11, -22) : Offset(7 - step * 5, -10);
  c.drawLine(const Offset(3, -18), arm, line(_dark, 5));
  if (glide) c.drawLine(const Offset(-3, -18), const Offset(-4, -34), line(_dark, 5));

  // Head.
  c.save();
  c.translate(3, -27);
  c.rotate(run * .04 - (glide ? .1 : 0));
  for (final s in const [-1.0, 1.0]) {
    poly(c, [Offset(s * 9 - 5, -6), Offset(s * 10, -17), Offset(s * 9 + 5, -5)], _cream);
    poly(c, [Offset(s * 9 - 2.5, -7), Offset(s * 9.8, -13.5), Offset(s * 9 + 2.5, -6)], _dark);
  }
  oval(c, 0, 0, 27, 21, _fur);
  oval(c, -7, 3, 9, 8, _cream);
  oval(c, 9, 3, 9, 8, _cream);
  oval(c, 3, 5, 11, 8, _cream);
  oval(c, -3, -6, 5, 3, _cream);
  oval(c, 8, -6, 5, 3, _cream);
  final blink = t % 190 < 6;
  for (final x in const [-2.5, 7.5]) {
    oval(c, x, -.5, 4.2, blink ? 1 : 5.2, ink);
    if (!blink) oval(c, x + .8, -1.8, 1.5, 1.7, Colors.white);
  }
  oval(c, 4, 3.4, 3.6, 2.6, ink);
  c.restore();
  c.drawPath(Path()..moveTo(-6, -19)..quadraticBezierTo(2, -14, 10, -19), line(kiteGold, 4.5));
  c.drawPath(Path()..moveTo(-6, -19)..quadraticBezierTo(-14, -20 - vy, -19, -17 - vy * 1.6 + sin(t * .2) * 2), line(kiteGold, 3.5));

  if (whip > 0) {
    // The ribbon uncurls, cracks, and fades.
    final reach = sin(whip * pi) * 40 + 10, p = Path()..moveTo(14, -18);
    for (var i = 1; i <= 12; i++) {
      final k = i / 12;
      p.lineTo(14 + reach * k, -18 + sin(k * 7 - whip * 9) * 9 * k);
    }
    c.drawPath(p, line(kiteRed.withValues(alpha: .35), 9));
    c.drawPath(p, line(kiteRed, 4.5));
    c.drawPath(p, line(kiteGold, 1.5));
  }
  c.restore();
}

/// Grandmother's kite: four patches, two of them mended.
void kite(Canvas c, Offset o, double t, {double size = 1}) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(size);
  c.rotate(sin(t * .09) * .05);
  const top = Offset(0, -15), left = Offset(-34, 4), right = Offset(34, 4), low = Offset(0, 20), mid = Offset(0, -2);
  c.drawLine(left, const Offset(-4, 28), line(ink.withValues(alpha: .6), 1.2));
  c.drawLine(right, const Offset(4, 28), line(ink.withValues(alpha: .6), 1.2));
  poly(c, const [top, left, mid], kiteRed);
  poly(c, const [top, right, mid], kiteGold);
  poly(c, const [low, left, mid], const Color(0xFFF5E3C0));
  poly(c, const [low, right, mid], const Color(0xFF2F9C95));
  c.drawPath(Path()..addPolygon(const [top, right, low, left], true), line(ink, 2));
  c.drawLine(const Offset(-20, 0), const Offset(-13, 6), line(ink, 1.3));
  c.drawLine(const Offset(-14, 0), const Offset(-19, 6), line(ink, 1.3));
  final tail = Path()..moveTo(0, 20);
  for (var i = 1; i <= 8; i++) {
    tail.lineTo(-i * 4.5, 20 + i * 1.2 + sin(t * .2 - i * .8) * 3);
  }
  c.drawPath(tail, line(kiteRed, 2));
  c.restore();
}

/// Foes, facing right, centred on the origin.
void foe(Canvas c, Kind k, double t, Color accent) {
  switch (k) {
    case Kind.beetle:
      for (var i = -1; i <= 1; i++) {
        c.drawLine(Offset(i * 7, 6), Offset(i * 7 + sin(t * .25 + i * 2) * 3, 13), line(ink, 2.6));
      }
      c.drawArc(Rect.fromCenter(center: const Offset(-1, 7), width: 30, height: 30), pi, pi, true, fill(const Color(0xFF2F7F86)));
      c.drawArc(Rect.fromCenter(center: const Offset(-3, 5), width: 18, height: 18), pi, pi / 2, false, line(const Color(0xFF7FD1C7), 3));
      c.drawLine(const Offset(-1, -7), const Offset(-1, 7), line(ink, 1.6));
      oval(c, 13, 3, 12, 11, ink);
      oval(c, 15, 1, 4, 4.5, Colors.white);
      oval(c, 16, 1, 2, 2.6, ink);
      c.drawLine(const Offset(15, -3), Offset(20, -9 + sin(t * .1)), line(ink, 1.6));
    case Kind.hog:
      for (final x in const [-7.0, 6.0]) {
        c.drawLine(Offset(x, 7), Offset(x + sin(t * .3 + x) * 3, 13), line(ink, 4));
      }
      for (var i = 0; i < 8; i++) {
        final a = pi * .93 + i * .33;
        poly(c, [Offset(cos(a - .2) * 11 - 2, sin(a - .2) * 10 + 3), Offset(cos(a) * 20 - 2, sin(a) * 18 + 3), Offset(cos(a + .2) * 11 - 2, sin(a + .2) * 10 + 3)], const Color(0xFF7A2E48));
      }
      oval(c, -1, 3, 25, 20, const Color(0xFFB4506A));
      oval(c, 11, 5, 14, 11, const Color(0xFFF1B79A));
      oval(c, 18, 4, 4, 4, ink);
      oval(c, 10, 2, 3.4, 4.4, ink);
      c.drawLine(const Offset(6, -2), const Offset(12, 0), line(ink, 2));
    case Kind.moth:
      final f = .45 + sin(t * .45).abs() * .55;
      for (final s in const [-1.0, 1.0]) {
        c.save();
        c.scale(s * f, 1);
        oval(c, 11, -4, 21, 17, const Color(0xFFF2D9A0));
        oval(c, 9, 7, 13, 11, const Color(0xFFD99B62));
        oval(c, 13, -4, 8, 8, accent);
        oval(c, 13, -4, 3.4, 3.4, ink);
        c.restore();
      }
      oval(c, 0, 0, 8, 18, ink);
      oval(c, -1.8, -5, 2.4, 2.8, Colors.white);
      oval(c, 1.8, -5, 2.4, 2.8, Colors.white);
    case Kind.spitter:
      final puff = t % 130 > 105 ? 1.18 : 1.0;
      c.drawPath(Path()..moveTo(-2, 13)..quadraticBezierTo(-8, 4, 0, -2), line(const Color(0xFF3C7A4A), 5));
      oval(c, -9, 10, 14, 6, const Color(0xFF58A55C));
      oval(c, 9, 11, 14, 6, const Color(0xFF58A55C));
      c.save();
      c.translate(1, -4);
      c.scale(puff);
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3 + .3;
        oval(c, cos(a) * 9, sin(a) * 9, 11, 11, const Color(0xFFF08A5D));
      }
      oval(c, 0, 0, 17, 17, const Color(0xFFB83B5E));
      oval(c, 6, 1, 7, 9, ink);
      oval(c, 0, -4, 3.6, 4.4, Colors.white);
      oval(c, .8, -4, 2, 2.6, ink);
      c.restore();
  }
}

/// The four isle guardians share a frame but not a face. 72 x 72, facing right, centred.
void guardian(Canvas c, int isle, double t, {bool angry = false, bool windUp = false, double air = 0}) {
  final breathe = 1 + sin(t * .07) * .02 + (windUp ? sin(t * .9) * .03 : 0);
  c.save();
  c.translate(0, 36);
  c.scale(breathe, 2 - breathe);
  c.translate(0, -36);
  final eye = angry ? const Color(0xFFFF4B3E) : kiteGold;
  void eyes(double x, double y, double gap, double r) {
    for (final s in const [0.0, 1.0]) {
      oval(c, x + s * gap, y, r * 2, r * 2.2, eye);
      oval(c, x + s * gap + r * .4, y, r * .8, r * 1.3, ink);
      c.drawLine(Offset(x + s * gap - r, y - r * (s == 0 ? 1.5 : .7)), Offset(x + s * gap + r, y - r * (s == 0 ? .7 : 1.5)), line(ink, 3));
    }
  }

  switch (isle) {
    case 0: // An old boar grown over with tea bushes.
      for (final x in const [-20.0, -8.0, 12.0, 23.0]) {
        c.drawLine(Offset(x, 18), Offset(x + sin(t * .3 + x) * 3 * (windUp ? 1 : .3), 33), line(const Color(0xFF3B2320), 9));
      }
      oval(c, -2, 4, 68, 50, const Color(0xFF6B4034));
      for (var i = 0; i < 9; i++) {
        oval(c, -30 + i * 6.2, -15 - sin(i / 8 * pi) * 11, 18, 17, i.isEven ? leaf : const Color(0xFF6FA052));
      }
      for (var i = 0; i < 4; i++) {
        oval(c, -24 + i * 13, -23 - (i % 2) * 5, 5, 5, paper);
      }
      oval(c, 26, 9, 32, 28, const Color(0xFF8A5644));
      oval(c, 39, 14, 13, 15, const Color(0xFFD28D78));
      oval(c, 41, 12, 2.6, 4, ink);
      c.drawPath(Path()..moveTo(30, 20)..quadraticBezierTo(42, 26, 43, 8), line(paper, 5));
      eyes(20, 4, 11, 4);
    case 1: // A toad who has swallowed a lantern.
      oval(c, -22, 26, 28, 18, const Color(0xFF2B6B62));
      oval(c, 22, 26, 28, 18, const Color(0xFF2B6B62));
      oval(c, 0, 8, 72, 54, const Color(0xFF3E9382));
      c.drawCircle(const Offset(0, 16), 24, Paint()..shader = RadialGradient(colors: [kiteGold.withValues(alpha: .95), kiteGold.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: const Offset(0, 16), radius: 24 + sin(t * .1) * 3)));
      for (final (x, y, r) in const [(-26.0, -4.0, 9.0), (-14.0, -12.0, 6.0), (28.0, 0.0, 7.0), (2.0, -14.0, 5.0)]) {
        oval(c, x, y, r, r * .8, const Color(0xFF7CCBAE));
      }
      oval(c, -15, -20, 21, 20, const Color(0xFF3E9382));
      oval(c, 17, -20, 21, 20, const Color(0xFF3E9382));
      eyes(-15, -21, 32, 6.5);
      c.drawPath(Path()..moveTo(-24, 2)..quadraticBezierTo(2, windUp ? 16 : 9, 28, 2), line(ink, 3.5));
    case 2: // A heron folded out of ice.
      c.drawLine(const Offset(-6, 14), const Offset(-9, 35), line(const Color(0xFFF2A65A), 4));
      c.drawLine(const Offset(6, 14), const Offset(9, 35), line(const Color(0xFFF2A65A), 4));
      final wing = windUp || air.abs() > 1 ? -26.0 : 6.0;
      poly(c, [const Offset(-8, -4), Offset(-46, wing), Offset(-30, wing + 18), const Offset(-4, 18)], const Color(0xFF7FB6DC));
      poly(c, const [Offset(-26, 4), Offset(0, -14), Offset(24, 2), Offset(4, 22)], const Color(0xFFDDF2FF));
      poly(c, const [Offset(0, -14), Offset(24, 2), Offset(4, 22)], const Color(0xFFA9D4EE));
      poly(c, const [Offset(10, 2), Offset(12, -28), Offset(24, -34), Offset(22, 4)], const Color(0xFFF4FBFF));
      poly(c, const [Offset(10, -26), Offset(24, -38), Offset(32, -26), Offset(20, -18)], const Color(0xFFC6E5F8));
      poly(c, const [Offset(30, -30), Offset(54, -22), Offset(28, -20)], const Color(0xFFF2A65A));
      poly(c, const [Offset(12, -28), Offset(-6, -38), Offset(20, -36)], const Color(0xFF4F7FB0));
      oval(c, 24, -28, 7, 7, eye);
      oval(c, 25.5, -28, 3, 4, ink);
    default: // The Hush: a cloud with the winds corked inside.
      for (var i = 0; i < 10; i++) {
        final a = i * pi / 5 + t * .01;
        oval(c, cos(a) * 26, sin(a) * 20 + 2, 32 + sin(t * .05 + i) * 4, 30, i.isEven ? const Color(0xFF6B6285) : const Color(0xFF524B6B));
      }
      oval(c, 0, 2, 54, 46, const Color(0xFF3E3857));
      for (final (i, col) in const [(0, kiteRed), (1, kiteGold), (2, Color(0xFF2F9C95)), (3, paper)]) {
        final x = -18.0 + i * 12, y = 19 + sin(t * .06 + i) * 2;
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: 8, height: 12), const Radius.circular(3)), fill(col));
        c.drawRect(Rect.fromCenter(center: Offset(x, y - 8), width: 4, height: 4), fill(const Color(0xFFB98A5E)));
      }
      eyes(-9, -7, 20, 7);
  }
  c.restore();
}
