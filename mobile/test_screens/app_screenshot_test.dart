// Файл: скриншоти экранҳои воқеии барнома барои сайт (на тести муқаррарӣ).
// Иҷро: flutter test test_screens/app_screenshot_test.dart
// Натиҷа: build/screens/*.png — андозаи телефони воқеӣ 393×852 pt, @3x.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/parent/family_controller.dart';
import 'package:nigoh_family_parent/features/parent/parent_home.dart';
import 'package:nigoh_family_parent/ui/theme.dart';

import '../test/parent_features_test.dart' show FakeServer, richSnapshot;

const _size = Size(393, 852);
const _ratio = 3.0;

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = File(file).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME']}/develop/flutter';
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  final roboto = [
    '$fonts/Roboto-Regular.ttf',
    '$fonts/Roboto-Medium.ttf',
    '$fonts/Roboto-Bold.ttf',
  ];
  // Матнҳое, ки fontFamily надоранд, дар муҳити тест шрифти квадратии
  // FlutterTest/Ahem мегиранд — ба ҷояш Roboto-и воқеии Android.
  for (final family in ['Roboto', 'FlutterTest', 'Ahem']) {
    await _loadFont(family, roboto);
  }
  await _loadFont('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
}

Map<String, dynamic> _snapshot() {
  final snap = richSnapshot(pending: 1, unread: 2);
  final child = (snap['children'] as List).first as Map<String, dynamic>;
  child['name'] = 'Алиҷон';
  child['battery_level'] = 88;
  (child['location'] as Map<String, dynamic>)['battery_level'] = 88;
  return snap;
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  final out = File('build/screens/$name.png')..createSync(recursive: true);
  out.writeAsBytesSync(bytes!);
}

void main() {
  testWidgets('parent home screenshot', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.physicalSize = _size * _ratio;
    tester.view.devicePixelRatio = _ratio;
    // Status bar (47 pt) ва хати хона (34 pt) — мисли телефони воқеӣ.
    tester.view.padding = const FakeViewPadding(top: 47 * _ratio, bottom: 34 * _ratio);
    addTearDown(tester.view.reset);

    final server = FakeServer(_snapshot());
    final controller = FamilyController(server.api, pollInterval: null);
    addTearDown(controller.dispose);
    await tester.runAsync(controller.refresh);
    final session = Session(api: server.api)..user = {'full_name': 'Мунис'};

    for (final dark in [false, true]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: SessionScope(
            session: session,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: dark ? NigohTheme.dark() : NigohTheme.light(),
              home: ParentHome(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      // Дар телефон fontFamily: null маънои Roboto-и системаро дорад; дар тест
      // ба ҷояш шрифти квадратӣ меояд. Пеш аз скриншот Roboto-ро мегузорем.
      for (final e in find.byType(RichText).evaluate()) {
        final paragraph = e.renderObject! as RenderParagraph;
        final span = paragraph.text;
        if (span.style?.fontFamily != null) continue;
        paragraph.text = TextSpan(
          style: (span.style ?? const TextStyle()).copyWith(fontFamily: 'Roboto'),
          children: [span],
        );
      }
      await tester.pump();
      await _shot(tester, key, dark ? 'parent_home_dark' : 'parent_home_light');
    }
  });
}
