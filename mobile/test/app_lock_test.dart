import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/session.dart';
import 'package:nigoh_family_parent/features/settings/app_lock.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tj.nigoh/app_lock');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late String? storedPin;
  late int fails;
  late List<String> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({'nigoh.child_id': 7, 'nigoh.app_lock.bio': false});
    storedPin = '2580';
    fails = 0;
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'status':
          return {'isSet': storedPin != null, 'setAt': 1000, 'biometric': false};
        case 'setPin':
          storedPin = call.arguments['pin'] as String;
          return true;
        case 'verify':
          if (call.arguments['pin'] == storedPin) return {'ok': true};
          fails++;
          return {'ok': false, 'error': 'wrong', 'left': 5 - fails};
        case 'clear':
          storedPin = null;
          return null;
      }
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Session session(http.Client client, {String role = 'parent'}) =>
      Session(api: NigohApi(client: client, baseUrl: 'http://t'))
        ..role = role
        ..api.role = role
        ..api.token = 'tok';

  Future<void> pumpGate(WidgetTester tester, Session s) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SessionScope(
        session: s,
        child: const MaterialApp(
          home: AppLockGate(child: Scaffold(body: Text('SECRET HOME'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(find.byKey(ValueKey('pin-key-$d')));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('locks on start, wrong code shakes, right code opens', (tester) async {
    await pumpGate(tester, session(MockClient((_) async => http.Response('{}', 200))));
    expect(find.byKey(const ValueKey('app-lock-screen')), findsOneWidget);
    expect(find.text('SECRET HOME'), findsNothing);

    await enter(tester, '1111');
    expect(find.textContaining('4'), findsWidgets); // «Боз 4 кӯшиш»
    expect(find.byKey(const ValueKey('app-lock-screen')), findsOneWidget);

    await enter(tester, '2580');
    expect(find.byKey(const ValueKey('app-lock-screen')), findsNothing);
    expect(find.text('SECRET HOME'), findsOneWidget);
  });

  testWidgets('no code set → app opens directly', (tester) async {
    storedPin = null;
    await pumpGate(tester, session(MockClient((_) async => http.Response('{}', 200))));
    expect(find.byKey(const ValueKey('app-lock-screen')), findsNothing);
    expect(find.text('SECRET HOME'), findsOneWidget);
  });

  testWidgets('child forgot → parent resets → phone opens by itself', (tester) async {
    final paths = <String>[];
    var reset = false;
    final client = MockClient((request) async {
      paths.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/app-lock/forgot')) return http.Response('{"status":"success"}', 200);
      if (request.url.path.endsWith('/app-lock')) {
        return http.Response(reset ? '{"reset_at":"2030-01-01T00:00:00Z"}' : '{"reset_at":null}', 200);
      }
      return http.Response('{}', 200);
    });
    await pumpGate(tester, session(client, role: 'child'));
    await tester.tap(find.byKey(const ValueKey('app-lock-forgot')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(paths, contains('POST /api/mobile/v2/children/7/app-lock/forgot'));

    await tester.pump(const Duration(seconds: 6));
    expect(find.byKey(const ValueKey('app-lock-screen')), findsOneWidget);

    reset = true;
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(calls, contains('clear'));
    expect(find.text('SECRET HOME'), findsOneWidget);
  });

  testWidgets('setup asks twice and refuses mismatches', (tester) async {
    storedPin = null;
    await tester.pumpWidget(const MaterialApp(home: PinSetupScreen()));
    await tester.pumpAndSettle();
    await enter(tester, '1111');
    expect(storedPin, isNull); // too easy
    await enter(tester, '4826');
    await enter(tester, '4827');
    expect(storedPin, isNull); // mismatch → start again
    await enter(tester, '4826');
    await enter(tester, '4826');
    expect(storedPin, '4826');
  });
}
