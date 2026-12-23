// Draws the icon and store pictures from the game itself: flutter test tool/art.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/render/figures.dart';
import 'package:kitepaw/render/look.dart';
import 'package:kitepaw/render/scene.dart';
import 'package:kitepaw/sim/levels.dart';
import 'package:kitepaw/sim/world.dart';
import '../test/bot.dart';

Future<void> save(String path, double w, double h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w.round(), h.round());
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void iconBack(Canvas c, double s) {
  final r = Rect.fromLTWH(0, 0, s, s);
  c.drawRect(r, Paint()..shader = const RadialGradient(center: Alignment(.25, -.35), radius: 1.1, colors: [Color(0xFFFFF0C4), Color(0xFFFFC46B), Color(0xFFF2784B)]).createShader(r));
}

/// Zuno under the open kite, filling [s] by [fillK].
void iconHero(Canvas c, double s, double fillK) {
  c.save();
  c.translate(s / 2, s / 2);
  c.scale(s * fillK / 88);
  c.rotate(-.1);
  c.translate(2, 39);
  zuno(c, t: 32, vy: 1, ground: false, glide: true);
  c.restore();
}

void words(Canvas c, String s, double size, Color col, Offset at, double width, {TextAlign align = TextAlign.left}) {
  final p = TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: size, height: 1.08, color: col)), textDirection: TextDirection.ltr, textAlign: align)..layout(minWidth: width, maxWidth: width);
  p.paint(c, at);
}

/// Plays a level on the search bot's route until [when] holds, so each picture is real play.
Scene stage(int level, bool Function(World) when) {
  final w = openLevel(level - 1), end = search(terrain(openLevel(level - 1)), goal: when);
  w.me
    ..x = end.me.x
    ..y = end.me.y;
  w
    ..vx = end.vx
    ..vy = end.vy
    ..face = end.face;
  final s = Scene(w);
  for (var i = 0; i < 14; i++) {
    w.pad
      ..dx = 1
      ..jump = true;
    w.step();
    s.tick();
  }
  return s..camY = w.me.cy - 20;
}

Scene fight(int level, int until) {
  final w = openLevel(level - 1), s = Scene(w);
  for (var i = 0; i < until; i++) {
    final d = w.boss!.cx - w.me.cx;
    w.pad
      ..dx = d.abs() > 88 ? d.sign : 0
      ..jump = i > until - 30
      ..whip = i == until - 6;
    w.step();
    s.tick();
  }
  w.safe = 0;
  return s;
}

void main() => testWidgets('art', (t) async => t.runAsync(() async {
  await (FontLoader('Fredoka')..addFont(rootBundle.load('assets/fonts/Fredoka-SemiBold.ttf'))).load();
  const res = 'android/app/src/main/res', ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  void full(Canvas c, double s) {
    iconBack(c, s);
    iconHero(c, s, .92);
  }

  await save('store/icon_1024.png', 1024, 1024, (c) => full(c, 1024));
  await save('store/play_icon_512.png', 512, 512, (c) => full(c, 512));
  for (final f in Directory(ios).listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
    final b = f.readAsBytesSync().buffer.asByteData(), s = b.getUint32(16).toDouble();
    await save(f.path, s, s, (c) => full(c, s));
  }
  for (final (d, k) in const [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
    await save('$res/mipmap-$d/ic_launcher.png', 48 * k, 48 * k, (c) => full(c, 48 * k));
    await save('$res/mipmap-$d/ic_launcher_background.png', 108 * k, 108 * k, (c) => iconBack(c, 108 * k));
    await save('$res/mipmap-$d/ic_launcher_foreground.png', 108 * k, 108 * k, (c) => iconHero(c, 108 * k, .56));
  }
  File('$res/mipmap-anydpi-v26/ic_launcher.xml')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@mipmap/ic_launcher_background"/>\n    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n');

  await save('store/feature_graphic_1024x500.png', 1024, 500, (c) {
    Scene(openLevel(0)).backdrop(c, const Size(1024, 500), 420);
    c.save();
    c.translate(770, 418);
    c.scale(4.1);
    c.rotate(-.06);
    zuno(c, t: 32, vy: 1, ground: false, glide: true);
    c.restore();
    words(c, 'Kitepaw', 118, ink, const Offset(56, 150), 520);
    words(c, 'Panda Adventure', 46, const Color(0xFF8E2416), const Offset(62, 278), 520);
  });

  bool air(World w, int col) => w.me.x > col * 32 && w.gliding;
  final shots = [
    ('Open your kite and glide', stage(2, (w) => air(w, 23) && w.me.y < 17 * 32)),
    ('Beat big bosses', fight(6, 118)),
    ('Ride the warm air', stage(13, (w) => air(w, 7) && w.vy < -3)),
    ('Explore glowing hollows', stage(7, (w) => air(w, 25))),
    ('Cross the silent sky', stage(19, (w) => air(w, 13))),
    ('Find hidden feathers', stage(1, (w) => air(w, 27))),
  ];
  for (final (dir, w, h) in const [('play_phone', 1920.0, 1080.0), ('play_tablet', 2560.0, 1600.0), ('ios_6.9', 2868.0, 1320.0), ('ipad_13', 2752.0, 2064.0)]) {
    for (final (i, (text, s)) in shots.indexed) {
      await save('store/screenshots/$dir/${i + 1}.png', w, h, (c) {
        final top = h * .17, side = w * .035;
        c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = i.isEven ? kiteGold : const Color(0xFFF58A6B));
        words(c, text, h * .078, ink, Offset(0, top * .27), w, align: TextAlign.center);
        final r = RRect.fromRectAndRadius(Rect.fromLTRB(side, top, w - side, h - side), Radius.circular(h * .035));
        c.save();
        c.clipRRect(r);
        c.translate(side, top);
        s.paint(c, Size(w - side * 2, h - side - top));
        c.restore();
        c.drawRRect(r, line(ink, h * .008));
      });
    }
  }
}));
