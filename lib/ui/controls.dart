import 'dart:math';
import 'package:flutter/material.dart';
import '../render/look.dart';
import '../sim/world.dart';
import '../store.dart';

/// Touch controls on raw pointers, so running, gliding and striking work together.
class Controls extends StatefulWidget {
  const Controls({super.key, required this.pad, required this.store});
  final Pad pad;
  final Store store;
  @override
  State<Controls> createState() => _ControlsState();
}

class _ControlsState extends State<Controls> {
  int? _finger;
  double _dir = 0;
  final _held = <String, int>{};

  @override
  void dispose() {
    widget.pad.clear();
    super.dispose();
  }

  void _steer(double dx, double w) {
    // A thin dead zone in the middle; the thumb can slide from side to side.
    final d = (dx - w / 2).abs() < w * .06 ? 0.0 : (dx - w / 2).sign;
    widget.pad.dx = d;
    if (d != _dir) setState(() => _dir = d);
  }

  void _release(int pointer) {
    if (pointer != _finger) return;
    _finger = null;
    widget.pad.dx = 0;
    setState(() => _dir = 0);
  }

  Widget _button(String id, IconData icon, double size, Color color) {
    void set(int pointer, bool down) {
      if (down) {
        _held[id] = pointer;
      } else if (_held[id] != pointer) {
        return;
      } else {
        _held.remove(id);
      }
      if (id == 'Jump') widget.pad.jump = down;
      if (id == 'Ribbon' && down) widget.pad.whip = true;
      setState(() {});
    }

    final on = _held.containsKey(id);
    return Semantics(button: true, label: id == 'Jump' ? 'Jump, hold to glide' : id, excludeSemantics: true, child: Listener(
      behavior: HitTestBehavior.opaque, onPointerDown: (e) => set(e.pointer, true), onPointerUp: (e) => set(e.pointer, false), onPointerCancel: (e) => set(e.pointer, false),
      child: AnimatedScale(scale: on ? .92 : 1, duration: const Duration(milliseconds: 60), child: Container(
        width: size, height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: on ? .95 : .62), border: Border.all(color: ink.withValues(alpha: .8), width: 2.4)),
        child: Icon(icon, size: size * .5, color: ink)))));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), safe = MediaQuery.paddingOf(context), lefty = widget.store.lefty;
    final k = (widget.store.big ? 1.2 : 1.0) * (size.height / 390).clamp(.88, 1.45), pw = 172.0 * k, ph = 84.0 * k;
    final side = max(22.0, max(safe.left, safe.right)), low = max(18.0, safe.bottom);
    final jump = Padding(padding: EdgeInsets.only(bottom: 20 * k), child: _button('Jump', Icons.paragliding_rounded, 92 * k, kiteGold));
    final whip = _button('Ribbon', Icons.gesture_rounded, 74 * k, const Color(0xFFFF8A75));
    return Stack(children: [
      Positioned(
        left: lefty ? null : side - 12, right: lefty ? side - 12 : null, bottom: low - 12,
        child: Semantics(label: 'Run left or right', child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            _finger = e.pointer;
            _steer(e.localPosition.dx, pw + 24);
          },
          onPointerMove: (e) => e.pointer == _finger ? _steer(e.localPosition.dx, pw + 24) : null,
          onPointerUp: (e) => _release(e.pointer), onPointerCancel: (e) => _release(e.pointer),
          child: Padding(padding: const EdgeInsets.fromLTRB(12, 40, 12, 12), child: SizedBox(width: pw, height: ph, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final d in const [-1.0, 1.0]) Expanded(child: AnimatedContainer(
              duration: const Duration(milliseconds: 60), margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: paper.withValues(alpha: _dir == d ? .95 : .55), border: Border.all(color: ink.withValues(alpha: .8), width: 2.4),
                borderRadius: BorderRadius.horizontal(left: Radius.circular(d < 0 ? 40 * k : 14), right: Radius.circular(d > 0 ? 40 * k : 14))),
              child: Icon(d < 0 ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, color: ink, size: 34 * k))),
          ])))))),
      Positioned(left: lefty ? side : null, right: lefty ? null : side, bottom: low, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: lefty
        ? [jump, SizedBox(width: 12 * k), whip] : [whip, SizedBox(width: 12 * k), jump])),
    ]);
  }
}
