import 'package:flutter/material.dart';
import '../render/figures.dart';
import '../render/look.dart';
import '../render/scene.dart';
import '../sim/levels.dart';
import 'play.dart';
import 'settings.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(minutes: 10));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Game.of(context).sound.music('title');
    MediaQuery.disableAnimationsOf(context) ? _clock.stop() : _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    final sound = Game.of(context).sound;
    await go(context, page);
    sound.music('title');
  }

  @override
  Widget build(BuildContext context) {
    final store = Game.of(context).store;
    return Scaffold(body: Stack(fit: StackFit.expand, children: [
      RepaintBoundary(child: CustomPaint(painter: _TitleArt(_clock))),
      SafeArea(minimum: const EdgeInsets.fromLTRB(40, 14, 28, 18), child: ListenableBuilder(listenable: store, builder: (context, _) => Row(children: [
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text('Kitepaw', style: head(66).copyWith(letterSpacing: -1))),
          Text('Panda Adventure', style: head(24, const Color(0xFF8E2416))),
          const SizedBox(height: 22),
          Tag(store.cleared == 0 ? 'Start' : store.cleared >= levels.length ? 'Play again' : 'Level ${store.next + 1}', primary: true, icon: Icons.play_arrow_rounded,
            onTap: () => store.cleared >= levels.length ? _open(const Isles()) : _open(Play(store.next))),
          const SizedBox(height: 14),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Tag('Isles', icon: Icons.map_rounded, onTap: () => _open(const Isles())),
            const SizedBox(width: 12),
            Tag('Settings', icon: Icons.tune_rounded, onTap: () => _open(const Settings())),
          ]),
        ]))),
        const Spacer(),
      ]))),
    ]));
  }
}

/// Zuno drifting over the first isle; the same painter as the game itself.
class _TitleArt extends CustomPainter {
  _TitleArt(this.clock) : super(repaint: clock);
  final AnimationController clock;
  final _scene = Scene(openLevel(0));

  @override
  void paint(Canvas c, Size s) {
    final t = clock.value * 36000;
    _scene
      ..t = t.floor()
      ..backdrop(c, s, t * .7);
    final k = s.height / 330;
    c.save();
    c.translate(s.width * .74, s.height * .74 + 8 * k * _wave(t));
    c.scale(k * 3);
    c.rotate(.05 * _wave(t * .7));
    zuno(c, t: t, vy: 1, ground: false, glide: true);
    c.restore();
  }

  static double _wave(double t) => (((t / 110) % 2) - 1).abs() * 2 - 1;
  @override
  bool shouldRepaint(_TitleArt oldDelegate) => false;
}

/// All levels, one isle per card.
class Isles extends StatefulWidget {
  const Isles({super.key});
  @override
  State<Isles> createState() => _IslesState();
}

class _IslesState extends State<Isles> {
  PageController? _page;

  @override
  void dispose() {
    _page?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Game.of(context).store;
    _page ??= PageController(viewportFraction: .82, initialPage: store.next ~/ perIsle);
    return ListenableBuilder(listenable: store, builder: (context, _) => Sheet(
      title: 'Kite Isles',
      trailing: Semantics(label: '${store.allFeathers} of ${levels.length * 3 - isles.length * 3} feathers', excludeSemantics: true, child: Row(children: [
        const FeatherMark(true, size: 26), const SizedBox(width: 4), Text('${store.allFeathers}/${levels.length * 3 - isles.length * 3}', style: head(18)), const SizedBox(width: 12)])),
      child: PageView(controller: _page, children: [
        for (var i = 0; i < isles.length; i++) Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 16), child: _IsleCard(i)),
      ])));
  }
}

class _IsleCard extends StatelessWidget {
  const _IsleCard(this.isle);
  final int isle;
  @override
  Widget build(BuildContext context) {
    final g = Game.of(context), look = looks[isle];
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: ink, width: 2.6), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: look.sky)),
      child: Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${isle + 1}. ${isles[isle]}', style: head(21, isle == 1 || isle == 3 ? paper : ink)),
        const SizedBox(height: 8),
        Expanded(child: Column(children: [
          for (var r = 0; r < 2; r++) Expanded(child: Row(children: [
            for (var k = 0; k < 3; k++) Expanded(child: Padding(padding: const EdgeInsets.all(4), child: _tile(context, g, isle * perIsle + r * 3 + k))),
          ])),
        ])),
      ])));
  }

  Widget _tile(BuildContext context, Game g, int n) {
    final open = g.store.isOpen(n), boss = n % perIsle == 5, found = g.store.feathers(n), done = n < g.store.cleared;
    return Press(
      label: 'Level ${n + 1}, ${levels[n].name}. ${!open ? 'Locked' : boss ? (done ? 'Beaten' : 'Boss') : '${found.length} of 3 feathers'}',
      onTap: open ? () async {
        await go(context, Play(n));
        g.sound.music('title');
      } : null,
      child: Container(
        width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: open ? paper : paper.withValues(alpha: .45), border: Border.all(color: open ? ink : ink.withValues(alpha: .4), width: 2)),
        child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${n + 1}', style: head(22, boss && open ? kiteRed : ink)),
          Text(levels[n].name, style: body(12.5, ink)),
          const SizedBox(height: 2),
          if (!open) const Icon(Icons.lock_rounded, size: 18, color: ink)
          else if (boss) Icon(done ? Icons.check_circle_rounded : Icons.flag_rounded, size: 18, color: kiteRed)
          else Feathers(found, size: 18),
        ]))));
  }
}
