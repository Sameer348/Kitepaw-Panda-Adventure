import 'package:flutter/material.dart';
import '../legal.dart';
import '../render/look.dart';
import 'widgets.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Sheet(title: 'Settings', child: ListenableBuilder(listenable: s, builder: (context, _) {
      Widget sw(String t, String note, bool v, ValueChanged<bool> set) => SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero, activeTrackColor: kiteRed, title: Text(t, style: head(17)), subtitle: Text(note, style: body(13)), value: v, onChanged: set);
      Widget link(String t, VoidCallback f) => ListTile(contentPadding: EdgeInsets.zero, title: Text(t, style: head(17)), trailing: const Icon(Icons.chevron_right_rounded, color: inkSoft), onTap: f);
      return Material(type: MaterialType.transparency, child: ListView(padding: const EdgeInsets.fromLTRB(54, 0, 24, 24), children: [
        sw('Music', 'A tune for every isle', s.music, (v) => s.music = v),
        sw('Sound effects', 'Jumps, bells and ribbon cracks', s.sfx, (v) => s.sfx = v),
        sw('Vibration', 'Small taps when you strike or get hurt', s.buzz, (v) => s.buzz = v),
        sw('Calm effects', 'No screen shake, fewer sparks', s.calm, (v) => s.calm = v),
        sw('Left-handed controls', 'Jump on the left, running on the right', s.lefty, (v) => s.lefty = v),
        sw('Larger buttons', 'Easier to hit', s.big, (v) => s.big = v),
        link('Privacy policy', () => go(context, const Legal('Privacy policy', privacyPolicy))),
        link('Terms of service', () => go(context, const Legal('Terms of service', terms))),
        link('Open source licences', () => showLicensePage(context: context, applicationName: 'Kitepaw: Panda Adventure', applicationVersion: '1.0.0')),
        link('Reset progress', () async {
          final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
            backgroundColor: paper, title: Text('Reset progress?', style: head(22)),
            content: Text('This clears every finished level and feather. It cannot be undone.', style: body(15, ink)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Keep it', style: head(16))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Reset', style: head(16, const Color(0xFFC0311C)))),
            ]));
          if (yes ?? false) await s.reset();
        }),
      ]));
    }));
  }
}

class Legal extends StatelessWidget {
  const Legal(this.title, this.parts, {super.key});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Sheet(title: title, child: ListView(padding: const EdgeInsets.fromLTRB(54, 0, 24, 28), children: [
    Text('Last updated $legalDate', style: body(13)),
    for (final (h, t) in parts) ...[const SizedBox(height: 16), Text(h, style: head(18)), const SizedBox(height: 3), Text(t, style: body(15, ink))],
  ]));
}
