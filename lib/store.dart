import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sim/levels.dart';

/// Settings and progress. Everything stays on this device.
class Store extends ChangeNotifier {
  Store(this._p);
  final SharedPreferences _p;

  bool _b(String k, bool d) {
    final v = _p.get(k);
    return v is bool ? v : d;
  }

  int _i(String k, int hi) {
    final v = _p.get(k);
    return v is int ? v.clamp(0, hi) : 0;
  }

  void _set(String k, Object v) {
    (v is bool ? _p.setBool(k, v) : _p.setInt(k, v as int)).ignore();
    notifyListeners();
  }

  bool get sfx => _b('sfx', true);
  set sfx(bool v) => _set('sfx', v);
  bool get music => _b('music', true);
  set music(bool v) => _set('music', v);
  bool get buzz => _b('buzz', true);
  set buzz(bool v) => _set('buzz', v);

  /// No shaking, fewer sparks.
  bool get calm => _b('calm', false);
  set calm(bool v) => _set('calm', v);
  bool get lefty => _b('lefty', false);
  set lefty(bool v) => _set('lefty', v);
  bool get big => _b('big', false);
  set big(bool v) => _set('big', v);

  /// Levels finished so far; that many plus one are open.
  int get cleared => _i('cleared', levels.length);
  int get next => cleared.clamp(0, levels.length - 1);
  bool isOpen(int level) => level <= cleared;

  Set<int> feathers(int level) {
    final bits = _i('feathers.$level', 7);
    return {for (var i = 0; i < 3; i++) if (bits & 1 << i != 0) i};
  }

  int get allFeathers => [for (var i = 0; i < levels.length; i++) feathers(i).length].fold(0, (a, b) => a + b);
  int bells(int level) => _i('bells.$level', 9999);

  void finish(int level, Set<int> feathers, int bells) {
    if (bells > this.bells(level)) _p.setInt('bells.$level', bells).ignore();
    if (level >= cleared) _p.setInt('cleared', level + 1).ignore();
    _set('feathers.$level', feathers.fold<int>(_i('feathers.$level', 7), (a, f) => a | 1 << f));
  }

  Future<void> reset() async {
    for (final k in _p.getKeys().where((k) => k == 'cleared' || k.startsWith('feathers.') || k.startsWith('bells.')).toList()) {
      await _p.remove(k);
    }
    notifyListeners();
  }
}
