// Pictures of the menus and controls: flutter test tool/screens.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/ui/home.dart';
import 'package:kitepaw/ui/play.dart';
import 'package:kitepaw/ui/settings.dart';
import '../test/ui_test.dart' show open, frames;

void main() => testWidgets('screens', (t) async {
  await t.runAsync(() async {
    for (final (f, a) in const [('Fredoka', 'Fredoka-SemiBold'), ('Jakarta', 'PlusJakartaSans-500')]) {
      await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$a.ttf'))).load();
    }
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    Directory('build/shots').createSync(recursive: true);
  });
  const saved = {'cleared': 8, 'feathers.0': 7, 'feathers.1': 5, 'feathers.6': 2};
  for (final (n, page) in const [('home', Home()), ('isles', Isles()), ('play', Play(1)), ('boss', Play(5)), ('intro', Play(6)), ('settings', Settings())]) {
    await open(t, home: page, saved: saved);
    await frames(t, 60);
    Future<void> snap(String name) => t.runAsync(() async {
      final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
      final img = await layer.toImage(const Rect.fromLTWH(0, 0, 844, 390));
      File('build/shots/$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
    await snap(n);
    if (n == 'play') {
      await t.tap(find.bySemanticsLabel('Pause'));
      await frames(t, 30);
      await snap('pause');
      final w = t.state<PlayState>(find.byType(Play));
      await t.tap(find.text('Resume'));
      await frames(t, 10);
      w.w
        ..found.addAll({0, 2})
        ..bells = 41
        ..won = 60;
      await frames(t, 40);
      await snap('clear');
    }
    await t.pumpWidget(const SizedBox());
  }
});
