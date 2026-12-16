// Файл: скриншотҳои экранҳои воқеии NIGOH барои санҷиши тарҳ (равшан ва торик).
// Иҷро: SHOTS_OUT=/path flutter test tool/shots/shots_test.dart

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/parent/family_controller.dart';
import 'package:nigoh_family_parent/features/parent/parent_home.dart';
import 'package:nigoh_family_parent/features/parent/week_story.dart';
import 'package:nigoh_family_parent/features/onboarding/permission_demo.dart';
import 'package:nigoh_family_parent/features/onboarding/permission_steps.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';
import 'package:nigoh_family_parent/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../clips/clips_test.dart' show demoSnapshot;
import '../clips/recorder.dart' show loadRealFonts;

final _key = GlobalKey();

http.Response _json(Object body) => http.Response(jsonEncode(body), 200,
    headers: {'content-type': 'application/json; charset=utf-8'});

final insights = {
  'insights': [
    {'kind': 'night', 'level': 'warn', 'icon': 'night', 'title': 'Истифода дар шаб',
      'body': 'YouTube соати 23:40 истифода шуд.', 'ask': 'Алиҷон шаб телефон истифода мебарад — чӣ кор кунам?'},
    {'kind': 'screen_up', 'level': 'warn', 'icon': 'screen_up', 'title': 'Вақти экран зиёд шуд',
      'body': 'Имрӯз 2 с 10 д — 45% зиёдтар аз миёнаи ҳафта (1 с 30 д).', 'ask': 'Чаро?'},
    {'kind': 'new_apps', 'level': 'info', 'icon': 'new_app', 'title': 'Барномаи нав насб шуд',
      'body': 'Roblox', 'ask': 'Roblox чист?'},
  ],
};

final week = {
  'week': {
    'child': {'id': 1, 'name': 'Алиҷон'},
    'days': [for (var i = 8; i <= 14; i++) '2026-12-${i.toString().padLeft(2, '0')}'],
    'minutes': [60, 75, 40, 90, 120, 55, 80],
    'total_minutes': 520, 'avg_minutes': 74, 'prev_total_minutes': 700, 'change_percent': -26,
    'top_apps': [
      {'name': 'YouTube', 'minutes': 240}, {'name': 'Roblox', 'minutes': 150}, {'name': 'Telegram', 'minutes': 60},
    ],
    'best_day': {'date': '2026-12-10', 'minutes': 40},
    'busiest_day': {'date': '2026-12-12', 'minutes': 120},
    'km': 18.4, 'places': ['Хона', 'Мактаби №1', 'Боғи Рӯдакӣ', 'Бозори Шоҳмансур'],
    'messages': 34, 'new_apps': 1, 'data_mb': 2150,
  },
  'note': 'Ҳафтаи олӣ! Вақти экрани Алиҷон 26% кам шуд. Онро барои ин ситоиш кунед — ташвиқ аз манъ кардан беҳтар кор мекунад.',
};

NigohApi _api() => NigohApi(
  baseUrl: 'http://t',
  client: MockClient((r) async {
    final p = r.url.path;
    if (p.endsWith('/ai/insights')) return _json(insights);
    if (p.endsWith('/ai/week')) return _json(week);
    if (r.method != 'GET') return _json({'status': 'success'});
    return _json(demoSnapshot());
  }),
)..token = 't';

ThemeData _roboto(ThemeData t) => t.copyWith(
  textTheme: t.textTheme.apply(fontFamily: 'Roboto'),
  primaryTextTheme: t.primaryTextTheme.apply(fontFamily: 'Roboto'),
);

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final out = Platform.environment['SHOTS_OUT'] ?? 'build/shots';
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Widget _frame(NigohApi api, Widget home, {bool dark = false}) => RepaintBoundary(
  key: _key,
  child: SessionScope(
    session: Session(api: api),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _roboto(NigohTheme.light()),
      darkTheme: _roboto(NigohTheme.dark()),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: home,
    ),
  ),
);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await loadRealFonts();
    appLanguage.value = Platform.environment['SHOTS_LANG'] ?? 'tg';
  });

  for (final dark in [false, true]) {
    testWidgets('family ${dark ? 'dark' : 'light'}', (tester) async {
      tester.view.physicalSize = const Size(390, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = _api();
      final c = FamilyController(api, pollInterval: null);
      await tester.runAsync(c.refresh);
      await tester.pumpWidget(_frame(api, ParentHome(controller: c), dark: dark));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await _shot(tester, 'family_${dark ? 'dark' : 'light'}');
    });
  }

  testWidgets('week story', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_frame(
      _api(),
      WeekStoryScreen(api: _api(), childId: 1, childName: 'Алиҷон', onAsk: (_) {},
          storyDuration: const Duration(days: 1)),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    for (var page = 0; page < 7; page++) {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await _shot(tester, 'week_$page');
      await tester.tapAt(const Offset(350, 90));
    }
  });

  testWidgets('accessibility video frames', (tester) async {
    tester.view.physicalSize = const Size(360, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_frame(
      _api(),
      const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: PermissionDemo(id: WizardStepId.accessibility))),
    ));
    // Ҳар кадр 2.6 с; акс баъди пахш (≈80% кадр).
    await tester.pump(const Duration(milliseconds: 2100));
    for (var i = 0; i < 8; i++) {
      await _shot(tester, 'acc_$i');
      await tester.pump(const Duration(milliseconds: 2600));
    }
  });
}
