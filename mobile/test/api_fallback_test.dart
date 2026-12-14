import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/core/api.dart';

void main() {
  http.Response ok() => http.Response(
    jsonEncode({'version': '3.4.0', 'version_code': 60}),
    200,
    headers: {'content-type': 'application/json'},
  );

  test('default server is the IP, the domain is the backup', () {
    final api = NigohApi(client: MockClient((_) async => ok()));
    expect(api.baseUrl, nigohServerIpUrl);
    expect(api.baseUrls, [nigohServerIpUrl, nigohDomainUrl]);
  });

  test('falls back to the domain when the IP cannot be reached and remembers it', () async {
    final hosts = <String>[];
    final api = NigohApi(
      client: MockClient((req) async {
        hosts.add(req.url.host);
        if (req.url.host == '161.97.138.84') {
          throw const SocketException('Connection refused');
        }
        return ok();
      }),
    );
    expect((await api.version(59))['version'], '3.4.0');
    expect(hosts, ['161.97.138.84', 'nigoh.family.tj']);
    expect(api.baseUrl, nigohDomainUrl);
    hosts.clear();
    await api.version(59);
    expect(hosts, ['nigoh.family.tj']);
  });

  test('a broken domain (DNS) does not matter while the IP works', () async {
    final hosts = <String>[];
    final api = NigohApi(
      client: MockClient((req) async {
        hosts.add(req.url.host);
        if (req.url.host == 'nigoh.family.tj') {
          throw http.ClientException('Failed host lookup: nigoh.family.tj');
        }
        return ok();
      }),
    );
    await api.version(59);
    expect(hosts, ['161.97.138.84']);
  });

  test('a timed-out POST is not repeated on the other server', () async {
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

  test('both servers down gives a clear error', () async {
    final api = NigohApi(
      client: MockClient((_) async => throw const SocketException('down')),
    );
    await expectLater(api.version(59), throwsA(isA<ApiException>()));
  });

  test('an explicit base URL (tests, dev) has no fallback', () {
    final api = NigohApi(client: MockClient((_) async => ok()), baseUrl: 'http://t');
    expect(api.baseUrls, ['http://t']);
  });
}
