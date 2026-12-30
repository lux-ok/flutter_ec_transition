import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_ec_transition_example/main.dart' as app;

void main() {
  testWidgets('example app toggles banner and flips card', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('EcAnimatedTransition'), findsOneWidget);
    expect(find.text('Front (tap to flip)'), findsOneWidget);

    await tester.tap(find.text('Hide Banner'));
    await tester.pumpAndSettle();
    expect(find.text('EcAnimatedTransition'), findsNothing);

    await tester.tap(find.text('Front (tap to flip)'));
    await tester.pumpAndSettle();
    expect(find.text('Back (tap to flip)'), findsOneWidget);
  });
}
