// Файл: клипҳои кӯтоҳи «Ҳамаи функсияҳо» аз экранҳои воқеии NIGOH.
// Иҷро: CLIPS_OUT=/path flutter test tool/clips/clips_test.dart
// Ҳар клип як папкаи PNG-кадрҳо мешавад; scripts/video/feature_clips.sh онҳоро ба WebP мегардонад.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/onboarding/dushanbe_route.dart';
import 'package:nigoh_family_parent/features/onboarding/product_tour_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nigoh_family_parent/features/parent/apps_screen.dart';
import 'package:nigoh_family_parent/features/parent/family_controller.dart';
import 'package:nigoh_family_parent/features/parent/map_screen.dart';
import 'package:nigoh_family_parent/features/parent/traffic_report.dart';
import 'package:nigoh_family_parent/features/parent/ai_assistant_overlay.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';
import 'package:nigoh_family_parent/ui/map_tiles.dart';
import 'package:nigoh_family_parent/ui/theme.dart';

import 'recorder.dart';

const _mb = 1048576;

Map<String, dynamic> _app(
  String pkg,
  String name,
  int minutes, {
  int limit = 0,
  bool blocked = false,
  int mobile = 0,
  int wifi = 0,
  int dataLimit = 0,
}) => {
  'package_name': pkg,
  'app_name': name,
  'app_icon': '',
  'is_blocked': blocked,
  'daily_limit_minutes': limit,
  'schedule': null,
  'usage_minutes_today': minutes,
  'daily_data_limit_mb': dataLimit,
  'data_mobile_bytes_today': mobile,
  'data_wifi_bytes_today': wifi,
};

String _iso(DateTime t) => t.toUtc().toIso8601String();

DateTime _today(int h, int m) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, h, m);
}

Map<String, dynamic> demoSnapshot() {
  final last = dushanbeDemoRoute.last;
  return {
    'children': [
      {
        'id': 7,
        'name': 'Алиҷон',
        'gender': 'boy',
        'age': 10,
        'pairing_code': '123456',
        'is_paired': true,
        'parent_name': 'Фарида',
        'battery_level': 76,
        'apps': [
          _app('com.google.android.youtube', 'YouTube', 48, limit: 60, mobile: 182 * _mb, wifi: 240 * _mb, dataLimit: 300),
          _app('com.roblox.client', 'Roblox', 35, limit: 45, mobile: 64 * _mb, wifi: 30 * _mb),
          _app('org.telegram.messenger', 'Telegram', 22, mobile: 18 * _mb, wifi: 9 * _mb),
          _app('com.zhiliaoapp.musically', 'TikTok', 0, blocked: true),
          _app('com.duolingo', 'Duolingo', 12, mobile: 6 * _mb, wifi: 4 * _mb),
          _app('com.android.chrome', 'Chrome', 9, mobile: 11 * _mb, wifi: 2 * _mb),
        ],
        'location': {
          'latitude': last.latitude,
          'longitude': last.longitude,
          'battery_level': 76,
          'online': true,
          'updated_at': _iso(DateTime.now().subtract(const Duration(seconds: 40))),
          'seen_at': _iso(DateTime.now()),
        },
        'seen_at': _iso(DateTime.now()),
      },
    ],
  };
}

Map<String, dynamic> demoTrail() => {
  'date': DateTime.now().toIso8601String().substring(0, 10),
  'points': [
    for (final p in dushanbeDemoRoute)
      {'latitude': p.latitude, 'longitude': p.longitude, 'at': _iso(_today(8, 0))},
  ],
  'stops': [
    {
      'latitude': dushanbeDemoStops[0].latitude,
      'longitude': dushanbeDemoStops[0].longitude,
      'arrived_at': _iso(_today(0, 0)),
      'left_at': _iso(_today(7, 35)),
      'minutes': 455,
      'place_name': 'Хона',
      'ongoing': false,
    },
    {
      'latitude': dushanbeDemoStops[1].latitude,
      'longitude': dushanbeDemoStops[1].longitude,
      'arrived_at': _iso(_today(7, 52)),
      'left_at': _iso(_today(13, 10)),
      'minutes': 318,
      'place_name': 'Мактаби №1',
      'ongoing': false,
    },
    {
      'latitude': dushanbeDemoStops[2].latitude,
      'longitude': dushanbeDemoStops[2].longitude,
      'arrived_at': _iso(_today(14, 5)),
      'left_at': _iso(DateTime.now()),
      'minutes': 95,
      'address': 'кӯчаи Хувайдуллаев',
      'ongoing': true,
    },
  ],
  'distance_m': 4756,
  'moving_minutes': 41,
  'first_at': _iso(_today(0, 0)),
  'last_at': _iso(DateTime.now()),
};

Map<String, dynamic> demoTraffic() => {
  'days': [
    for (var i = 6; i >= 0; i--)
      {
        'date': DateTime.now().subtract(Duration(days: i)).toIso8601String().substring(0, 10),
        'mobile_bytes': [210, 340, 180, 290, 260, 120, 281][6 - i] * _mb,
        'wifi_bytes': [420, 380, 510, 300, 470, 640, 285][6 - i] * _mb,
      },
  ],
  'apps': [
    {'package_name': 'com.google.android.youtube', 'app_name': 'YouTube', 'mobile_bytes': 1210 * _mb, 'wifi_bytes': 2100 * _mb, 'today_mobile_bytes': 182 * _mb, 'today_wifi_bytes': 240 * _mb, 'daily_data_limit_mb': 300},
    {'package_name': 'com.roblox.client', 'app_name': 'Roblox', 'mobile_bytes': 380 * _mb, 'wifi_bytes': 260 * _mb, 'today_mobile_bytes': 64 * _mb, 'today_wifi_bytes': 30 * _mb, 'daily_data_limit_mb': 0},
    {'package_name': 'org.telegram.messenger', 'app_name': 'Telegram', 'mobile_bytes': 120 * _mb, 'wifi_bytes': 70 * _mb, 'today_mobile_bytes': 18 * _mb, 'today_wifi_bytes': 9 * _mb, 'daily_data_limit_mb': 0},
    {'package_name': 'com.android.chrome', 'app_name': 'Chrome', 'mobile_bytes': 60 * _mb, 'wifi_bytes': 30 * _mb, 'today_mobile_bytes': 11 * _mb, 'today_wifi_bytes': 2 * _mb, 'daily_data_limit_mb': 0},
    {'package_name': 'com.duolingo', 'app_name': 'Duolingo', 'mobile_bytes': 35 * _mb, 'wifi_bytes': 28 * _mb, 'today_mobile_bytes': 6 * _mb, 'today_wifi_bytes': 4 * _mb, 'daily_data_limit_mb': 0},
  ],
};

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

NigohApi demoApi({String? aiAnswer}) => NigohApi(
  client: MockClient((r) async {
    final path = r.url.path;
    if (path.endsWith('/day-trail')) return _json(demoTrail());
    if (path.endsWith('/data-usage')) return _json(demoTraffic());
    if (path.endsWith('/places')) {
      return _json({
        'places': [
          {'id': 1, 'name': 'Мактаби №1', 'latitude': dushanbeDemoStops[1].latitude, 'longitude': dushanbeDemoStops[1].longitude, 'radius_meters': 150},
        ],
      });
    }
    if (path.endsWith('/ai/agent')) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return _json({
        'answer': aiAnswer ?? '',
        'actions': [],
        'sources': [],
        'suggestions': [
          'Имрӯз Алиҷон дар куҷоҳо буд?',
          'Кадом барнома интернетро бештар харҷ кард?',
        ],
      });
    }
    if (r.method != 'GET') return _json({'status': 'success'});
    return _json(demoSnapshot());
  }),
);

Future<FamilyController> _controller(NigohApi api) async {
  final c = FamilyController(api, pollInterval: null);
  await c.refresh();
  return c;
}

/// Дар flutter_tester услубҳои бе fontFamily ҳарфҳои кириллиро намекашанд; дар телефон ин Roboto аст.
ThemeData _roboto(ThemeData t) {
  TextStyle? r(TextStyle? s) => (s ?? const TextStyle()).copyWith(fontFamily: 'Roboto');
  ButtonStyle? b(ButtonStyle? s) => (s ?? const ButtonStyle()).copyWith(
    textStyle: WidgetStatePropertyAll(
      r(s?.textStyle?.resolve(const {})) ?? const TextStyle(fontFamily: 'Roboto'),
    ),
  );
  return t.copyWith(
    textTheme: t.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: t.primaryTextTheme.apply(fontFamily: 'Roboto'),
    appBarTheme: t.appBarTheme.copyWith(titleTextStyle: r(t.appBarTheme.titleTextStyle)),
    filledButtonTheme: FilledButtonThemeData(style: b(t.filledButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: b(t.outlinedButtonTheme.style)),
    elevatedButtonTheme: ElevatedButtonThemeData(style: b(t.elevatedButtonTheme.style)),
    textButtonTheme: TextButtonThemeData(style: b(t.textButtonTheme.style)),
    segmentedButtonTheme: SegmentedButtonThemeData(style: b(t.segmentedButtonTheme.style)),
    navigationBarTheme: t.navigationBarTheme.copyWith(
      labelTextStyle: WidgetStatePropertyAll(
        r(t.navigationBarTheme.labelTextStyle?.resolve(const {})),
      ),
    ),
  );
}

Widget _frame(NigohApi api, Widget home, {bool dark = false}) => RepaintBoundary(
  key: recorderKey,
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

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 28, bottom: 20);
}

Future<void> _tap(WidgetTester tester, ClipRecorder rec, Finder f) async {
  await rec.tap(f);
  await rec.hold(const Duration(milliseconds: 500));
}

void main() {
  final only = Platform.environment['CLIPS_ONLY'];
  bool skip(String name) => only != null && only.isNotEmpty && !only.split(',').contains(name);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cache = Directory.systemTemp.createTempSync('nigoh_tiles');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => cache.path,
        );
    final tiles = Platform.environment['CLIPS_TILES'];
    if (tiles != null) debugLocalTilesDir = tiles;
    await loadRealFonts();
    await appLanguage.set(Platform.environment['CLIPS_LANG'] ?? 'tg');
  });

  testWidgets('day_route', skip: skip('day_route'), (tester) => withRealHttp(() async {
    _phone(tester);
    final api = demoApi();
    final c = await tester.runAsync(() => _controller(api));
    final rec = ClipRecorder(tester, 'day_route');
    await tester.pumpWidget(_frame(api, Scaffold(body: MapScreen(controller: c!))));
    await rec.settleNetwork(const Duration(seconds: 4));
    await rec.hold(const Duration(milliseconds: 1200));
    await rec.tap(find.byKey(const ValueKey('history-toggle')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await rec.hold(const Duration(milliseconds: 300));
    await rec.settleNetwork(const Duration(seconds: 5));
    await rec.hold(const Duration(milliseconds: 2200));
    await _tap(tester, rec, find.byKey(const ValueKey('day-route-list')));
    await rec.hold(const Duration(milliseconds: 2200));
    await rec.tap(find.text('Мактаби №1').last);
    await rec.hold(const Duration(milliseconds: 400));
    await rec.settleNetwork(const Duration(seconds: 3));
    await rec.hold(const Duration(milliseconds: 1500));
    c.dispose();
  }));

  testWidgets('traffic', skip: skip('traffic'), (tester) async {
    _phone(tester);
    final api = demoApi();
    final c = await tester.runAsync(() => _controller(api));
    final child = c!.selected!;
    final rec = ClipRecorder(tester, 'traffic');
    await tester.pumpWidget(_frame(
      api,
      TrafficReportScreen(api: api, child: child, onLimit: (_, _) async {}),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await rec.hold(const Duration(milliseconds: 2000));
    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await rec.hold(const Duration(milliseconds: 1600));
    await _tap(tester, rec, find.text('Roblox'));
    await rec.hold(const Duration(milliseconds: 1200));
    await rec.tap(find.byKey(const ValueKey('eco-200')));
    await rec.hold(const Duration(milliseconds: 2000));
    c.dispose();
  });

  testWidgets('apps', skip: skip('apps'), (tester) async {
    _phone(tester);
    final api = demoApi();
    final c = await tester.runAsync(() => _controller(api));
    final rec = ClipRecorder(tester, 'apps');
    await tester.pumpWidget(_frame(api, Scaffold(body: SafeArea(child: AppsScreen(controller: c!)))));
    await rec.hold(const Duration(milliseconds: 1600));
    await tester.drag(find.byType(ListView).first, const Offset(0, -420));
    await rec.hold(const Duration(milliseconds: 1800));
    await tester.drag(find.byType(ListView).first, const Offset(0, -420));
    await rec.hold(const Duration(milliseconds: 2000));
    c.dispose();
  });

  testWidgets('ai', skip: skip('ai'), (tester) async {
    _phone(tester);
    final api = demoApi(
      aiAnswer:
          'Имрӯз Алиҷон 4.7 км роҳ рафт:\n• 07:52–13:10 — Мактаби №1\n• аз 14:05 — кӯчаи Хувайдуллаев (ҳоло ҳам дар он ҷо)\n\nБатарея 76%, телефон онлайн аст. YouTube имрӯз 422 МБ интернет харҷ кард — лимити 300 МБ-и мобилӣ наздик аст.',
    );
    final c = await tester.runAsync(() => _controller(api));
    final rec = ClipRecorder(tester, 'ai');
    await tester.pumpWidget(_frame(
      api,
      Scaffold(
        backgroundColor: const Color(0xFF0E1222),
        body: Align(
          alignment: Alignment.bottomCenter,
          child: AiAssistantChat(controller: c!, initialChildId: 7),
        ),
      ),
    ));
    await rec.hold(const Duration(milliseconds: 1200));
    final input = find.byKey(const ValueKey('ai-chat-input'));
    const q = 'Имрӯз Алиҷон дар куҷоҳо буд?';
    for (var i = 1; i <= q.length; i += 2) {
      await tester.enterText(input, q.substring(0, i.clamp(0, q.length)));
      await rec.hold(const Duration(milliseconds: 80));
    }
    await tester.enterText(input, q);
    await rec.tap(find.byKey(const ValueKey('ai-chat-send')));
    await rec.hold(const Duration(milliseconds: 900));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await rec.hold(const Duration(milliseconds: 3600));
    c.dispose();
  });

  testWidgets('tour', skip: skip('tour'), (tester) async {
    _phone(tester);
    SharedPreferences.setMockInitialValues({});
    final rec = ClipRecorder(tester, 'tour');
    await tester.pumpWidget(_frame(
      demoApi(),
      ProductTourScreen(identity: 'clip', onDone: () async {}),
    ));
    await rec.settleNetwork(const Duration(seconds: 1));
    await rec.hold(const Duration(milliseconds: 2200));
    for (var page = 0; page < 3; page++) {
      await rec.tap(find.byKey(const ValueKey('tour-next')));
      await rec.hold(const Duration(milliseconds: 500));
      await rec.settleNetwork(const Duration(seconds: 2));
      await rec.hold(const Duration(milliseconds: 2600));
    }
  });
}
