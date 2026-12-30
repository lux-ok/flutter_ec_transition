import 'package:flutter_ec_transition_demo/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'demo app navigates all tabs, scrubs presets, flips card, and pushes route',
    (tester) async {
      await tester.pumpWidget(const EcTransitionDemoApp());
      await tester.pumpAndSettle();

      // Tab 1: Playground
      expect(find.text('EcTransition'), findsOneWidget);
      final cubeChip = find.text('3D Cube (recipe)');
      await tester.ensureVisible(cubeChip);
      await tester.tap(cubeChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('oppositeEdge: true'), findsOneWidget);

      // Tab 2: Dual-Side Card
      await tester.tap(find.text('Dual-Side Card'));
      await tester.pumpAndSettle();
      expect(find.text('Front Face'), findsOneWidget);
      final showBackBtn = find.text('Show Back');
      await tester.ensureVisible(showBackBtn);
      await tester.tap(showBackBtn);
      await tester.pumpAndSettle();
      expect(find.text('Back Face'), findsOneWidget);

      // Tab 3: Widgets & Route
      await tester.tap(find.text('Widgets & Route'));
      await tester.pumpAndSettle();
      expect(find.text('Counter: 0'), findsOneWidget);
      await tester.tap(find.text('Increment'));
      await tester.pump();
      expect(find.text('Counter: 1'), findsOneWidget);

      final hideBtn = find.text('Hide Panel');
      await tester.ensureVisible(hideBtn);
      await tester.tap(hideBtn);
      await tester.pumpAndSettle();
      final showBtn = find.text('Show Panel');
      await tester.ensureVisible(showBtn);
      await tester.tap(showBtn);
      await tester.pumpAndSettle();
      expect(find.text('Counter: 1'), findsOneWidget);

      final routeBtn = find.widgetWithText(FilledButton, '3D Cube (recipe)');
      await tester.ensureVisible(routeBtn);
      await tester.tap(routeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Pop Route'), findsOneWidget);
      await tester.tap(find.text('Pop Route'));
      await tester.pumpAndSettle();
      expect(find.text('EcAnimatedTransition'), findsOneWidget);
    },
  );
}
