// Plays six levels by itself on a real phone and prints frame times:
// flutter run --profile -t tool/demo.dart -d <device>
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kitepaw/audio.dart';
import 'package:kitepaw/main.dart';
import 'package:kitepaw/store.dart';
import 'package:kitepaw/ui/play.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final store = Store(await SharedPreferences.getInstance()), sound = Sound(store);
  await sound.init();
  final times = <FrameTiming>[];
  WidgetsBinding.instance.addTimingsCallback(times.addAll);
  for (final level in const [1, 8, 13, 19, 5, 23]) {
    final key = GlobalKey<PlayState>();
    runApp(Kitepaw(key: UniqueKey(), store: store, sound: sound, home: Play(level, key: key)));
    await Future<void>.delayed(const Duration(seconds: 1));
    times.clear();
    var n = 0;
    final t = Timer.periodic(const Duration(milliseconds: 50), (_) {
      n++;
      key.currentState?.w.pad
        ?..dx = 1
        ..jump = n % 22 < 15
        ..whip = n % 12 == 0;
    });
    await Future<void>.delayed(const Duration(seconds: 6));
    t.cancel();
    final build = [for (final f in times) f.buildDuration.inMicroseconds]..sort(), raster = [for (final f in times) f.rasterDuration.inMicroseconds]..sort();
    final late = times.where((f) => f.buildDuration.inMicroseconds > 16600 || f.rasterDuration.inMicroseconds > 16600).length;
    debugPrint('DEMO level ${level + 1}: ${times.length} frames, build p95 ${build[build.length * 95 ~/ 100] / 1000} ms, raster p95 ${raster[raster.length * 95 ~/ 100] / 1000} ms, late $late, x ${key.currentState!.w.me.x ~/ 32}');
  }
  debugPrint('DEMO end');
}
