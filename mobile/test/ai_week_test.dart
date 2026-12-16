import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/features/parent/ai_insights.dart';
import 'package:nigoh_family_parent/features/parent/parent_home.dart' show greetingFor;
import 'package:nigoh_family_parent/features/parent/week_story.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';

Map<String, dynamic> _insights = {
  'insights': [
    {
      'kind': 'battery', 'level': 'warn', 'icon': 'battery', 'title': 'Батарея кам аст',
      'body': 'Батареяи телефони Алиҷон: 15%.', 'ask': 'Батареяи Алиҷон кам аст — чӣ кор кунам?',
    },
    {
      'kind': 'night', 'level': 'warn', 'icon': 'night', 'title': 'Истифода дар шаб',
      'body': 'YouTube соати 23:40 истифода шуд.', 'ask': 'Алиҷон шаб телефон истифода мебарад — чӣ кор кунам?',
    },
  ],
};

Map<String, dynamic> _week = {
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
    'km': 18.4, 'places': ['Хона', 'Мактаби №1', 'Боғи Рӯдакӣ'],
    'messages': 34, 'new_apps': 1, 'data_mb': 2150,
    'badges': ['less_screen', 'calm_day', 'explorer', 'in_touch'], 'suggested_coins': 4,
  },
  'note': 'Ҳафтаи олӣ! Вақти экрани Алиҷон 26% кам шуд.',
  'note_source': 'nigoh',
};

final coinPosts = <Map<String, dynamic>>[];
var coinBalance = 2;
var grantedThisWeek = 0;

NigohApi _api({bool fail = false}) => NigohApi(
  baseUrl: 'http://t',
  client: MockClient((req) async {
    if (fail) return http.Response('{}', 500);
    final path = req.url.path;
    if (path.contains('/coins')) {
      if (req.method == 'POST') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        coinPosts.add({'path': path, ...body});
        if (path.endsWith('/payout')) {
          coinBalance -= body['coins'] as int;
        } else {
          coinBalance += body['amount'] as int;
          grantedThisWeek += body['amount'] as int;
        }
      }
      return http.Response(
        jsonEncode({
          'coins': coinBalance, 'somoni': coinBalance * 5, 'granted_this_week': grantedThisWeek,
          'history': [if (grantedThisWeek > 0) {'kind': 'grant', 'amount': grantedThisWeek}],
          'badges': ['early_sleep', 'explorer'], 'suggested_coins': 2,
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    final body = path.endsWith('/ai/insights') ? _insights : _week;
    return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
  }),
)..token = 't';

void main() {
  tearDown(() => appLanguage.value = 'tg');

  testWidgets('insights panel shows cards and sends the ready question', (tester) async {
    String? asked;
    var weekOpened = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: AiInsightsPanel(
            api: _api(),
            childId: 1,
            childName: 'Алиҷон',
            onAsk: (q) => asked = q,
            onOpenWeek: () => weekOpened = true,
          ),
        ),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Батарея кам аст'), findsOneWidget);
    expect(find.byKey(const ValueKey('insight-night')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('insight-ask-battery')));
    expect(asked, 'Батареяи Алиҷон кам аст — чӣ кор кунам?');
    await tester.tap(find.byKey(const ValueKey('open-week-story')));
    expect(weekOpened, isTrue);
  });

  testWidgets('insights panel still offers the week card when the server fails', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AiInsightsPanel(
          api: _api(fail: true), childId: 1, childName: 'Алиҷон', onAsk: (_) {}, onOpenWeek: () {},
        ),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-week-story')), findsOneWidget);
    expect(find.byKey(const ValueKey('insight-battery')), findsNothing);
  });

  for (final lang in ['tg', 'ru', 'en']) {
    testWidgets('week story walks all 7 pages at 360 px without overflow ($lang)', (tester) async {
      appLanguage.value = lang;
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? asked;
      await tester.pumpWidget(MaterialApp(
        home: WeekStoryScreen(
          api: _api(),
          childId: 1,
          childName: 'Алиҷон',
          onAsk: (q) => asked = q,
          storyDuration: const Duration(days: 1),
        ),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 600));
      coinPosts.clear();
      coinBalance = 2;
      grantedThisWeek = 0;
      for (var page = 0; page < 7; page++) {
        expect(tester.takeException(), isNull, reason: 'page $page');
        await tester.tapAt(const Offset(320, 90));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('week-ai-note')), findsOneWidget);
      expect(find.textContaining('26%'), findsWidgets);
      // Чап — бозгашт ба саҳифаи қаблӣ.
      await tester.tapAt(const Offset(20, 90));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.byKey(const ValueKey('coins-send')), findsOneWidget);
      expect(find.byKey(const ValueKey('week-ai-note')), findsNothing);
      await tester.tapAt(const Offset(320, 90));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.tap(find.byKey(const ValueKey('week-ask-ai')));
      await tester.pump(const Duration(seconds: 1));
      expect(asked, isNotNull);
      expect(asked, contains('Алиҷон'));
    });
  }

  testWidgets('week story shows a retry on network error', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: WeekStoryScreen(api: _api(fail: true), childId: 1, childName: 'Алиҷон'),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(tr('Аз нав кӯшиш')), findsOneWidget);
  });

  test('greeting follows the time of day in every language', () {
    expect(greetingFor(DateTime(2026, 1, 1, 7), 'Фарида'), 'Субҳ ба хайр, Фарида!');
    expect(greetingFor(DateTime(2026, 1, 1, 13), 'Фарида'), 'Рӯз ба хайр, Фарида!');
    expect(greetingFor(DateTime(2026, 1, 1, 19), ''), 'Шом ба хайр!');
    expect(greetingFor(DateTime(2026, 1, 1, 2), 'Фарида'), 'Шаби хуш, Фарида!');
    appLanguage.value = 'ru';
    expect(greetingFor(DateTime(2026, 1, 1, 7), 'Фарида'), 'Доброе утро, Фарида!');
    appLanguage.value = 'en';
    expect(greetingFor(DateTime(2026, 1, 1, 23), 'Farida'), 'Good night, Farida!');
  });
}
