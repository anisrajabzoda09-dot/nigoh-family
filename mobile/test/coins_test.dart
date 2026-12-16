import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/features/child/child_coins.dart';
import 'package:nigoh_family_parent/features/parent/week_reward.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';
import 'package:nigoh_family_parent/ui/coins.dart';

class _Server {
  int balance;
  int granted;
  final posts = <(String, Map<String, dynamic>)>[];
  _Server({this.balance = 0, this.granted = 0});

  NigohApi api() => NigohApi(
    baseUrl: 'http://t',
    client: MockClient((req) async {
      if (req.method == 'POST') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        posts.add((req.url.path, body));
        if (req.url.path.endsWith('/payout')) {
          balance -= body['coins'] as int;
        } else {
          final amount = body['amount'] as int;
          if (granted + amount > 5) {
            return http.Response(jsonEncode({'detail': 'Ҳадди ҳафта'}), 409,
                headers: {'content-type': 'application/json; charset=utf-8'});
          }
          balance += amount;
          granted += amount;
        }
      }
      return http.Response(
        jsonEncode({
          'coins': balance, 'somoni': balance * 5, 'granted_this_week': granted,
          'history': [if (granted > 0) {'kind': 'grant', 'amount': granted}],
          'badges': ['early_sleep', 'explorer', 'nonsense'], 'suggested_coins': 2,
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  )..token = 't';
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Widget _story(Widget child) => MaterialApp(
  home: Scaffold(
    backgroundColor: const Color(0xFF92400E),
    body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child),
  ),
);

void main() {
  tearDown(() => appLanguage.value = 'tg');

  test('somoni and badges', () {
    expect(somoniText(3), '15 сомонӣ');
    appLanguage.value = 'ru';
    expect(somoniText(1), '5 сомони');
    appLanguage.value = 'tg';
    expect(WeekBadge.list(['explorer', 'bad', 'steady']).map((b) => b.key), ['explorer', 'steady']);
    expect(WeekBadge.of('early_sleep')!.emoji, '🌙');
  });

  testWidgets('parent gives the suggested coins and sees the thanks', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = _Server(balance: 1);
    var busy = false;
    await tester.pumpWidget(_story(WeekReward(
      api: server.api(),
      childId: 7,
      childName: 'Алиҷон',
      badges: WeekBadge.list(['early_sleep', 'explorer', 'in_touch']),
      suggested: 3,
      onBusy: (_) => busy = true,
    )));
    await _settle(tester);
    expect(find.text('Алиҷон 3 нишона гирифт'), findsOneWidget);
    expect(find.textContaining('3 coin диҳед = 15 сомонӣ'), findsOneWidget);
    // Интихоби дигар: 5 coin.
    await tester.tap(find.byKey(const ValueKey('coin-5')));
    await tester.pump();
    expect(busy, isTrue);
    expect(find.textContaining('5 coin диҳед = 25 сомонӣ'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('coins-send')));
    await _settle(tester);
    expect(server.posts.single.$2, {'amount': 5});
    expect(find.byKey(const ValueKey('reward-sent')), findsOneWidget);
    expect(find.textContaining('Дар ҳисоб: 6 coin = 30 сомонӣ'), findsOneWidget);
  });

  testWidgets('only what is left of the weekly 5 can be given; payout asks first', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = _Server(balance: 4, granted: 4);
    await tester.pumpWidget(_story(WeekReward(
      api: server.api(), childId: 7, childName: 'Алиҷон', badges: const [], suggested: 3,
    )));
    await _settle(tester);
    expect(find.text('Ҳафтаи оянда нишона мегирад!'), findsOneWidget);
    // Аз 5 танҳо 1 монд — танга 2..5 баста.
    expect(find.textContaining('1 coin диҳед = 5 сомонӣ'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('coin-4')));
    await tester.pump();
    expect(find.textContaining('1 coin диҳед'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('coins-payout')));
    await tester.pumpAndSettle();
    expect(find.textContaining('20 сомонӣ'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('payout-confirm')));
    await _settle(tester);
    expect(server.posts.single.$1, endsWith('/coins/payout'));
    expect(server.posts.single.$2, {'coins': 4});
    expect(find.byKey(const ValueKey('coins-payout')), findsNothing);
  });

  testWidgets('child sees coins, somoni and this week badges', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = _Server(balance: 3, granted: 3);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Padding(
        padding: const EdgeInsets.all(16),
        child: ChildCoinsCard(api: server.api(), childId: 7),
      )),
    ));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('3 coin'), findsOneWidget);
    expect(find.text('= 15 сомонӣ'), findsOneWidget);
    expect(find.text('Охирин мукофот: +3 coin'), findsOneWidget);
    expect(find.text('Хоби сарвақт'), findsOneWidget);
    expect(find.text('Сайёҳ'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
