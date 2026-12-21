import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/offline_cache.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/chat/chat_screen.dart';
import 'package:nigoh_family_parent/features/parent/family_controller.dart';
import 'package:nigoh_family_parent/features/settings/about_screen.dart';
import 'package:nigoh_family_parent/ui/winter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResp(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OfflineCache.offline.value = false;
  });

  tearDown(() {
    seasonClock = DateTime.now;
    seasonalEnabled = false;
  });

  group('winter', () {
    testWidgets('snow only in December', (tester) async {
      seasonalEnabled = true;
      seasonClock = () => DateTime(2026, 12, 21);
      await tester.pumpWidget(const MaterialApp(home: WinterOverlay(child: Text('app'))));
      expect(find.byType(Snowfall), findsOneWidget);

      seasonClock = () => DateTime(2027, 2, 3);
      await tester.pumpWidget(const MaterialApp(home: WinterOverlay(child: Text('app 2'))));
      expect(find.byType(Snowfall), findsNothing);
    });

    testWidgets('New Year greeting on 01.01.2027, once', (tester) async {
      seasonalEnabled = true;
      seasonClock = () => DateTime(2027, 1, 1, 0, 5);
      await tester.pumpWidget(const MaterialApp(home: NewYearGate(child: Text('home'))));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('new-year-greeting')), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);
      expect(find.text('Соли нав муборак!'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new-year-close')));
      await tester.pump();
      expect(find.byKey(const ValueKey('new-year-greeting')), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(NewYearGate.prefKey(2027)), isTrue);

      // Next open: no greeting again.
      await tester.pumpWidget(const MaterialApp(home: NewYearGate(child: Text('home again'))));
      await tester.pump();
      expect(find.byKey(const ValueKey('new-year-greeting')), findsNothing);
    });

    testWidgets('no greeting in the middle of the year', (tester) async {
      seasonalEnabled = true;
      seasonClock = () => DateTime(2027, 6, 1);
      await tester.pumpWidget(const MaterialApp(home: NewYearGate(child: Text('home'))));
      await tester.pump();
      expect(find.byKey(const ValueKey('new-year-greeting')), findsNothing);
    });
  });

  testWidgets('About shows the developer from the server', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'NIGOH Family',
      packageName: 'tj.nigoh.family',
      version: '4.0.0',
      buildNumber: '64',
      buildSignature: '',
    );
    final client = MockClient((req) async => jsonResp({
      'developer': {'name': 'Мунис Раҷабзода', 'city': 'Душанбе, Тоҷикистон', 'since': '2026-09'},
    }));
    await tester.pumpWidget(
      SessionScope(
        session: Session(api: NigohApi(client: client, baseUrl: 'http://t')),
        child: const MaterialApp(home: AboutScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Мунис Раҷабзода'), findsOneWidget);
    expect(find.text('Душанбе, Тоҷикистон'), findsOneWidget);
    expect(find.text('NIGOH-ро аз сентябри 2026 месозад'), findsOneWidget);
    expect(find.text('Версия 4.0.0 (64)'), findsOneWidget);
  });

  test('family opens from the offline cache when there is no internet', () async {
    var online = true;
    final client = MockClient((req) async {
      if (!online) throw http.ClientException('no route');
      if (req.url.path == '/api/mobile/v2/snapshot') {
        return jsonResp({
          'children': [
            {'id': 3, 'name': 'Сомон', 'paired': true, 'age': 10},
          ],
        });
      }
      return jsonResp({'places': [], 'routes': []});
    });
    final api = NigohApi(client: client, baseUrl: 'http://t', fallbackUrls: const []);
    final first = FamilyController(api, pollInterval: null, cacheKey: 'u1');
    await first.refresh();
    expect(first.children.single.name, 'Сомон');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    online = false;
    final second = FamilyController(api, pollInterval: null, cacheKey: 'u1');
    TestWidgetsFlutterBinding.instance; // keep binding
    second.start();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(second.children.single.name, 'Сомон');
    expect(second.fromCache, isTrue);
    expect(OfflineCache.offline.value, isTrue);
    second.dispose();
    first.dispose();
  });

  testWidgets('chat message is kept offline and sent when internet returns', (tester) async {
    var online = false;
    final posts = <String>[];
    final client = MockClient((req) async {
      if (!online) throw http.ClientException('offline');
      if (req.url.path.endsWith('/chat/read')) return jsonResp({'status': 'success'});
      if (req.method == 'POST') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        posts.add(body['content'] as String);
        return jsonResp({
          'status': 'success',
          'message': {
            'id': 5,
            'sender_role': 'child',
            'sender_name': 'Алӣ',
            'message_type': 'text',
            'content': body['content'],
            'created_at': '2026-12-21 08:30:00',
          },
        });
      }
      return jsonResp({'messages': []});
    });
    final session = Session(api: NigohApi(client: client, baseUrl: 'http://t', fallbackUrls: const []))
      ..role = 'child'
      ..api.role = 'child';
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: const MaterialApp(home: ChatScreen(childId: 7, title: 'Модар')),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Салом, модар');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Салом, модар'), findsOneWidget);
    expect(find.text('Интизори интернет…'), findsOneWidget);
    expect(posts, isEmpty);
    final saved = (await SharedPreferences.getInstance()).getString('nigoh.offline.outbox.7');
    expect(saved, contains('Салом, модар'));

    online = true;
    await tester.pump(ChatScreen.pollInterval);
    await tester.pump(const Duration(seconds: 1));
    expect(posts, ['Салом, модар']);
    expect(find.text('Интизори интернет…'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
