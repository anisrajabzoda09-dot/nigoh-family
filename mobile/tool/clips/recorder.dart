// Файл: сабти клипҳои воқеии экранҳои NIGOH барои «Ҳамаи функсияҳо».
// Экранҳои ҳақиқии барнома (ҳамон код) бо ҳарфҳои Roboto ва харитаи воқеии OpenStreetMap
// дар flutter_test кашида мешаванд; кадрҳо PNG сабт мешаванд, баъд ffmpeg онҳоро ба WebP-и
// аниматсионӣ табдил медиҳад (scripts/video/feature_clips.sh).

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
    '${Platform.environment['HOME']}/develop/flutter';

/// Ҳарфҳои Roboto ва нишонаҳои Material-ро бор мекунад (дар тест ба ҷои қуттиҳо).
Future<void> loadRealFonts() async {
  final dir = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  // «FlutterTest» — шрифти пешфарзи flutter_test (қуттиҳо); онро ҳам бо Roboto иваз мекунем.
  for (final family in ['Roboto', 'FlutterTest', 'Ahem', 'sans-serif']) {
    final roboto = FontLoader(family);
    for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
      final f = File('$dir/Roboto-$w.ttf');
      if (f.existsSync()) {
        roboto.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await roboto.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$dir/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

final recorderKey = GlobalKey();

/// Кадрҳоро бо суръати [fps] сабт мекунад.
class ClipRecorder {
  ClipRecorder(this.tester, this.name, {this.fps = 12, this.pixelRatio = 2});
  final WidgetTester tester;
  final String name;
  final int fps;
  final double pixelRatio;
  int _frame = 0;

  Directory get dir {
    final out = Platform.environment['CLIPS_OUT'] ?? 'build/clips';
    return Directory('$out/$name')..createSync(recursive: true);
  }

  Future<void> shot() async {
    final boundary = recorderKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${dir.path}/f${(_frame++).toString().padLeft(4, '0')}.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  /// Ҷои пахш ва рақами кадрро барои кашидани «ангушт» дар клип сабт мекунад.
  void markTap(Offset at) {
    File('${dir.path}/taps.txt').writeAsStringSync(
      '$_frame ${at.dx.toStringAsFixed(1)} ${at.dy.toStringAsFixed(1)}\n',
      mode: FileMode.append,
    );
  }

  /// Пахш бо нишони ангушт: аввал ангушт пайдо мешавад, баъд пахш.
  Future<void> tap(Finder finder) async {
    final at = tester.getCenter(finder.first);
    markTap(at);
    await hold(const Duration(milliseconds: 250));
    await tester.tapAt(at);
  }

  /// [duration]-и вақти барномаро гузаронда, ҳар кадрро сабт мекунад.
  Future<void> hold(Duration duration) async {
    final step = Duration(microseconds: 1000000 ~/ fps);
    var t = Duration.zero;
    while (t < duration) {
      await tester.pump(step);
      await shot();
      t += step;
    }
  }

  /// Вақти воқеӣ медиҳад (масалан, то tile-ҳои харита аз интернет бор шаванд).
  Future<void> settleNetwork([Duration d = const Duration(seconds: 3)]) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(d ~/ 6));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
}


/// Барои tile-ҳои воқеии OpenStreetMap: HttpClient-и ҳақиқӣ (flutter_test онро бо 400 иваз мекунад).
class RealHttp extends HttpOverrides {}

/// [body]-ро бо интернети воқеӣ иҷро мекунад.
Future<void> withRealHttp(Future<void> Function() body) =>
    HttpOverrides.runWithHttpOverrides(body, RealHttp());
