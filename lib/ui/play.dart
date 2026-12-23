import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../render/look.dart';
import '../render/scene.dart';
import '../sim/levels.dart';
import '../sim/world.dart';
import 'controls.dart';
import 'widgets.dart';

const _tips = {
  0: 'Hold jump in the air to open your kite.',
  1: 'Spiny hogs cannot be stomped. Use your ribbon.',
  2: 'Open the kite in warm air to rise.',
  3: 'Jump against a wall to kick off it.',
  4: 'Drums bounce you high. Kite ferries carry you.',
  5: 'Wait for the charge to end, then strike.',
  6: 'Cracked ledges fall soon after you land.',
};

const _story = {
  0: 'The Hush, a cloud that hates noise, has bottled the four winds. Zuno takes grandmother\'s patched kite and sets off to let them out.',
  6: 'The west wind is free! It blows down into the hollows, where lamps have burned alone for years.',
  12: 'The south wind is free! It lifts Zuno up to peaks so high that sound itself freezes.',
  18: 'The east wind is free! Only the north is left, and the Hush is holding it tight.',
};

class Play extends StatefulWidget {
  const Play(this.level, {super.key});
  final int level;
  @override
  State<Play> createState() => PlayState();
}

class PlayState extends State<Play> with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier(0);
  final _keys = FocusNode();
  late Scene scene;
  late final Ticker _ticker = createTicker(_tick);
  late final AppLifecycleListener _life;
  Duration _last = Duration.zero;
  bool _ready = false, paused = false, ended = false;
  late bool _intro = _story.containsKey(widget.level);
  World get w => scene.w;
  bool get _boss => widget.level % perIsle == 5;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onInactive: _pause);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final g = Game.of(context);
    scene = Scene(openLevel(widget.level, feathers: g.store.feathers(widget.level)), calm: g.store.calm || MediaQuery.disableAnimationsOf(context));
    g.sound.music(_boss ? 'boss' : 'isle${widget.level ~/ perIsle}');
    _ticker.start();
  }

  @override
  void dispose() {
    _life.dispose();
    _ticker.dispose();
    _frame.dispose();
    _keys.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    // A long stall is dropped rather than played back in a rush.
    if (now - _last > const Duration(milliseconds: 100)) _last = now - const Duration(milliseconds: 17);
    var moved = false;
    while (now - _last >= const Duration(microseconds: 16000)) {
      _last += const Duration(microseconds: 16667);
      if (paused || _intro) continue;
      moved = true;
      if (scene.frozen) continue;
      w.step();
      scene.tick();
      Game.of(context).sound.cues(w.cues);
    }
    if (moved) _frame.value++;
    if (w.won > 75 && !ended) {
      Game.of(context).store.finish(widget.level, w.found, w.bells);
      setState(() => ended = true);
    }
  }

  void _pause() {
    if (paused || ended || _intro || !mounted) return;
    w.pad.clear();
    setState(() => paused = true);
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is KeyRepeatEvent) return KeyEventResult.handled;
    final down = e is KeyDownEvent, k = e.logicalKey, p = w.pad;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) {
      p.dx = down ? -1 : p.dx < 0 ? 0 : p.dx;
    } else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD) {
      p.dx = down ? 1 : p.dx > 0 ? 0 : p.dx;
    } else if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.arrowUp) {
      p.jump = down;
    } else if (k == LogicalKeyboardKey.keyX) {
      if (down) p.whip = true;
    } else if (k == LogicalKeyboardKey.escape && down) {
      _pause();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final card = _intro || paused || ended;
    return PopScope(
      canPop: card, onPopInvokedWithResult: (did, _) => did ? null : _pause(),
      child: Scaffold(backgroundColor: ink, body: Focus(focusNode: _keys, autofocus: true, onKeyEvent: _key, child: Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: CustomPaint(painter: _View(scene, _frame))),
        if (!card) Controls(pad: w.pad, store: Game.of(context).store),
        if (!card) _hud(),
        IgnorePointer(ignoring: !card, child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), switchInCurve: easeOut, child: !card ? const SizedBox.shrink() : _card())),
      ]))));
  }

  Widget _hud() => SafeArea(minimum: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Align(alignment: Alignment.topCenter, child: ListenableBuilder(listenable: _frame, builder: (_, _) {
    final b = w.boss, tip = _tips[widget.level];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Semantics(label: '${w.hearts} of 3 hearts', child: Row(children: [
          for (var i = 0; i < 3; i++) Icon(i < w.hearts ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: kiteRed, size: 28, shadows: const [Shadow(color: ink, blurRadius: 3)]),
        ])),
        const SizedBox(width: 14),
        if (!_boss) Feathers(w.found),
        const SizedBox(width: 14),
        const Icon(Icons.notifications_rounded, color: kiteGold, size: 22, shadows: [Shadow(color: ink, blurRadius: 3)]),
        Text(' ${w.bells}', style: head(18, Colors.white).copyWith(shadows: const [Shadow(color: ink, blurRadius: 4)])),
        const Spacer(),
        RoundIcon(Icons.pause_rounded, 'Pause', onTap: _pause),
      ]),
      if (b != null) Semantics(label: '${levels[widget.level].name}: ${b.hp} of ${Boss.maxHp}', excludeSemantics: true, child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < Boss.maxHp; i++) AnimatedContainer(duration: const Duration(milliseconds: 160), width: 30, height: 12, margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: i < b.hp ? kiteRed : ink.withValues(alpha: .4), borderRadius: BorderRadius.circular(5), border: Border.all(color: ink, width: 2))),
      ])),
      if (tip != null) IgnorePointer(child: AnimatedOpacity(opacity: w.clock < 420 ? 1 : 0, duration: const Duration(milliseconds: 200), child: Container(
        margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: ink, width: 2)), child: Text(tip, style: body(15, ink))))),
    ]);
  })));

  Widget _card() {
    final last = widget.level == levels.length - 1;
    final (title, text) = _intro ? (isles[widget.level ~/ perIsle], _story[widget.level]!)
      : paused ? ('Paused', levels[widget.level].name)
      : last ? ('The winds are home', 'The Hush laughs, a small surprised sound, and rains itself away. Every kite on the isles goes up at once.')
      : (_boss ? 'A wind is free!' : 'Level ${widget.level + 1} clear', levels[widget.level].name);
    void leave() => Navigator.of(context).pop();
    void restart() => go(context, Play(widget.level), replace: true);
    return ColoredBox(key: ValueKey((_intro, paused, ended)), color: ink.withValues(alpha: .55), child: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Container(
      constraints: const BoxConstraints(maxWidth: 500), padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
      decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(24), border: Border.all(color: ink, width: 3), boxShadow: const [BoxShadow(color: ink, offset: Offset(0, 6))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: head(29))),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: body(15.5)),
        if (ended && !_boss) ...[const SizedBox(height: 12), Feathers(w.found, size: 44)],
        if (ended) ...[const SizedBox(height: 6), Text('${w.bells} bells', style: head(17))],
        const SizedBox(height: 18),
        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
          if (_intro) Tag('Fly', primary: true, icon: Icons.air_rounded, onTap: () => setState(() => _intro = false)),
          if (paused) Tag('Resume', primary: true, icon: Icons.play_arrow_rounded, onTap: () => setState(() => paused = false)),
          if (ended && !last) Tag('Next', primary: true, icon: Icons.arrow_forward_rounded, onTap: () => go(context, Play(widget.level + 1), replace: true)),
          if (!_intro) Tag('Restart', icon: Icons.replay_rounded, onTap: restart),
          Tag('Leave', icon: Icons.home_rounded, onTap: leave),
        ]),
      ]))))));
  }
}

class _View extends CustomPainter {
  _View(this.scene, Listenable frame) : super(repaint: frame);
  final Scene scene;
  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, size);
  @override
  bool shouldRepaint(_View oldDelegate) => oldDelegate.scene != scene;
}
