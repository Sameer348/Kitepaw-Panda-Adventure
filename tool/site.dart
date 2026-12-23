// Writes docs/ from lib/legal.dart: dart run tool/site.dart
import 'dart:io';
import 'package:kitepaw/legal.dart';

String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;');
String page(String title, String body) => '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>$title</title>
<link rel="icon" href="icon.png"><style>
body{margin:0;background:#fff4df;color:#2b1b2e;font:17px/1.6 system-ui,sans-serif}main{max-width:680px;margin:auto;padding:40px 22px 64px}
h1{line-height:1.15;margin:.3em 0}h2{font-size:1.15em;margin:1.6em 0 .2em}p{margin:.3em 0}a{color:#a32c1a}img{max-width:100%;height:auto;border-radius:18px}
</style></head><body><main>$body</main></body></html>
''';

void main() {
  String legal(String title, List<(String, String)> parts) => page('$title | Kitepaw: Panda Adventure',
    '<p><a href="index.html">Kitepaw: Panda Adventure</a></p><h1>$title</h1><p>Last updated $legalDate</p>${[for (final (h, t) in parts) '<h2>${esc(h)}</h2><p>${esc(t)}</p>'].join()}');
  File('docs/privacy.html').writeAsStringSync(legal('Privacy policy', privacyPolicy));
  File('docs/terms.html').writeAsStringSync(legal('Terms of service', terms));
  File('docs/index.html').writeAsStringSync(page('Kitepaw: Panda Adventure',
    '<img src="banner.png" width="1024" height="500" alt="Zuno the red panda gliding on a patched kite"><h1>Kitepaw: Panda Adventure</h1><p>A free offline platformer about a small red panda and four missing winds. No ads, no purchases, no data collected.</p><p><a href="privacy.html">Privacy policy</a> &middot; <a href="terms.html">Terms of service</a></p>'));
}
