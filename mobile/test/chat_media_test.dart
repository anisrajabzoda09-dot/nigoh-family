import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nigoh_family_parent/features/chat/chat_media.dart';
import 'package:nigoh_family_parent/features/chat/chat_screen.dart';

import 'package:nigoh_family_parent/core/api.dart';
import 'package:nigoh_family_parent/core/session.dart';

import 'chat_features_test.dart' show msg, json, pumpChat, unmount;

/// Акс аз диск хонда мешавад (IO-и воқеӣ), бинобар ин pumpAndSettle интизор намешавад.
Future<void> pumpChatNoSettle(WidgetTester tester, MockClient client) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final session = Session(api: NigohApi(client: client, baseUrl: 'http://t'))
    ..role = 'child'
    ..api.role = 'child';
  await tester.pumpWidget(
    SessionScope(
      session: session,
      child: const MaterialApp(home: ChatScreen(childId: 7, title: 'Модар')),
    ),
  );
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 1×1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  testWidgets('renders sticker, photo and voice messages', (tester) async {
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/chat/read')) return json({'status': 'success'});
      if (req.url.path.contains('/chat/media/')) return http.Response.bytes(png, 200);
      return json({
        'messages': [
          msg(1, 'parent', '🥰', type: 'sticker'),
          msg(2, 'parent', 'media:${'a' * 32}.png', type: 'image'),
          {...msg(3, 'child', 'media:${'b' * 32}.m4a', type: 'voice'), 'duration_sec': 7},
        ],
      });
    });
    await pumpChatNoSettle(tester, client);
    expect(find.byType(ChatStickerBubble), findsOneWidget);
    expect(find.text('🥰'), findsOneWidget);
    expect(find.byType(ChatImageBubble), findsOneWidget);
    expect(find.byType(ChatVoiceBubble), findsOneWidget);
    expect(find.text('0:07'), findsOneWidget);
    expect(find.textContaining('media:'), findsNothing);
    await unmount(tester);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('sends a sticker from the + sheet', (tester) async {
    Map<String, dynamic>? sent;
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/chat/read')) return json({'status': 'success'});
      if (req.method == 'POST' && req.url.path.endsWith('/chat')) {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return json({'status': 'success', 'message': msg(9, 'child', sent!['content'] as String, type: 'sticker')});
      }
      return json({'messages': []});
    });
    await pumpChat(tester, client);
    expect(find.byKey(const ValueKey('chat-mic')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-attach')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('attach-sticker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sticker-👍')));
    await tester.pumpAndSettle();
    expect(sent?['message_type'], 'sticker');
    expect(sent?['content'], '👍');
    expect(find.byType(ChatStickerBubble), findsOneWidget);
    await tester.pump(ChatScreen.pollInterval);
    await unmount(tester);
  });
}
