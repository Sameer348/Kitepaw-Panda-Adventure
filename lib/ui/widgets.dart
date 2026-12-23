import 'package:flutter/material.dart';
import '../audio.dart';
import '../render/look.dart';
import '../render/scene.dart';
import '../store.dart';

const easeOut = Cubic(.23, 1, .32, 1), inkSoft = Color(0xFF6A5160);

TextStyle head(double s, [Color c = ink]) => TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.15);
TextStyle body([double s = 15, Color c = inkSoft]) => TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500, fontSize: s, color: c, height: 1.45);

/// Shared by every screen.
class Game extends InheritedWidget {
  const Game({super.key, required this.store, required this.sound, required super.child});
  final Store store;
  final Sound sound;
  static Game of(BuildContext c) => c.getInheritedWidgetOfExactType<Game>()!;
  @override
  bool updateShouldNotify(Game oldWidget) => false;
}

Future<T?> go<T>(BuildContext c, Widget page, {bool replace = false}) {
  final r = PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 240), reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (c, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOut), child: child));
  return replace ? Navigator.of(c).pushReplacement(r) : Navigator.of(c).push(r);
}

/// Anything pressable: shrinks at once under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, required this.label});
  final VoidCallback? onTap;
  final Widget child;
  final String label;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  void _tap() {
    Game.of(context).sound.tap();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true, enabled: on, label: widget.label, excludeSemantics: true, onTap: on ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null, onTapCancel: () => _set(false), onTapUp: (_) => _set(false), onTap: on ? _tap : null,
        child: AnimatedScale(scale: _down ? .95 : 1, duration: Duration(milliseconds: _down ? 80 : 160), curve: easeOut, child: widget.child)));
  }
}

/// A cut-paper button with a solid drop edge.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.onTap, this.primary = false, this.icon});
  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool primary;
  @override
  Widget build(BuildContext context) => Press(onTap: onTap, label: text, child: Container(
    constraints: const BoxConstraints(minHeight: 50), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14), color: primary ? kiteRed : paper, border: Border.all(color: ink, width: 2.4),
      boxShadow: const [BoxShadow(color: ink, offset: Offset(0, 4))]),
    child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icon != null) ...[Icon(icon, color: primary ? Colors.white : ink, size: 22), const SizedBox(width: 8)],
      Flexible(child: Text(text, style: head(19, primary ? Colors.white : ink))),
    ])));
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, {super.key, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(label: label, onTap: onTap, child: SizedBox.square(dimension: 52, child: Center(child: Container(
    width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: paper, border: Border.all(color: ink, width: 2.2)),
    child: Icon(icon, color: ink, size: 24)))));
}

/// A paper page with a back button and a title.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(minimum: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [
    Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      RoundIcon(Icons.arrow_back_rounded, 'Back', onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(width: 10),
      Expanded(child: Semantics(header: true, child: Text(title, style: head(24), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ?trailing,
    ])),
    Expanded(child: child),
  ])));
}

class FeatherMark extends StatelessWidget {
  const FeatherMark(this.on, {super.key, this.size = 22, this.color = kiteRed});
  final bool on;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FeatherPaint(on, color));
}

class _FeatherPaint extends CustomPainter {
  const _FeatherPaint(this.on, this.color);
  final bool on;
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 36);
    feather(c, const Offset(18, 18), 0, color, ghost: !on);
  }

  @override
  bool shouldRepaint(_FeatherPaint o) => o.on != on || o.color != color;
}

class Feathers extends StatelessWidget {
  const Feathers(this.found, {super.key, this.size = 22});
  final Set<int> found;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(label: '${found.length} of 3 feathers', child: Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < 3; i++) FeatherMark(found.contains(i), size: size),
  ]));
}
