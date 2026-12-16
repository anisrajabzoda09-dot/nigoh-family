import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/onboarding/permission_demo.dart';
import 'package:nigoh_family_parent/features/onboarding/permission_steps.dart';
import 'package:nigoh_family_parent/features/settings/review_prompt.dart';
import 'package:nigoh_family_parent/l10n/l10n.dart';
import 'package:nigoh_family_parent/ui/coach_guide.dart';
import 'package:nigoh_family_parent/ui/nigoh_bottom_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appLanguage.value = 'tg';
  });

  group('permission short videos', () {
    for (final lang in ['tg', 'ru', 'en']) {
      testWidgets('every step plays without overflow at 360 px ($lang)', (tester) async {
        appLanguage.value = lang;
        tester.view.physicalSize = const Size(360, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final (id, always) in [
          for (final id in WizardStepId.values) (id, false),
          (WizardStepId.location, true),
        ]) {
          await tester.pumpWidget(MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: PermissionDemo(key: ValueKey('$id-$always'), id: id, always: always),
              ),
            ),
          ));
          // Ҳар кадр: экран, ангушт, пахш ва натиҷа.
          for (var ms = 0; ms < 2600 * 9; ms += 650) {
            await tester.pump(const Duration(milliseconds: 650));
            expect(tester.takeException(), isNull, reason: '$id at $ms ms');
          }
          expect(find.text(tr('Видеои кӯтоҳ')), findsOneWidget);
        }
        appLanguage.value = 'tg';
      });
    }

    testWidgets('accessibility video shows the restricted-settings path, incl. no ⋮', (tester) async {
      appLanguage.value = 'tg';
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PermissionDemo(id: WizardStepId.accessibility))));
      final seen = <String>{};
      for (var ms = 0; ms < 2600 * 8; ms += 650) {
        await tester.pump(const Duration(milliseconds: 650));
        for (final w in tester.widgetList<Text>(find.byType(Text))) {
          if (w.data != null) seen.add(w.data!);
        }
      }
      expect(seen, contains('Агар «Ограниченная настройка» барояд — «ОК»-ро пахш кунед'));
      expect(seen, contains('Дар App info ⋮ (се нуқта)-ро дар кунҷи рости боло пахш кунед'));
      expect(seen, contains('Агар ⋮ набошад: саҳифаро поён кашед ва ин сатрро пахш кунед'));
      expect(seen, contains('Разрешить ограниченные настройки'));
      expect(seen.any((t) => t.endsWith('/8')), isTrue);
    });

    testWidgets('Android labels follow the app language', (tester) async {
      appLanguage.value = 'en';
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PermissionDemo(id: WizardStepId.notifications))));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Allow NIGOH Family to send you notifications?'), findsOneWidget);
      expect(find.text('Tap “Allow”'), findsOneWidget);
      appLanguage.value = 'ru';
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PermissionDemo(key: ValueKey('ru'), id: WizardStepId.notifications))));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Нажмите «Разрешить»'), findsOneWidget);
    });

    testWidgets('tap pauses and resumes the video', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PermissionDemo(id: WizardStepId.usage))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('permission-demo')));
      await tester.pump();
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      // Ҳангоми таваққуф кадр иваз намешавад.
      final before = find.text('1/2').evaluate().length;
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('1/2').evaluate().length, before);
    });
  });

  group('first-run guide', () {
    testWidgets('pending flag is shown once', (tester) async {
      expect(await GuideFlags.takePending('parent'), isFalse);
      await GuideFlags.markPending('parent');
      expect(await GuideFlags.takePending('child'), isFalse);
      expect(await GuideFlags.takePending('parent'), isTrue);
      expect(await GuideFlags.takePending('parent'), isFalse);
    });

    testWidgets('walks through the tips, highlights bar items and can be skipped', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bar = GlobalKey();
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          ctx = context;
          return Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: NigohBottomBar(
              key: bar,
              selectedIndex: 0,
              onSelected: (_) {},
              items: const [
                NigohBottomBarItem(icon: Icon(Icons.home), selectedIcon: Icon(Icons.home), label: 'A'),
                NigohBottomBarItem(icon: Icon(Icons.map), selectedIcon: Icon(Icons.map), label: 'B'),
              ],
            ),
          );
        }),
      ));
      final rect = bottomBarItemRect(bar, 1, 2)!;
      expect(rect.left, greaterThan(200));
      expect(rect.bottom, lessThanOrEqualTo(800));

      showCoachGuide(ctx, [
        const GuideTip(icon: Icons.waving_hand, title: 'Салом', body: 'Аввал'),
        GuideTip(icon: Icons.map, title: 'Харита', body: 'Дуюм', target: () => bottomBarItemRect(bar, 1, 2)),
        const GuideTip(icon: Icons.check, title: 'Тамом', body: 'Сеюм'),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Салом'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('guide-next')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Харита'), findsOneWidget);
      // Корт болои тугмаи равшаншуда меистад, на рӯи он.
      final card = tester.getRect(find.byKey(const ValueKey('guide-card-1')));
      expect(card.bottom, lessThanOrEqualTo(rect.top));
      await tester.tap(find.byKey(const ValueKey('guide-next')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(tr('Фаҳмидам')), findsOneWidget);
      expect(find.byKey(const ValueKey('guide-skip')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('guide-next')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Тамом'), findsNothing);

      showCoachGuide(ctx, [
        const GuideTip(icon: Icons.waving_hand, title: 'Боз', body: '1'),
        const GuideTip(icon: Icons.check, title: 'Охир', body: '2'),
      ]);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('guide-skip')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Боз'), findsNothing);
    });
  });

  group('review prompt', () {
    late List<http.Request> sent;
    late NigohApi api;

    setUp(() {
      sent = [];
      api = NigohApi(
        client: MockClient((req) async {
          sent.add(req);
          return http.Response(jsonEncode({'status': 'success'}), 200, headers: {'content-type': 'application/json'});
        }),
      )..token = 't';
    });
    tearDown(() => ReviewPrompt.now = DateTime.now);

    Future<BuildContext> pumpHost(WidgetTester tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(SessionScope(
        session: Session(api: api),
        child: MaterialApp(home: Builder(builder: (context) {
          ctx = context;
          return const Scaffold(body: SizedBox.expand());
        })),
      ));
      return ctx;
    }

    testWidgets('asks only after a few days and a few wins, and not too often', (tester) async {
      final ctx = await pumpHost(tester);
      var day = DateTime(2026, 12, 1, 10);
      ReviewPrompt.now = () => day;
      Future<void> win() async {
        await tester.runAsync(() => ReviewPrompt.recordWin(ctx));
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      }

      // Рӯзи аввал: ҳатто бо 5 муваффақият намепурсад.
      for (var i = 0; i < 5; i++) {
        await win();
      }
      expect(find.byKey(const ValueKey('review-send')), findsNothing);

      // Баъд аз 3 рӯз — мепурсад.
      day = day.add(const Duration(days: 3));
      await win();
      expect(find.byKey(const ValueKey('review-send')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('review-later')));
      await tester.pumpAndSettle();

      // Дар 14 рӯзи оянда боз намепурсад.
      day = day.add(const Duration(days: 5));
      await win();
      expect(find.byKey(const ValueKey('review-send')), findsNothing);

      // «Дигар напурсед» — тамом.
      day = day.add(const Duration(days: 20));
      await win();
      expect(find.byKey(const ValueKey('review-send')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('review-never')));
      await tester.pumpAndSettle();
      day = day.add(const Duration(days: 40));
      await win();
      expect(find.byKey(const ValueKey('review-send')), findsNothing);
      expect(sent, isEmpty);
    });

    testWidgets('sends stars, likes and text, then thanks', (tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctx = await pumpHost(tester);
      ReviewPrompt.show(ctx, api: api);
      await tester.pumpAndSettle();
      final send = find.byKey(const ValueKey('review-send'));
      expect(tester.widget<ButtonStyleButton>(send).onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('review-star-5')));
      await tester.pumpAndSettle();
      expect(find.text(tr('Аъло!')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('review-like-map')));
      await tester.enterText(find.byKey(const ValueKey('review-comment')), 'Харита хеле қулай');
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(sent, hasLength(1));
      expect(sent.single.url.path, '/api/mobile/review');
      final body = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(body, {'rating': 5, 'comment': 'Харита хеле қулай', 'liked': ['map']});
      expect(find.byKey(const ValueKey('review-thanks')), findsOneWidget);
      // Баъди фиристодан худкор дигар намепурсад.
      expect((await SharedPreferences.getInstance()).getBool('nigoh.review.done'), isTrue);
    });

    testWidgets('a low rating asks what to improve and hides the likes', (tester) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctx = await pumpHost(tester);
      ReviewPrompt.show(ctx, api: api);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-star-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('review-like-map')), findsNothing);
      expect(find.text(tr('Чӣ беҳтар кунем?')), findsOneWidget);
    });
  });
}
