// Тестҳои NIGOH 3.2: Роҳи рӯз, экотрафик, ҳисоботи трафик, «Ҳамаи функсияҳо»,
// онлайни фаврӣ (рӯйдоди Android), «Ҳозир пурс» ва барқарор будани NIGOH AI пас аз экрани оғоз.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/models.dart';
import 'package:nigoh_family_parent/features/child/child_sync.dart';
import 'package:nigoh_family_parent/features/parent/day_route.dart';
import 'package:nigoh_family_parent/features/parent/traffic_report.dart';
import 'package:nigoh_family_parent/features/settings/all_features_screen.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';
import 'package:nigoh_family_parent/ui/intro_splash.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _mb = 1048576;

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _trailJson() => {
  'points': [
    {'latitude': 38.56, 'longitude': 68.77},
    {'latitude': 38.57, 'longitude': 68.78},
  ],
  'stops': [
    {
      'latitude': 38.56,
      'longitude': 68.77,
      'arrived_at': '2026-12-03T03:00:00+00:00',
      'left_at': '2026-12-03T05:30:00+00:00',
      'minutes': 150,
      'place_name': 'Хона',
    },
    {
      'latitude': 38.57,
      'longitude': 68.78,
      'arrived_at': '2026-12-03T06:00:00+00:00',
      'left_at': '2026-12-03T08:10:00+00:00',
      'minutes': 130,
      'address': 'кӯчаи Шероз',
      'ongoing': true,
    },
  ],
  'distance_m': 1450,
  'moving_minutes': 22,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => appLanguage.value = 'tg');

  group('Роҳи рӯз', () {
    test('parses the trail and names stops', () {
      final t = DayTrail.fromJson(DateTime(2026, 12, 3), _trailJson());
      expect(t.points, hasLength(2));
      expect(t.stops, hasLength(2));
      expect(t.stops[0].title(0), 'Хона');
      expect(t.stops[1].title(1), 'кӯчаи Шероз');
      expect(t.stops[1].ongoing, isTrue);
      expect(t.bounds, hasLength(4));
      expect(durationText(130), '2 с 10 дақ');
      expect(distanceText(1450), '1.4 км');
      expect(distanceText(850), '850 м');
    });

    testWidgets('card shows distance, places and the list button', (tester) async {
      var listed = false;
      DateTime? picked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DayRouteCard(
            day: DateTime.now(),
            trail: DayTrail.fromJson(DateTime.now(), _trailJson()),
            loading: false,
            onDay: (d) => picked = d,
            onList: () => listed = true,
          ),
        ),
      ));
      expect(find.text('1.4 км'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('22 дақ'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('day-route-list')));
      expect(listed, isTrue);
      await tester.tap(find.text('Дирӯз'));
      expect(picked, isNotNull);
      expect(DateUtils.isSameDay(picked, DateTime.now().subtract(const Duration(days: 1))), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('stops sheet lists places with times', (tester) async {
      int? selected;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DayStopsSheet(
            trail: DayTrail.fromJson(DateTime.now(), _trailJson()),
            childName: 'Сино',
            onSelect: (i) => selected = i,
          ),
        ),
      ));
      expect(find.text('Хона'), findsOneWidget);
      expect(find.text('кӯчаи Шероз'), findsOneWidget);
      expect(find.text('2 с 30 дақ'), findsOneWidget);
      await tester.tap(find.text('кӯчаи Шероз'));
      expect(selected, 1);
    });
  });

  group('Экотрафик ва трафик', () {
    test('formats bytes', () {
      expect(formatBytes(512 * 1024), '512 КБ');
      expect(formatBytes(5 * _mb + _mb ~/ 2), '5.5 МБ');
      expect(formatBytes(420 * _mb), '420 МБ');
      expect(formatBytes(2048 * _mb), '2.00 ГБ');
    });

    test('app model reads data fields and sends the limit to Android', () {
      final app = ChildApp.fromJson({
        'package_name': 'com.google.android.youtube',
        'app_name': 'YouTube',
        'daily_data_limit_mb': 300,
        'data_mobile_bytes_today': 10 * _mb,
        'data_wifi_bytes_today': 5 * _mb,
      });
      expect(app.dailyDataLimitMb, 300);
      expect(app.dataBytesToday, 15 * _mb);
      expect(app.toNativeRule()['dailyDataLimitMb'], 300);
      final allowed = ChildApp.fromJson({
        'package_name': 'x',
        'app_name': 'X',
        'daily_data_limit_mb': 300,
        'always_allowed': true,
      });
      expect(allowed.toNativeRule()['dailyDataLimitMb'], 0);
    });

    testWidgets('eco section saves the chosen MB limit', (tester) async {
      final saved = <int>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EcoTrafficSection(
              app: ChildApp.fromJson({
                'package_name': 'p',
                'app_name': 'YouTube',
                'data_mobile_bytes_today': 120 * _mb,
              }),
              onLimit: (mb) async => saved.add(mb),
            ),
          ),
        ),
      ));
      expect(find.text('Имрӯз: 120 МБ · бе лимит'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('eco-limit-200')));
      await tester.pumpAndSettle();
      expect(saved, [200]);
      expect(find.text('Имрӯз: 120 МБ аз 200 МБ'), findsOneWidget);
    });

    testWidgets('report lists apps by MB with mobile and Wi-Fi', (tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = NigohApi(
        client: MockClient((r) async => _json({
          'days': [
            for (var i = 0; i < 7; i++)
              {'date': '2026-11-${27 + i}', 'mobile_bytes': 10 * _mb, 'wifi_bytes': 20 * _mb},
          ],
          'apps': [
            {'package_name': 'a', 'app_name': 'Telegram', 'mobile_bytes': _mb, 'wifi_bytes': 0, 'today_mobile_bytes': _mb, 'today_wifi_bytes': 0},
            {'package_name': 'b', 'app_name': 'YouTube', 'mobile_bytes': 90 * _mb, 'wifi_bytes': 30 * _mb, 'today_mobile_bytes': 9 * _mb, 'today_wifi_bytes': 21 * _mb, 'daily_data_limit_mb': 20},
          ],
        })),
      );
      final child = FamilyChild.fromJson({
        'id': 1, 'name': 'Сино', 'gender': 'boy', 'age': 9, 'pairing_code': '1', 'is_paired': true, 'apps': [],
      });
      await tester.pumpWidget(MaterialApp(
        home: TrafficReportScreen(api: api, child: child, onLimit: (_, _) async {}),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('Трафики Сино'), findsOneWidget);
      expect(find.text('30.0 МБ'), findsNothing);
      final youtube = tester.getTopLeft(find.text('YouTube'));
      final telegram = tester.getTopLeft(find.text('Telegram'));
      expect(youtube.dy, lessThan(telegram.dy));
      expect(find.text('Лимит тамом'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Ҳамаи функсияҳо: list and detail with steps', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AllFeaturesScreen()));
    expect(find.text('Ҳамаи функсияҳо'), findsWidgets);
    expect(find.byKey(const ValueKey('feature-ai')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('feature-day_route')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('feature-clip')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Харитаро кушоед ва «Роҳи рӯз»-ро зер кунед.'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Чӣ тавр кор мекунад'), findsOneWidget);
    expect(find.text('Харитаро кушоед ва «Роҳи рӯз»-ро зер кунед.'), findsOneWidget);
    expect(nigohFeatures().where((f) => f.clip != null), hasLength(4));
  });

  testWidgets('NIGOH AI regression: splash end keeps the app subtree', (tester) async {
    var created = 0;
    await tester.pumpWidget(MaterialApp(
      home: IntroSplash(enabled: true, child: _Counter(onCreate: () => created++)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(IntroSplash.total);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('NIGOH Family'), findsNothing);
    expect(created, 1, reason: 'the navigator (and AI portal) must not be rebuilt from scratch');
  });

  group('Телефони фарзанд', () {
    const channel = MethodChannel('tj.nigoh/device_control');
    late List<String> calls;
    late List<(String, Object?)> posts;

    setUp(() {
      calls = [];
      posts = [];
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            if (call.method == 'getDataUsage') {
              return [
                {'packageName': 'com.google.android.youtube', 'mobileBytes': 7 * _mb, 'wifiBytes': _mb},
                {'packageName': '', 'mobileBytes': 1, 'wifiBytes': 1},
              ];
            }
            if (call.method == 'getInstalledApps' || call.method == 'getUsageStats') return [];
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    ChildSync sync(StreamController<String> events) => ChildSync(
      api: NigohApi(
        baseUrl: 'http://t',
        client: MockClient((r) async {
          if (r.method != 'GET') posts.add((r.url.path, r.body.isEmpty ? null : jsonDecode(r.body)));
          return _json({
            'child': {
              'id': 5, 'name': 'Алӣ', 'gender': 'boy', 'age': 10, 'pairing_code': '1',
              'is_paired': true, 'apps': [], 'location': null,
            },
          });
        }),
      ),
      trackLocation: false,
      listenPackageEvents: false,
      nativeEvents: events.stream,
    );

    test('uploads per-app MB and remembers the child id', () async {
      final s = sync(StreamController<String>.broadcast());
      await s.tick();
      await s.uploadDataUsage(force: true);
      final post = posts.lastWhere((p) => p.$1.endsWith('/data-usage'));
      expect(post.$1, '/api/mobile/v2/children/5/data-usage');
      expect((post.$2 as Map)['apps'], [
        {'package_name': 'com.google.android.youtube', 'mobile_bytes': 7 * _mb, 'wifi_bytes': _mb},
      ]);
      expect((await SharedPreferences.getInstance()).getInt('nigoh.child_id'), 5);
      s.dispose();
    });

    test('network back → syncs at once', () async {
      final events = StreamController<String>.broadcast();
      final s = sync(events);
      s.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final before = calls.where((c) => c == 'getProtectionStatus').length;
      events.add('networkAvailable');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(calls.where((c) => c == 'getProtectionStatus').length, greaterThan(before));
      s.dispose();
      await events.close();
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter({required this.onCreate});
  final VoidCallback onCreate;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const Text('HOME');
}
