import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'sim/world.dart';
import 'store.dart';

/// All sound and vibration. Best effort: a device without audio still plays.
class Sound {
  Sound(this.store) {
    store.addListener(_refresh);
  }
  final Store store;
  final _pools = <String, AudioPool>{};
  AudioPlayer? _music;
  String? _want, _track;
  bool _away = false;

  Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(respectSilence: true, focus: AudioContextConfigFocus.mixWithOthers).build());
      _music = AudioPlayer();
      await _music!.setReleaseMode(ReleaseMode.loop);
      _refresh();
      for (final n in [for (final c in Cue.values) c.name, 'tap']) {
        _pools[n] = await AudioPool.createFromAsset(path: 'audio/$n.wav', maxPlayers: n == 'bell' ? 4 : 2);
      }
    } on Object {
      _music = null; // no audio hardware
    }
  }

  void sfx(String name, [double volume = .7]) {
    if (store.sfx && !_away) _pools[name]?.start(volume: volume).ignore();
  }

  void cues(Iterable<Cue> cues) {
    for (final c in cues) {
      sfx(c.name, switch (c) { Cue.step => .15, Cue.jump || Cue.land || Cue.glide => .35, Cue.whip || Cue.bell => .45, _ => .75 });
      if (!store.buzz) continue;
      if (c == Cue.hit || c == Cue.crack || c == Cue.feather || c == Cue.spring) HapticFeedback.lightImpact().ignore();
      if (c == Cue.hurt || c == Cue.bossHit || c == Cue.lantern) HapticFeedback.mediumImpact().ignore();
    }
  }

  void tap() => sfx('tap');

  void music(String? track) {
    _want = track;
    _refresh();
  }

  /// Quiet while the game is in the background.
  void away(bool v) {
    _away = v;
    _refresh();
  }

  Future<void> _refresh() async {
    final now = store.music && !_away ? _want : null;
    if (now == _track || _music == null) return;
    _track = now;
    try {
      await _music!.stop();
      if (now != null && now == _track) await _music!.play(AssetSource('audio/$now.m4a'), volume: .5);
    } on Object {
      // Music is optional.
    }
  }
}
