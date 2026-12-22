// Ёрирасони суратҳои Play Market: шрифтҳои воқеӣ (Roboto, Material Icons, Noto Emoji) бор карда,
// экрани воқеии барномаро дар «рамкаи мағоза» (заминаи ранга + сарлавҳа + телефон) ба PNG менависад.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final bool storeShotsEnabled = Platform.environment['STORE_SHOTS'] == '1';
final String storeOut = Platform.environment['STORE_OUT'] ?? '/tmp/nigoh_store';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    if (File(p).existsSync()) {
      loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
    }
  }
  await loader.load();
}

Future<void> loadRealFonts() async {
  final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final candidates = [
    '$flutterRoot/bin/cache/artifacts/material_fonts',
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts',
  ];
  final dir = candidates.firstWhere((d) => Directory(d).existsSync(), orElse: () => candidates.first);
  await _font('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) '$dir/Roboto-$w.ttf',
  ]);
  // Матнҳое, ки шрифти мавзӯъро намегиранд, дар тестҳо шрифти «FlutterTest»-ро мегиранд — онро ҳам Roboto мекунем.
  for (final alias in ['Ahem', 'packages/flutter_test/Ahem', 'sans-serif', 'Roboto Flex']) {
    await _font(alias, [
      for (final w in ['Regular', 'Medium', 'Bold', 'Black']) '$dir/Roboto-$w.ttf',
    ]);
  }
  await _font('FlutterTest', [
    for (final w in ['Regular', 'Medium', 'Bold', 'Black']) '$dir/Roboto-$w.ttf',
    '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
  ]);
  await _font('MaterialIcons', ['$dir/MaterialIcons-Regular.otf']);
  await _font('NotoColorEmoji', ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
}

/// Мавзӯъ бо шрифти воқеӣ ва эмодзи.
ThemeData withRealFonts(ThemeData t) => t.copyWith(
  textTheme: t.textTheme.apply(fontFamily: 'Roboto', fontFamilyFallback: const ['NotoColorEmoji']),
  primaryTextTheme: t.primaryTextTheme.apply(fontFamily: 'Roboto', fontFamilyFallback: const ['NotoColorEmoji']),
);

/// Андозаи сурат: 1080×1920 (9:16) — талаботи Google Play.
const shotSize = Size(1080, 1920);
const _dpr = 2.0; // 540×960 логикӣ

void setStoreView(WidgetTester tester) {
  tester.view.physicalSize = shotSize;
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);
}

/// Рамкаи мағоза: заминаи градиент, сарлавҳа ва зерсарлавҳа, экрани барнома дар «телефон».
class StoreFrame extends StatelessWidget {
  const StoreFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.screen,
    this.dark = false,
  });
  final String title;
  final String subtitle;
  final List<Color> colors;
  final Widget screen;
  final bool dark;

  // Экрани дохили телефон бо андозаи телефони воқеӣ (393×852) кашида ва хурд карда мешавад.
  static const phone = Size(393, 852);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        ),
        child: Column(
          children: [
            const SizedBox(height: 46),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontFamilyFallback: ['NotoColorEmoji'],
                  color: Colors.white,
                  fontSize: 36,
                  height: 1.12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.4,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontFamilyFallback: const ['NotoColorEmoji'],
                  color: Colors.white.withValues(alpha: .88),
                  fontSize: 18.5,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 26),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: FittedBox(
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: phone.width + 24,
                    height: phone.height + 24,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1222),
                      borderRadius: BorderRadius.circular(58),
                      boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 40, offset: Offset(0, 18))],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(46),
                      child: MediaQuery(
                        data: const MediaQueryData(
                          size: phone,
                          devicePixelRatio: 3,
                          padding: EdgeInsets.only(top: 36, bottom: 16),
                          viewPadding: EdgeInsets.only(top: 36, bottom: 16),
                        ),
                        child: SizedBox.fromSize(size: phone, child: screen),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final storeBoundary = GlobalKey();

/// Матнҳое, ки оилаи шрифт надоранд (дар тест «қуттича» мешаванд), ба Roboto мегузаранд.
void _fixFonts(RenderObject node) {
  if (node is RenderParagraph) {
    final text = node.text;

    final family = text.style?.fontFamily;
    final noEmoji = (text.style?.fontFamilyFallback ?? const []).isEmpty;
    if (family == null || family == 'FlutterTest' || noEmoji) {
      final fixed = (text.style ?? const TextStyle()).copyWith(
        fontFamily: family == null || family == 'FlutterTest' ? 'Roboto' : family,
        fontFamilyFallback: const ['NotoColorEmoji'],
      );
      if (text is TextSpan && text.children == null) {
        node.text = TextSpan(text: text.text, style: fixed);
        node.visitChildren(_fixFonts);
        return;
      }
      node.text = TextSpan(
        style: (text.style ?? const TextStyle()).copyWith(
          fontFamily: family == null || family == 'FlutterTest' ? 'Roboto' : family,
          fontFamilyFallback: const ['NotoColorEmoji'],
        ),
        children: [text],
      );
    }
  }
  node.visitChildren(_fixFonts);
}

/// Тамоми экранро ба PNG менависад.
Future<void> saveShot(WidgetTester tester, String name) async {
  _fixFonts(storeBoundary.currentContext!.findRenderObject()!);
  await tester.pump();
  await tester.runAsync(() async {
    // Сурат ва шрифтҳо пурра кашида шаванд.
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
  final boundary = storeBoundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: _dpr);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(storeOut).createSync(recursive: true);
    File('$storeOut/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Widget storeRoot(Widget frame) => RepaintBoundary(key: storeBoundary, child: frame);
