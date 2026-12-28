import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';

void main() {
  http.Response ok() => http.Response(
    jsonEncode({'version': '4.0.0', 'version_code': 64}),
    200,
    headers: {'content-type': 'application/json'},
  );

  test('default server is the official domain only', () {
    final api = NigohApi(client: MockClient((_) async => ok()));
    expect(api.baseUrl, nigohServerUrl);
    expect(api.baseUrls, [nigohServerUrl]);
    expect(nigohServerUrl, 'https://nigoh.family.tj');
  });

  test('requests go only to nigoh.family.tj, never to the old server IP', () async {
    final hosts = <String>[];
    final api = NigohApi(
      client: MockClient((req) async {
        hosts.add(req.url.host);
        return ok();
      }),
    );
    expect((await api.version(64))['version'], '4.0.0');
    expect(hosts, ['nigoh.family.tj']);
    expect(api.baseUrl, nigohServerUrl);
  });

  test('a timed-out POST is not repeated on another server', () async {
    var calls = 0;
    final api = NigohApi(
      client: MockClient((req) async {
        calls++;
        throw TimeoutException('slow');
      }),
    )..token = 't';
    await expectLater(
      api.sendChat(1, 'Салом'),
      throwsA(isA<ApiException>()),
    );
    expect(calls, 1);
  });

  test('server down gives a clear error', () async {
    final api = NigohApi(
      client: MockClient((_) async => throw const SocketException('down')),
    );
    await expectLater(api.version(64), throwsA(isA<ApiException>()));
  });

  test('an explicit base URL (tests, dev) has no fallback', () {
    final api = NigohApi(client: MockClient((_) async => ok()), baseUrl: 'http://t');
    expect(api.baseUrls, ['http://t']);
  });
}
