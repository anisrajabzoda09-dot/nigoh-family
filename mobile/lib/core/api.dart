// Файл: муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

import '../l10n/l10n.dart';

/// Суроғаи асосии сервер — бевосита бо IP (сертификати Let's Encrypt барои IP).
/// Ҳатто агар номи домен (DNS) кор накунад, барнома ба сервер мерасад.
const nigohServerIpUrl = 'https://161.97.138.84';

/// Суроғаи эҳтиётӣ — домени расмӣ, агар IP дастнорас бошад.
const nigohDomainUrl = 'https://nigoh.family.tj';

/// Суроғаи асосии API (бо `--dart-define=NIGOH_API_BASE_URL=...` иваз мешавад).
const nigohApiBaseUrl = String.fromEnvironment(
  'NIGOH_API_BASE_URL',
  defaultValue: nigohServerIpUrl,
);

/// ApiException додаҳо ва рафтори API ва session-ро ифода мекунад.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  /// Қимати ҳисобшудаи unauthorized-ро аз ҳолати ҷорӣ бармегардонад.
  bool get unauthorized => statusCode == 401;

  /// Намоиши матнии ApiException-ро барои log бармегардонад.
  @override
  String toString() => message;
}

/// AppleSignInConfig додаҳо ва рафтори API ва session-ро ифода мекунад.
class AppleSignInConfig {
  const AppleSignInConfig({
    required this.enabled,
    this.clientId,
    this.redirectUri,
  });

  /// AppleSignInConfig-ро аз JSON-и сервер месозад.
  factory AppleSignInConfig.fromJson(Map<String, dynamic> json) {
    final clientId = json['client_id']?.toString() ?? '';
    final redirectUri = json['redirect_uri']?.toString() ?? '';
    return AppleSignInConfig(
      enabled:
          json['enabled'] == true &&
          clientId.isNotEmpty &&
          redirectUri.isNotEmpty,
      clientId: clientId.isEmpty ? null : clientId,
      redirectUri: redirectUri.isEmpty ? null : redirectUri,
    );
  }

  /// Қимати enabled-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final bool enabled;

  /// Қимати clientId-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final String? clientId;

  /// Қимати redirectUri-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final String? redirectUri;
}

/// GitHubSignInConfig додаҳо ва рафтори API ва session-ро ифода мекунад.
class GitHubSignInConfig {
  const GitHubSignInConfig({
    required this.enabled,
    this.startUrl,
    this.callbackScheme,
  });

  /// GitHubSignInConfig-ро аз JSON-и сервер месозад.
  factory GitHubSignInConfig.fromJson(Map<String, dynamic> json) {
    final startUrl = json['start_url']?.toString() ?? '';
    final callbackScheme = json['callback_scheme']?.toString() ?? '';
    return GitHubSignInConfig(
      enabled:
          json['enabled'] == true &&
          startUrl.isNotEmpty &&
          callbackScheme.isNotEmpty,
      startUrl: startUrl.isEmpty ? null : startUrl,
      callbackScheme: callbackScheme.isEmpty ? null : callbackScheme,
    );
  }

  /// Қимати enabled-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final bool enabled;

  /// Қимати startUrl-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final String? startUrl;

  /// Қимати callbackScheme-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  final String? callbackScheme;
}

/// NigohApi додаҳо ва рафтори API ва session-ро ифода мекунад.
class NigohApi {
  NigohApi({
    http.Client? client,
    String baseUrl = nigohApiBaseUrl,
    List<String>? fallbackUrls,
  }) : _client = client ?? http.Client(),
       _bases = {
         baseUrl,
         ...?(fallbackUrls ??
             (baseUrl == nigohApiBaseUrl ? const [nigohDomainUrl] : null)),
       }.toList();

  final http.Client _client;

  /// Суроғаҳои сервер бо тартиби афзалият; [baseUrl] ҳамонест, ки охирин бор кор кард.
  final List<String> _bases;
  int _active = 0;

  /// Суроғаи ҷории сервер.
  String get baseUrl => _bases[_active];

  /// Ҳамаи суроғаҳо (барои хидмати огоҳиҳои Android).
  List<String> get baseUrls => List.unmodifiable(_bases);

  /// Қимати token-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  String? token;

  /// Қимати role-ро барои муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳо нигоҳ медорад.
  String? role;

  /// Function мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 15);

  /// send дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    Duration timeout = _timeout,
  }) async {
    http.Response response;
    var attempt = 0;
    while (true) {
      final index = (_active + attempt) % _bases.length;
      final uri = Uri.parse('${_bases[index]}$path').replace(queryParameters: query);
      final request = http.Request(method, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'X-NIGOH-Device': 'android',
          'X-NIGOH-Lang': appLanguage.value,
          if (body != null) 'Content-Type': 'application/json',
          if (auth && token != null) 'Authorization': 'Bearer $token',
          'X-NIGOH-Role': ?role,
        });
      if (body != null) request.body = jsonEncode(body);
      final hasNext = attempt + 1 < _bases.length;
      try {
        final streamed = await _client.send(request).timeout(timeout);
        response = await http.Response.fromStream(streamed).timeout(timeout);
        _active = index;
        break;
      } on TimeoutException {
        // Дархости GET-ро дар суроғаи дигар такрор кардан бехатар аст; POST-ро не
        // (масалан, паём ду бор нарасад).
        if (hasNext && method == 'GET') {
          attempt++;
          continue;
        }
        throw ApiException(tr('Сервер ҷавоб надод. Интернетро санҷед.'));
      } on SocketException {
        // Пайваст нашуд (DNS, роҳ ё порт) — дархост ба сервер нарасидааст, такрор бехатар аст.
        if (hasNext) {
          attempt++;
          continue;
        }
        throw ApiException(tr('Интернет нест. Пайвастшавиро санҷед.'));
      } on HandshakeException {
        if (hasNext) {
          attempt++;
          continue;
        }
        throw ApiException(tr('Пайвастшавӣ ба сервер нашуд.'));
      } on http.ClientException {
        if (hasNext) {
          attempt++;
          continue;
        }
        throw ApiException(tr('Пайвастшавӣ ба сервер нашуд.'));
      }
    }
    Map<String, dynamic> decoded = const {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(utf8.decode(response.bodyBytes));
        if (raw is Map) decoded = Map<String, dynamic>.from(raw);
      } catch (_) {
        // Додаҳо ба шакли бехатар табдил ва санҷида мешаванд.
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return decoded;
    if (response.statusCode == 401 && auth) onUnauthorized?.call();
    throw ApiException(
      _detail(decoded['detail']) ??
          tr('Хатогӣ дар сервер ({code}). Баъдтар кӯшиш кунед.', {
            'code': response.statusCode,
          }),
      statusCode: response.statusCode,
    );
  }

  /// detail мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  static String? _detail(Object? detail) {
    if (detail is String && detail.isNotEmpty) return detail;
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      final loc = first is Map ? (first['loc'] as List?)?.last : null;
      if (loc == 'password') return tr('Рамз бояд ақаллан 8 аломат бошад.');
      if (loc == 'email') return tr('Почтаи электронӣ нодуруст аст.');
      return tr('Маълумот нодуруст аст.');
    }
    return null;
  }

  // Қадами дохилии register барои API ва session.

  /// register дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<Map<String, dynamic>> register(
    String email,
    String password,
    String fullName,
  ) => _send(
    'POST',
    '/api/mobile/v3/auth/register',
    body: {'email': email, 'password': password, 'full_name': fullName},
    auth: false,
  );

  /// login дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<Map<String, dynamic>> login(String email, String password) => _send(
    'POST',
    '/api/mobile/v3/auth/login',
    body: {'email': email, 'password': password},
    auth: false,
  );

  /// google экран, dialog ё танзимоти мувофиқро мекушояд.
  Future<Map<String, dynamic>> google(String idToken) => _send(
    'POST',
    '/api/mobile/v3/auth/google',
    body: {'id_token': idToken},
    auth: false,
  );

  /// appleConfig мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<AppleSignInConfig> appleConfig() async => AppleSignInConfig.fromJson(
    await _send('GET', '/api/mobile/v3/auth/apple/config', auth: false),
  );

  /// signInWithApple мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> signInWithApple({
    required String identityToken,
    required String nonce,
    String? fullName,
  }) => _send(
    'POST',
    '/api/mobile/v3/auth/apple',
    body: {
      'identity_token': identityToken,
      'nonce': nonce,
      'full_name': fullName,
    },
    auth: false,
  );

  /// Кадом навъҳои ҳимояи дуқабата дар сервер фаъоланд (Authenticator, рамз ба почта).
  Future<({bool totp, bool email})> otpConfig() async {
    final j = await _send('GET', '/api/mobile/v3/auth/otp/config', auth: false);
    return (totp: j['totp'] == true, email: j['email'] == true);
  }

  /// Қадами дуюми воридшавӣ: чипта аз login ва рамзи 6-рақама ё рамзи эҳтиётӣ.
  Future<Map<String, dynamic>> loginOtp(String ticket, String code) => _send(
    'POST',
    '/api/mobile/v3/auth/login/otp',
    body: {'ticket': ticket, 'code': code},
    auth: false,
  );

  /// Рамзи воридшавиро ба почта мефиристад.
  Future<Map<String, dynamic>> requestEmailCode(String email) => _send(
    'POST',
    '/api/mobile/v3/auth/email-code',
    body: {'email': email},
    auth: false,
  );

  /// Рамзи почтаро месанҷад: token ё otp_required бармегардонад.
  Future<Map<String, dynamic>> verifyEmailCode(String email, String code) =>
      _send(
        'POST',
        '/api/mobile/v3/auth/email-code/verify',
        body: {'email': email, 'code': code},
        auth: false,
      );

  /// Ҳолати Authenticator-и ҳисоби ҷорӣ.
  Future<Map<String, dynamic>> totpStatus() =>
      _send('GET', '/api/mobile/v3/me/totp');

  /// Калиди навро месозад: secret, uri ва QR.
  Future<Map<String, dynamic>> totpSetup() =>
      _send('POST', '/api/mobile/v3/me/totp/setup');

  /// Аввалин рамзро месанҷад ва рамзҳои эҳтиётиро бармегардонад.
  Future<Map<String, dynamic>> totpConfirm(String code) =>
      _send('POST', '/api/mobile/v3/me/totp/confirm', body: {'code': code});

  /// Authenticator-ро бо рамз хомӯш мекунад.
  Future<Map<String, dynamic>> totpDisable(String code) =>
      _send('POST', '/api/mobile/v3/me/totp/disable', body: {'code': code});

  /// Рамзҳои эҳтиётии нав.
  Future<Map<String, dynamic>> totpRecovery(String code) =>
      _send('POST', '/api/mobile/v3/me/totp/recovery', body: {'code': code});

  /// githubConfig мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<GitHubSignInConfig> githubConfig() async =>
      GitHubSignInConfig.fromJson(
        await _send('GET', '/api/mobile/v3/auth/github/config', auth: false),
      );

  /// signInWithGitHub мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> signInWithGitHub({
    required String ticket,
    required String nonce,
  }) => _send(
    'POST',
    '/api/mobile/v3/auth/github',
    body: {'ticket': ticket, 'nonce': nonce},
    auth: false,
  );

  /// logout дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<void> logout() => _send('POST', '/api/mobile/v3/auth/logout');

  /// me мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> me() => _send('GET', '/api/mobile/v3/me');

  /// updateMe ҳолатро тағйир дода, интерфейс ё server-ро нав мекунад.
  Future<Map<String, dynamic>> updateMe({String? fullName, String? role}) =>
      _send(
        'PUT',
        '/api/mobile/v3/me',
        body: {'full_name': ?fullName, 'role': ?role},
      );

  /// uploadAvatar додаҳоро бо server ҳамоҳанг мекунад ва метавонад API-ро нависад.
  Future<String?> uploadAvatar(List<int> imageBytes) async => (await _send(
    'POST',
    '/api/mobile/v3/me/avatar',
    body: {'image_base64': base64Encode(imageBytes)},
  ))['avatar']?.toString();

  /// deleteAvatar маълумотро ҳазф карда, ҳолати вобастаро нав мекунад.
  Future<void> deleteAvatar() => _send('DELETE', '/api/mobile/v3/me/avatar');

  /// fileUrl мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  String? fileUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl$path';
  }

  // Қадами дохилии snapshot барои API ва session.

  /// snapshot мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> snapshot() =>
      _send('GET', '/api/mobile/v2/snapshot');

  /// createPairCode мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> createPairCode({
    required String childName,
    required String gender,
    required int age,
  }) => _send(
    'POST',
    '/api/mobile/v2/pair/code',
    body: {'child_name': childName, 'gender': gender, 'age': age},
  );

  /// pair дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<Map<String, dynamic>> pair(String code) =>
      _send('POST', '/api/mobile/v2/pair', body: {'pairing_code': code});

  /// unlinkChild маълумотро ҳазф карда, ҳолати вобастаро нав мекунад.
  Future<void> unlinkChild(int childId) =>
      _send('DELETE', '/api/mobile/v2/children/$childId');

  // Қадами дохилии syncApps барои API ва session.

  /// syncApps додаҳоро бо server ҳамоҳанг мекунад ва метавонад API-ро нависад.
  Future<Map<String, dynamic>> syncApps(
    int childId,
    List<Map<String, dynamic>> apps,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/apps/sync',
    body: {'apps': apps, 'snapshot_complete': true},
  );

  /// Ҳама маълумот дар бораи як барномаи фарзанд: насб, истифодаи дирӯз ва ҳафта, сайтҳо.
  Future<Map<String, dynamic>> appInfo(
    int childId,
    String packageName, {
    int days = 7,
  }) => _send(
    'GET',
    '/api/mobile/v2/children/$childId/apps/${Uri.encodeComponent(packageName)}/info',
    query: {'days': '$days'},
  );

  /// Видеоҳо ва рилсҳои YouTube-ро аз телефони фарзанд мефиристад.
  Future<Map<String, dynamic>> postMediaViews(
    int childId,
    List<Map<String, dynamic>> views,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/media-views',
    body: {'views': views},
  );

  /// Доменҳои дар браузер кушодашударо аз телефони фарзанд мефиристад.
  Future<Map<String, dynamic>> postWebVisits(
    int childId,
    List<Map<String, dynamic>> visits,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/web-visits',
    body: {'visits': visits},
  );

  /// updateRule ҳолатро тағйир дода, интерфейс ё server-ро нав мекунад.
  Future<Map<String, dynamic>> updateRule(
    int childId,
    String packageName,
    Map<String, dynamic> rule,
  ) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/apps/${Uri.encodeComponent(packageName)}',
    body: rule,
  );

  // Қадами дохилии syncLocation барои API ва session.

  /// syncLocation додаҳоро бо server ҳамоҳанг мекунад ва метавонад API-ро нависад.
  Future<void> syncLocation(int childId, Map<String, dynamic> location) =>
      _send(
        'POST',
        '/api/mobile/v2/children/$childId/location',
        body: location,
      );

  // Қадами дохилии chat барои API ва session.

  /// chat мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> chat(
    int childId, {
    int afterId = 0,
  }) async {
    final data = await _send(
      'GET',
      '/api/mobile/v2/children/$childId/chat',
      query: afterId > 0 ? {'after_id': '$afterId'} : null,
    );
    return (data['messages'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  /// sendChat дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<Map<String, dynamic>> sendChat(
    int childId,
    String content, {
    String messageType = 'text',
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/chat',
    body: {'content': content, 'message_type': messageType, 'duration_sec': 0},
  );

  /// markChatRead дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<void> markChatRead(int childId) =>
      _send('POST', '/api/mobile/v2/children/$childId/chat/read');

  /// Акс (image) ё паёми овозӣ (voice)-ро ба чат мефиристад.
  Future<Map<String, dynamic>> uploadChatMedia(
    int childId, {
    required String kind,
    required List<int> bytes,
    int durationSec = 0,
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/chat/media',
    body: {
      'kind': kind,
      'data_base64': base64Encode(bytes),
      'duration_sec': durationSec,
    },
    timeout: const Duration(seconds: 60),
  );

  /// Файли акс ё овози чатро (бо token) зеркашӣ мекунад.
  Future<List<int>> chatMediaBytes(int childId, String name) async {
    Object? lastError;
    for (var attempt = 0; attempt < _bases.length; attempt++) {
      final index = (_active + attempt) % _bases.length;
      final uri = Uri.parse(
        '${_bases[index]}/api/mobile/v2/children/$childId/chat/media/$name',
      );
      try {
        final response = await _client
            .get(uri, headers: {
              if (token != null) 'Authorization': 'Bearer $token',
              'X-NIGOH-Role': ?role,
            })
            .timeout(const Duration(seconds: 40));
        if (response.statusCode == 200) {
          _active = index;
          return response.bodyBytes;
        }
        throw ApiException(tr('Файл ёфт нашуд'), statusCode: response.statusCode);
      } on ApiException {
        rethrow;
      } catch (error) {
        lastError = error;
      }
    }
    throw ApiException(lastError is TimeoutException
        ? tr('Сервер ҷавоб надод. Интернетро санҷед.')
        : tr('Интернет нест. Пайвастшавиро санҷед.'));
  }

  /// «Дар бораи барнома»: маълумоти кӯтоҳи муаллиф.
  Future<Map<String, dynamic>> about() => _send('GET', '/api/mobile/about', auth: false);

  /// Фарзанд рамзи қулфи барномаро фаромӯш кард — ба волидайн хабар.
  Future<void> appLockForgot(int childId) =>
      _send('POST', '/api/mobile/v2/children/$childId/app-lock/forgot');

  /// Волид рамзи қулфи барномаро дар телефони фарзанд бекор мекунад.
  Future<void> appLockReset(int childId) =>
      _send('POST', '/api/mobile/v2/children/$childId/app-lock/reset');

  /// Вақти охирини бекор кардани рамз аз ҷониби волид (ё null).
  Future<DateTime?> appLockResetAt(int childId) async {
    final data = await _send('GET', '/api/mobile/v2/children/$childId/app-lock');
    final raw = data['reset_at']?.toString();
    return raw == null || raw.isEmpty ? null : DateTime.tryParse(raw);
  }

  // Қадами дохилии locationHistory барои API ва session.

  /// locationHistory мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> locationHistory(
    int childId, {
    int hours = 24,
  }) async {
    final data = await _send(
      'GET',
      '/api/mobile/v2/children/$childId/locations',
      query: {'hours': '$hours'},
    );
    return _list(data['points']);
  }

  /// «Роҳи рӯз»: хати ҳаракат ва ҷойҳое, ки фарзанд дар рӯзи [day] дар онҳо буд.
  Future<Map<String, dynamic>> dayTrail(int childId, DateTime day) => _send(
    'GET',
    '/api/mobile/v2/children/$childId/day-trail',
    query: {
      'date':
          '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
    },
  );

  /// Аз телефони фарзанд ҳамин ҳозир ҷойгиршавии навро мепурсад.
  Future<void> locateNow(int childId) async {
    await _send('POST', '/api/mobile/v2/children/$childId/locate');
  }

  /// Ҳисоботи трафик: МБ-и ҳар барнома (мобилӣ / Wi-Fi) дар [days] рӯзи охир.
  Future<Map<String, dynamic>> dataUsage(int childId, {int days = 7}) => _send(
    'GET',
    '/api/mobile/v2/children/$childId/data-usage',
    query: {'days': '$days'},
  );

  /// Телефони фарзанд трафики имрӯзаи барномаҳоро мефиристад.
  Future<void> reportDataUsage(
    int childId,
    List<Map<String, dynamic>> apps,
  ) async {
    await _send(
      'POST',
      '/api/mobile/v2/children/$childId/data-usage',
      body: {'apps': apps},
    );
  }

  /// usageHistory мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> usageHistory(
    int childId, {
    int days = 7,
  }) async {
    final data = await _send(
      'GET',
      '/api/mobile/v2/children/$childId/usage',
      query: {'days': '$days'},
    );
    return _list(data['days']);
  }

  /// Аз дастури оддӣ preview-и қоидаҳои сохториро мегирад; худкор татбиқ намекунад.
  Future<Map<String, dynamic>> previewAiRules(
    int childId,
    String instruction,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/rules/preview',
    body: {'instruction': instruction},
    timeout: const Duration(seconds: 30),
  );

  /// Хулосаи AI-и омори ҳафтаинаро мегирад.
  /// Coin-ҳои фарзанд (1 coin = 5 сомонӣ) бо нишонаҳои ҳафта — барои волид ва фарзанд.
  Future<Map<String, dynamic>> coins(int childId) =>
      _send('GET', '/api/mobile/v2/children/$childId/coins');

  /// Волид 1–5 coin мукофот медиҳад.
  Future<Map<String, dynamic>> grantCoins(int childId, int amount, {String? note}) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/coins',
    body: {'amount': amount, if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
  );

  /// Волид пули coin-ҳоро дод — тавозун кам мешавад.
  Future<Map<String, dynamic>> payoutCoins(int childId, int coins) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/coins/payout',
    body: {'coins': coins},
  );

  /// NIGOH AI-и фаъол: мушоҳидаҳои муҳими имрӯз бо саволи тайёр.
  Future<Map<String, dynamic>> aiInsights(int childId) =>
      _send('GET', '/api/mobile/v2/children/$childId/ai/insights');

  /// «Ҳафтаи фарзанд»: омори 7 рӯз ва хулосаи гарми NIGOH AI.
  Future<Map<String, dynamic>> aiWeek(int childId) => _send(
    'GET',
    '/api/mobile/v2/children/$childId/ai/week',
    timeout: const Duration(seconds: 30),
  );

  Future<Map<String, dynamic>> aiWeeklySummary(int childId) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/weekly-summary',
    timeout: const Duration(seconds: 30),
  );

  /// Аз ёвари NIGOH AI ҷавоби кӯтоҳи бехатар мегирад.
  Future<Map<String, dynamic>> aiHelp(int childId, String question) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/help',
    body: {'question': question},
    timeout: const Duration(seconds: 30),
  );

  /// Савол, ҳолати зинда ва фармони барномаро ба агенти ягонаи NIGOH мефиристад.
  ///
  /// [history] — қадамҳои охирини гуфтугӯ (`role`: `user` ё `model`, `text`), то AI контекстро донад.
  Future<Map<String, dynamic>> aiAgent(
    int childId,
    String question, {
    List<Map<String, String>> history = const [],
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/agent',
    body: {'question': question, 'history': history},
    timeout: const Duration(seconds: 75),
  );

  /// Категорияҳои барномаҳои насбшударо аз AI ҳамчун preview мегирад.
  Future<Map<String, dynamic>> previewAiCategories(int childId) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/categories/preview',
    timeout: const Duration(seconds: 30),
  );

  /// Категорияҳои санҷида ва тасдиқшудаи волидайнро нигоҳ медорад.
  Future<Map<String, dynamic>> applyAiCategories(
    int childId,
    List<Map<String, dynamic>> categories,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/ai/categories/apply',
    body: {'categories': categories},
  );

  // Қадами дохилии requestTime барои API ва session.

  /// requestTime иҷозат ё маълумоти лозимро дархост мекунад.
  Future<Map<String, dynamic>> requestTime(
    int childId,
    String packageName, {
    int minutes = 15,
    String? reason,
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/requests',
    body: {'package_name': packageName, 'minutes': minutes, 'reason': ?reason},
  );

  /// timeRequests мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> timeRequests(
    int childId, {
    bool pendingOnly = false,
  }) async {
    final data = await _send(
      'GET',
      '/api/mobile/v2/children/$childId/requests',
      query: {'status': pendingOnly ? 'pending' : 'all'},
    );
    return _list(data['requests']);
  }

  /// decideTimeRequest дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<void> decideTimeRequest(
    int childId,
    int requestId, {
    required bool approve,
    int? minutes,
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/requests/$requestId/decision',
    body: {'approve': approve, 'minutes': ?minutes},
  );

  /// giveBonus дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<void> giveBonus(int childId, String packageName, int minutes) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/apps/${Uri.encodeComponent(packageName)}/bonus',
    body: {'minutes': minutes},
  );

  // Қадами дохилии send барои API ва session.

  /// setBedtime ҳолатро тағйир дода, интерфейс ё server-ро нав мекунад.
  Future<void> setBedtime(int childId, Map<String, dynamic> bedtime) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/settings',
    body: {'bedtime': bedtime},
  );

  /// safePlaces мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> safePlaces(int childId) async => _list(
    (await _send('GET', '/api/mobile/v2/children/$childId/places'))['places'],
  );

  /// addSafePlace мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> addSafePlace(
    int childId, {
    required String name,
    required double latitude,
    required double longitude,
    int radiusMeters = 100,
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/places',
    body: {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radius_meters': radiusMeters,
    },
  );

  /// Ном, радиус ё қоидаҳои ҷойро иваз мекунад.
  Future<Map<String, dynamic>> updateSafePlace(
    int childId,
    int placeId, {
    String? name,
    int? radiusMeters,
    Map<String, PlaceAppRule>? rules,
    bool? notify,
    bool? alertChild,
    bool? vibrateChild,
  }) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/places/$placeId',
    body: {
      'name': ?name,
      'radius_meters': ?radiusMeters,
      if (rules != null ||
          notify != null ||
          alertChild != null ||
          vibrateChild != null)
        'rules': {
          'apps': {
            for (final e in (rules ?? const <String, PlaceAppRule>{}).entries)
              e.key: e.value.toJson(),
          },
          'notify': notify ?? false,
          'alert_child': alertChild ?? false,
          'vibrate_child': vibrateChild ?? false,
        },
    },
  );

  /// deleteSafePlace маълумотро ҳазф карда, ҳолати вобастаро нав мекунад.
  Future<void> deleteSafePlace(int childId, int placeId) =>
      _send('DELETE', '/api/mobile/v2/children/$childId/places/$placeId');

  Future<List<Map<String, dynamic>>> safeRoutes(int childId) async => _list(
    (await _send(
      'GET',
      '/api/mobile/v2/children/$childId/safe-routes',
    ))['routes'],
  );

  Future<Map<String, dynamic>> addSafeRoute(
    int childId, {
    required String name,
    required int startPlaceId,
    required int endPlaceId,
    required String startTime,
    required String arriveBy,
    required List<int> weekdays,
    required int corridorMeters,
  }) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/safe-routes',
    body: {
      'name': name,
      'start_place_id': startPlaceId,
      'end_place_id': endPlaceId,
      'start_time': startTime,
      'arrive_by': arriveBy,
      'weekdays': weekdays,
      'corridor_meters': corridorMeters,
    },
  );

  Future<Map<String, dynamic>> updateSafeRoute(
    int childId,
    int routeId, {
    bool? enabled,
  }) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/safe-routes/$routeId',
    body: {'enabled': ?enabled},
  );

  Future<void> deleteSafeRoute(int childId, int routeId) =>
      _send('DELETE', '/api/mobile/v2/children/$childId/safe-routes/$routeId');

  Future<void> answerSafeRouteCheckIn(
    int childId,
    int routeId,
    String status,
  ) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/safe-routes/$routeId/checkin',
    body: {'status': status},
  );

  /// Ҳолати воқеии муҳофизати телефони фарзандро ба сервер мефиристад.
  Future<void> reportProtection(int childId, Map<String, dynamic> protection) =>
      _send(
        'POST',
        '/api/mobile/v2/children/$childId/protection',
        body: protection,
      );

  /// list мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  static List<Map<String, dynamic>> _list(Object? raw) =>
      (raw as List? ?? const [])
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();

  /// setStudyMode ҳолатро тағйир дода, интерфейс ё server-ро нав мекунад.
  Future<void> setStudyMode(int childId, Map<String, dynamic> study) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/settings',
    body: {'study': study},
  );

  /// Сатҳи филтри сайтҳо ва рӯйхати сайтҳои манъшударо барои фарзанд нигоҳ медорад.
  Future<Map<String, dynamic>> setWebFilter(
    int childId,
    Map<String, dynamic> webFilter,
  ) => _send(
    'PUT',
    '/api/mobile/v2/children/$childId/settings',
    body: {'web_filter': webFilter},
  );

  /// Телефони фарзанд хабар медиҳад, ки филтр кор мекунад ё не.
  Future<void> reportWebFilterState(int childId, String state) => _send(
    'POST',
    '/api/mobile/v2/children/$childId/web-filter/state',
    body: {'state': state},
  );

  // Огоҳиномаи воридшударо дар NigohApi ба амали мувофиқ равона мекунад.

  /// events мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> events({int afterId = 0, int wait = 0}) => _send(
    'GET',
    '/api/mobile/v3/events',
    query: {'after_id': '$afterId', 'wait': '$wait'},
    timeout: Duration(seconds: wait + 15),
  );

  // Қадами дохилии callConfig барои API ва session.

  /// callConfig мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<List<Map<String, dynamic>>> callConfig() async =>
      _list((await _send('GET', '/api/mobile/v3/calls/config'))['ice_servers']);

  /// startCall раванди лозимро оғоз ва захираҳои вобастаро фаъол мекунад.
  Future<Map<String, dynamic>> startCall(int childId) async =>
      Map<String, dynamic>.from(
        (await _send(
              'POST',
              '/api/mobile/v3/calls',
              body: {'child_id': childId},
            ))['call']
            as Map,
      );

  /// callStatus мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> callStatus(int callId) async =>
      Map<String, dynamic>.from(
        (await _send('GET', '/api/mobile/v3/calls/$callId'))['call'] as Map,
      );

  /// acceptCall мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<void> acceptCall(int callId) =>
      _send('POST', '/api/mobile/v3/calls/$callId/accept');

  /// declineCall раванди фаъолро қатъ карда, захираҳои онро озод мекунад.
  Future<void> declineCall(int callId) =>
      _send('POST', '/api/mobile/v3/calls/$callId/decline');

  /// endCall раванди фаъолро қатъ карда, захираҳои онро озод мекунад.
  Future<void> endCall(int callId) =>
      _send('POST', '/api/mobile/v3/calls/$callId/end');

  /// sendSignal дархостро ба API мефиристад ва натиҷаро коркард мекунад.
  Future<void> sendSignal(int callId, String kind, String payload) => _send(
    'POST',
    '/api/mobile/v3/calls/$callId/signal',
    body: {'kind': kind, 'payload': payload},
  );

  /// callSignals мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> callSignals(
    int callId, {
    int afterId = 0,
    int wait = 0,
  }) => _send(
    'GET',
    '/api/mobile/v3/calls/$callId/signals',
    query: {'after_id': '$afterId', 'wait': '$wait'},
    timeout: Duration(seconds: wait + 15),
  );

  // Қадами дохилии send барои API ва session.

  /// version мантиқи зарурии муштарии REST-и NIGOH барои воридшавӣ, оила, қоидаҳо, chat, ҷойгиршавӣ ва зангҳоро иҷро мекунад.
  Future<Map<String, dynamic>> version(int currentVersionCode, {String? abi}) => _send(
    'GET',
    '/api/mobile/version',
    query: {
      'current_version_code': '$currentVersionCode',
      if (abi != null && abi.isNotEmpty) 'abi': abi,
    },
    auth: false,
  );

  /// Отзиви корбар дар бораи барнома (баъди санҷиши админ дар сайт нашр мешавад).
  Future<Map<String, dynamic>> submitReview({
    required int rating,
    String comment = '',
    List<String> liked = const [],
  }) => _send(
    'POST',
    '/api/mobile/review',
    body: {'rating': rating, 'comment': comment, 'liked': liked},
  );
}
