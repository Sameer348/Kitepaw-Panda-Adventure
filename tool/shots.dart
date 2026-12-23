// Renders frames of a level without a device: flutter test tool/shots.dart --dart-define=LEVELS=1,7,13,19
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/render/scene.dart';
import 'package:kitepaw/sim/levels.dart';

const pick = String.fromEnvironment('LEVELS', defaultValue: '1,7,13,19,6,12,18,24');

void main() => testWidgets('shots', (t) async => t.runAsync(() async {
  Directory('build/shots').createSync(recursive: true);
  for (final n in pick.split(',').map(int.parse)) {
    final w = openLevel(n - 1), s = Scene(w);
    final boss = w.boss != null;
    for (var i = 0; i < (boss ? 150 : 100); i++) {
      w.pad
        ..dx = i < 75 ? 1 : .6
        ..jump = i > 52
        ..whip = i == (boss ? 144 : 200);
      w.step();
      s.tick();
    }
    final r = ui.PictureRecorder();
    s.paint(Canvas(r), const Size(1000, 462));
    final img = await r.endRecording().toImage(1000, 462);
    File('build/shots/$n.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
}));
