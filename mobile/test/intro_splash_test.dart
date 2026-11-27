import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nigoh_family_parent/ui/intro_splash.dart';

void main() {
  testWidgets('splash shows the logo and taglines, then reveals the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: IntroSplash(enabled: true, child: Text('HOME'))),
    );
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('NIGOH Family'), findsOneWidget);
    expect(find.text('Оромии дили волидайн'), findsOneWidget);
    expect(find.text('NIGOH AI by Munis'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(IntroSplash.total);
    await tester.pump();
    expect(find.text('NIGOH Family'), findsNothing);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('tests and reduced motion skip the splash', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: IntroSplash(child: Text('HOME'))),
    );
    expect(find.text('NIGOH Family'), findsNothing);
    expect(find.text('HOME'), findsOneWidget);
  });
}
