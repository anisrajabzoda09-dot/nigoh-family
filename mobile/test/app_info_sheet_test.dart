import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/models.dart';
import 'package:nigoh_family_parent/features/parent/app_info_sheet.dart';
import 'package:nigoh_family_parent/features/parent/apps_screen.dart';

Map<String, dynamic> _info({bool browser = true, List<Map>? sites}) => {
  'status': 'success',
  'app': {
    'package_name': 'com.android.chrome',
    'app_name': 'Chrome',
    'is_installed': true,
    'installed_at': '2026-11-01T09:30:00',
    'first_seen_at': '2026-11-02T10:00:00',
  },
  'usage': {
    'today': 12,
    'yesterday': 95,
    'total': 107,
    'average': 15,
    'active_days': 2,
    'last_used_at': DateTime.now().toUtc().toIso8601String(),
    'days': [
      for (var i = 6; i >= 0; i--)
        {
          'date': DateTime.now()
              .subtract(Duration(days: i))
              .toIso8601String()
              .substring(0, 10),
          'minutes': i == 1 ? 95 : (i == 0 ? 12 : 0),
        },
    ],
  },
  'is_browser': browser,
  'sites':
      sites ??
      [
        {
          'domain': 'youtube.com',
          'visits': 5,
          'last_visit_at': DateTime.now().toUtc().toIso8601String(),
        },
        {'domain': 'wikipedia.org', 'visits': 1, 'last_visit_at': null},
      ],
  'sites_today': 2,
  'history_days': 3,
  'videos': [
    {
      'title': 'How volcanoes work',
      'kind': 'video',
      'viewed_at': DateTime.now().toUtc().toIso8601String(),
    },
    {'title': 'Funny cat', 'kind': 'short', 'viewed_at': null},
  ],
};

Future<String?> _pump(WidgetTester tester, Map<String, dynamic> body) async {
  String? path;
  final api = NigohApi(
    client: MockClient((request) async {
      path = request.url.path;
      return http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  await tester.binding.setSurfaceSize(const Size(400, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppInfoSheet(
          api: api,
          childId: 7,
          app: const ChildApp(
            packageName: 'com.android.chrome',
            name: 'Chrome',
            dailyLimitMinutes: 60,
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  return path;
}

void main() {
  testWidgets('shows yesterday, install time and visited sites', (
    tester,
  ) async {
    final path = await _pump(tester, _info());
    expect(path, '/api/mobile/v2/children/7/apps/com.android.chrome/info');
    expect(find.text('Chrome'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('info-yesterday')),
        matching: find.text('1 соат 35 дақ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('info-installed')),
        matching: find.textContaining('01.11.2026'),
      ),
      findsOneWidget,
    );
    expect(find.text('Сайтҳои кушодашуда'), findsOneWidget);
    expect(find.byKey(const ValueKey('site-youtube.com')), findsOneWidget);
    expect(find.text('5 бор'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a browser without sites explains why the list is empty', (
    tester,
  ) async {
    await _pump(tester, _info(sites: const []));
    expect(find.textContaining('Ҳанӯз сайт сабт нашудааст'), findsOneWidget);
  });

  testWidgets('a game has no sites section', (tester) async {
    await _pump(tester, _info(browser: false, sites: const []));
    expect(find.text('Сайтҳои кушодашуда'), findsNothing);
    expect(find.text('Дирӯз'), findsOneWidget);
  });

  testWidgets('watched videos and Shorts are listed for 3 days', (
    tester,
  ) async {
    await _pump(tester, _info());
    expect(find.text('Видеоҳои тамошокарда'), findsOneWidget);
    expect(find.text('How volcanoes work'), findsOneWidget);
    expect(find.text('Shorts'), findsOneWidget);
    expect(find.text('3 рӯзи охир'), findsWidgets);
  });

  testWidgets('removed blocked apps card lists the app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RemovedAppsCard(
            apps: [
              RemovedApp(
                packageName: 'com.roblox.client',
                name: 'Roblox',
                wasBlocked: true,
                removedAt: DateTime.now().subtract(const Duration(hours: 2)),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Барномаҳои несткардашуда'), findsOneWidget);
    expect(find.text('Roblox'), findsOneWidget);
    expect(find.text('Баста буд'), findsOneWidget);
    expect(find.text('Нест карда шуд: 2 соат пеш'), findsOneWidget);
  });
}
