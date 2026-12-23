import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitepaw/audio.dart';
import 'package:kitepaw/main.dart';
import 'package:kitepaw/store.dart';
import 'package:kitepaw/ui/home.dart';
import 'package:kitepaw/ui/play.dart';
import 'package:kitepaw/ui/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Store> open(WidgetTester t, {Widget home = const Home(), Size size = const Size(844, 390), Map<String, Object> saved = const {}, double text = 1}) async {
  SharedPreferences.setMockInitialValues(saved);
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final store = Store(await SharedPreferences.getInstance());
  await t.pumpWidget(Kitepaw(store: store, sound: Sound(store), home: home));
  await t.pump(const Duration(milliseconds: 300));
  return store;
}

Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(microseconds: 16667));
  }
}

void main() {
  setUpAll(() async {
    for (final (f, a) in const [('Fredoka', 'Fredoka-SemiBold'), ('Jakarta', 'PlusJakartaSans-500')]) {
      await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$a.ttf'))).load();
    }
  });

  for (final size in const [Size(568, 320), Size(844, 390), Size(1366, 1024)]) {
    testWidgets('every screen fits $size with large text', (t) async {
      for (final page in const [Home(), Isles(), Settings(), Play(0), Play(1), Play(5)]) {
        await open(t, home: page, size: size, text: 1.3, saved: {'cleared': 24});
        expect(t.takeException(), null, reason: '$page');
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('start, read the story, run and pause', (t) async {
    await open(t);
    await t.tap(find.text('Start'));
    await frames(t, 30);
    await t.tap(find.text('Fly'));
    await frames(t, 20);
    final s = t.state<PlayState>(find.byType(Play)), x = s.w.me.x;
    final g = await t.startGesture(t.getCenter(find.byIcon(Icons.arrow_forward_rounded)));
    await frames(t, 40);
    expect(s.w.me.x, greaterThan(x + 60));
    // A second finger jumps while the first keeps running.
    final j = await t.startGesture(t.getCenter(find.bySemanticsLabel('Jump, hold to glide')));
    await frames(t, 6);
    expect(s.w.grounded, false);
    expect(s.w.pad.dx, 1);
    await j.up();
    await g.up();
    await frames(t, 2);
    expect(s.w.pad.dx, 0);
    await t.tap(find.bySemanticsLabel('Pause'));
    await frames(t, 20);
    final clock = s.w.clock;
    await frames(t, 20);
    expect(s.w.clock, clock);
    await t.tap(find.text('Leave'));
    await frames(t, 30);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('winning saves progress and opens the next level', (t) async {
    final store = await open(t, home: const Play(1));
    final w = t.state<PlayState>(find.byType(Play)).w;
    w.found.add(2);
    w.me.x = w.rows.map((r) => r.indexOf('E')).reduce((a, b) => a > b ? a : b) * 32.0;
    w.me.y = w.rows.indexWhere((r) => r.contains('E')) * 32.0;
    await frames(t, 110);
    expect(find.text('Level 2 clear'), findsOneWidget);
    expect(store.cleared, 2);
    expect(store.feathers(1), {2});
    await t.tap(find.text('Next'));
    await frames(t, 30);
    expect(t.widget<Play>(find.byType(Play)).level, 2);
  });

  testWidgets('locked levels stay shut', (t) async {
    await open(t, home: const Isles());
    await t.tap(find.text('Warm Air'));
    await frames(t, 30);
    expect(find.byType(Play), findsNothing);
  });

  testWidgets('privacy and terms open; damaged saves do no harm', (t) async {
    await open(t, home: const Settings(), saved: {'cleared': 'x', 'feathers.0': 99, 'music': 3});
    for (final p in ['Privacy policy', 'Terms of service']) {
      await t.scrollUntilVisible(find.text(p), 80);
      await t.ensureVisible(find.text(p));
      await t.pump();
      await t.tap(find.text(p));
      await frames(t, 30);
      expect(find.textContaining('Last updated'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back'));
      await frames(t, 30);
    }
  });

  test('reset clears progress and keeps settings', () async {
    SharedPreferences.setMockInitialValues({'music': false});
    final s = Store(await SharedPreferences.getInstance())..finish(0, {0, 1}, 30);
    expect((s.cleared, s.allFeathers, s.bells(0)), (1, 2, 30));
    s.finish(0, {2}, 10);
    expect((s.feathers(0).length, s.bells(0)), (3, 30));
    await s.reset();
    expect((s.cleared, s.allFeathers, s.music), (0, 0, false));
  });
}
