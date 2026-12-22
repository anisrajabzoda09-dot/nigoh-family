// Суратҳои Google Play аз экранҳои воқеии барнома (бо маълумоти намунавӣ, на маълумоти корбарон).
// Иҷро: STORE_SHOTS=1 STORE_OUT=/path flutter test test/store/store_shots_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/models.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/chat/chat_screen.dart';
import 'package:nigoh_family_parent/features/child/child_home.dart';
import 'package:nigoh_family_parent/features/child/child_sync.dart';
import 'package:nigoh_family_parent/features/parent/family_controller.dart';
import 'package:nigoh_family_parent/features/parent/parent_home.dart';
import 'package:nigoh_family_parent/features/parent/weekly_report.dart';
import 'package:nigoh_family_parent/features/settings/app_lock.dart';
import 'package:nigoh_family_parent/ui/theme.dart';
import 'package:nigoh_family_parent/ui/winter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../parent_features_test.dart' show FakeServer, richSnapshot;
import 'store_kit.dart';

http.Response _json(Object body) =>
    http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});

String _iso(DateTime t) => t.toUtc().toIso8601String();

Map<String, dynamic> _app(String pkg, String name, {bool blocked = false, int limit = 0, int used = 0, Map? schedule}) => {
  'package_name': pkg,
  'app_name': name,
  'app_icon': '',
  'is_blocked': blocked,
  'daily_limit_minutes': limit,
  'schedule': schedule,
  'usage_minutes_today': used,
};

Map<String, dynamic> _family() {
  final snap = richSnapshot(pending: 1, unread: 2, bedtime: {'enabled': true, 'start': '21:30', 'end': '07:00'});
  final child = (snap['children'] as List).first as Map<String, dynamic>;
  child['name'] = 'Сино';
  child['battery_level'] = 78;
  (child['location'] as Map)['battery_level'] = 78;
  child['apps'] = [
    _app('com.google.android.youtube', 'YouTube', limit: 60, used: 42),
    _app('com.zhiliaoapp.musically', 'TikTok', blocked: true),
    _app('com.roblox.client', 'Roblox', limit: 45, used: 20),
    _app('com.duolingo', 'Duolingo', used: 25),
    _app('org.telegram.messenger', 'Telegram', limit: 90, used: 15,
        schedule: {'enabled': true, 'start': '08:00', 'end': '13:00', 'weekdays': [1, 2, 3, 4, 5]}),
    _app('com.instagram.android', 'Instagram', blocked: true),
    _app('com.android.chrome', 'Chrome', used: 12),
  ];
  return snap;
}

const _blue = [Color(0xFF26338F), Color(0xFF4357E0), Color(0xFF38A5FF)];
const _violet = [Color(0xFF3B1F8F), Color(0xFF7C5CFF), Color(0xFFB59CFF)];
const _mint = [Color(0xFF0B5F4B), Color(0xFF19B88A), Color(0xFF7BE0C0)];
const _coral = [Color(0xFF8F1F3B), Color(0xFFEF5350), Color(0xFFFF9A8B)];
const _night = [Color(0xFF080C24), Color(0xFF1B2266), Color(0xFF3949AB)];
const _amber = [Color(0xFF8A4B00), Color(0xFFFFA000), Color(0xFFFFD54F)];

Widget _app0(Session session, Widget home, {ThemeData? theme}) => SessionScope(
  session: session,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: withRealFonts(theme ?? NigohTheme.light()),
    home: home,
  ),
);

void main() {
  setUpAll(() async {
    if (storeShotsEnabled) await loadRealFonts();
  });
  setUp(() => SharedPreferences.setMockInitialValues({'nigoh.child_id': 7}));

  Future<FamilyController> controller(WidgetTester tester, FakeServer server) async {
    final c = FamilyController(server.api, pollInterval: null);
    addTearDown(c.dispose);
    await tester.runAsync(c.refresh);
    return c;
  }

  testWidgets('01 parent home', (tester) async {
    setStoreView(tester);
    final server = FakeServer(_family());
    final c = await controller(tester, server);
    final session = Session(api: server.api)..user = {'full_name': 'Модар Каримова'};
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Оилаатон ҳамеша дар назар',
      subtitle: 'Ҷойгиршавӣ, батарея ва вақти экрани фарзанд дар як ҷо',
      colors: _blue,
      screen: _app0(session, ParentHome(controller: c)),
    )));
    await tester.pumpAndSettle();
    await saveShot(tester, '01_oila');
  }, skip: !storeShotsEnabled);

  testWidgets('02 apps', (tester) async {
    setStoreView(tester);
    final server = FakeServer(_family());
    final c = await controller(tester, server);
    final session = Session(api: server.api)..user = {'full_name': 'Модар Каримова'};
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Бозиҳо — бо вақт, на бе охир',
      subtitle: 'Барномаро бандед ё ҳадди рӯзона гузоред',
      colors: _violet,
      screen: _app0(session, ParentHome(controller: c)),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Барномаҳо').last);
    await tester.pumpAndSettle();
    await saveShot(tester, '02_barnomaho');
  }, skip: !storeShotsEnabled);

  testWidgets('03 chat', (tester) async {
    setStoreView(tester);
    final now = DateTime.now();
    Map<String, dynamic> m(int id, String role, String content, {String type = 'text', int minutesAgo = 0, int dur = 0}) => {
      'id': id,
      'child_id': 7,
      'sender_role': role,
      'sender_name': role == 'parent' ? 'Модар' : 'Сино',
      'message_type': type,
      'content': content,
      'duration_sec': dur,
      'created_at': _iso(now.subtract(Duration(minutes: minutesAgo))),
      'is_read': true,
    };
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/chat/read')) return _json({'status': 'success'});
      return _json({
        'messages': [
          m(1, 'child', 'Модарҷон, ман ба мактаб расидам', minutesAgo: 50),
          m(2, 'parent', '🥰', type: 'sticker', minutesAgo: 49),
          m(3, 'parent', 'Офарин! Баъди дарс ба ман занг зан', minutesAgo: 48),
          m(4, 'child', 'media:${'a' * 32}.m4a', type: 'voice', minutesAgo: 12, dur: 14),
          m(5, 'parent', 'Хуб, соати 2 туро мегирам 🚗', minutesAgo: 10),
          m(6, 'child', '👍', type: 'sticker', minutesAgo: 9),
        ],
      });
    });
    final session = Session(api: NigohApi(client: client, baseUrl: 'http://t'))
      ..role = 'parent'
      ..api.role = 'parent';
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Чат бо стикер ва овоз',
      subtitle: 'Паём, сурат ва паёми овозӣ — ҳатто бе интернет гум намешавад',
      colors: _mint,
      screen: _app0(session, const ChatScreen(childId: 7, title: 'Сино')),
    )));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await saveShot(tester, '03_chat');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, skip: !storeShotsEnabled);

  testWidgets('04 app lock', (tester) async {
    setStoreView(tester);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('tj.nigoh/app_lock'), (call) async {
      if (call.method == 'verify') return {'ok': false, 'error': 'wrong', 'left': 4};
      return false;
    });
    final session = Session(api: NigohApi(client: MockClient((_) async => _json({})), baseUrl: 'http://t'))
      ..user = {'full_name': 'Модар Каримова'};
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Рамз ва изи ангушт',
      subtitle: 'Бе шумо касе NIGOH-ро кушода наметавонад',
      colors: _night,
      screen: _app0(
        session,
        AppLockScreen(
          status: const AppLockStatus(isSet: true, biometric: true),
          session: session,
          onUnlocked: () {},
        ),
      ),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pin-key-2')));
    await tester.tap(find.byKey(const ValueKey('pin-key-5')));
    await tester.pumpAndSettle();
    await saveShot(tester, '04_qulf');
  }, skip: !storeShotsEnabled);

  testWidgets('05 child home', (tester) async {
    setStoreView(tester);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('tj.nigoh/device_control'), (call) async {
      if (call.method == 'getProtectionStatus') {
        return {'usage': true, 'overlay': true, 'accessibility': true, 'location': true, 'notifications': true};
      }
      if (call.method == 'getInstalledApps') return [{'packageName': 'com.a', 'appName': 'A'}];
      return null;
    });
    final child = (_family()['children'] as List).first as Map<String, dynamic>;
    child['parent_name'] = 'Модар';
    final api = NigohApi(
      client: MockClient((req) async {
        if (req.url.path == '/api/mobile/v2/snapshot') return _json({'child': child});
        if (req.url.path.endsWith('/coins')) {
          return _json({
            'coins': 4, 'somoni': 20, 'granted_this_week': 3,
            'history': [{'kind': 'grant', 'amount': 3}],
            'badges': ['early_sleep', 'explorer'], 'suggested_coins': 2,
          });
        }
        return _json({'status': 'success'});
      }),
      baseUrl: 'http://t',
    )..token = 't';
    final sync = ChildSync(api: api, trackLocation: false, listenPackageEvents: false);
    addTearDown(sync.dispose);
    final session = Session(api: api)
      ..role = 'child'
      ..api.role = 'child'
      ..user = {'full_name': 'Сино'};
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Барои фарзанд — дӯстона',
      subtitle: 'Тангаҳо, нишонаҳои ҳафта ва тугмаи SOS',
      colors: _amber,
      screen: _app0(session, ChildHome(sync: sync)),
    )));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await saveShot(tester, '05_farzand');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, skip: !storeShotsEnabled);

  testWidgets('06 weekly report', (tester) async {
    setStoreView(tester);
    final today = DateTime.now();
    const mins = [95, 140, 80, 120, 65, 150, 70];
    final days = [
      for (var i = 6; i >= 0; i--)
        {
          'date': today.subtract(Duration(days: i)).toIso8601String().substring(0, 10),
          'minutes': mins[6 - i],
          'top': [
            {'package_name': 'com.google.android.youtube', 'app_name': 'YouTube', 'minutes': (mins[6 - i] * .45).round()},
            {'package_name': 'com.duolingo', 'app_name': 'Duolingo', 'minutes': (mins[6 - i] * .25).round()},
            {'package_name': 'com.roblox.client', 'app_name': 'Roblox', 'minutes': (mins[6 - i] * .2).round()},
          ],
        },
    ];
    final server = FakeServer(_family());
    server.getResponses['/usage'] = {'days': days};
    final child = FamilyChild.fromJson(((_family()['children'] as List).first as Map).cast<String, dynamic>());
    final session = Session(api: server.api)..user = {'full_name': 'Модар Каримова'};
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Ҳисоботи ҳафта',
      subtitle: 'Кадом барнома чанд вақт гирифт — рӯз ба рӯз',
      colors: _coral,
      screen: _app0(session, WeeklyReportScreen(api: server.api, child: child)),
    )));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    await saveShot(tester, '06_hafta');
  }, skip: !storeShotsEnabled);

  testWidgets('07 settings', (tester) async {
    setStoreView(tester);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('tj.nigoh/device_control'),
      (call) async => call.method == 'getLocalPinStatus' ? true : null,
    );
    final server = FakeServer(_family());
    final c = await controller(tester, server);
    final session = Session(api: server.api)
      ..user = {'full_name': 'Модар Каримова', 'email': 'modar@mail.tj'}
      ..role = 'parent';
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Амният дар дасти шумо',
      subtitle: 'PIN-и волидайн, қулфи барнома ва ҳимояи дуқабата',
      colors: _blue,
      screen: _app0(session, ParentHome(controller: c)),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Танзимот').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ҳимояи дуқабата'), 200, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 260));
    await tester.pumpAndSettle();
    await saveShot(tester, '07_amniyat');
  }, skip: !storeShotsEnabled);

  testWidgets('08 new year', (tester) async {
    setStoreView(tester);
    await tester.pumpWidget(storeRoot(StoreFrame(
      title: 'Соли нав муборак! 🎄',
      subtitle: 'Дар декабр барф меборад, 1 январ NIGOH шуморо табрик мекунад',
      colors: _night,
      screen: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: withRealFonts(NigohTheme.light()),
        home: NewYearGreeting(year: 2027, onClose: () {}),
      ),
    )));
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await saveShot(tester, '08_soli_nav');
    await tester.pumpWidget(const SizedBox());
  }, skip: !storeShotsEnabled);
}
