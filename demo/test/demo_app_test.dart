import 'package:ec_transition_flutter_demo/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'demo app navigates all tabs, scrubs presets, flips card, and pushes route',
    (tester) async {
      await tester.pumpWidget(const EcTransitionDemoApp());
      await tester.pumpAndSettle();

      // Toggle light/dark mode
      final darkToggle = find.byIcon(Icons.dark_mode_rounded);
      final lightToggle = find.byIcon(Icons.light_mode_rounded);
      if (darkToggle.evaluate().isNotEmpty) {
        await tester.tap(darkToggle);
      } else {
        await tester.tap(lightToggle);
      }
      await tester.pumpAndSettle();

      // Tab 1: Playground (cube + center origin + shatter triangle)
      expect(find.text('EcTransition'), findsOneWidget);
      final cubeChip = find.text('3D Cube (recipe)');
      await tester.ensureVisible(cubeChip);
      await tester.tap(cubeChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('oppositeOrigin: true'), findsOneWidget);

      final centerOriginBtn = find.byTooltip('Alignment.center');
      await tester.ensureVisible(centerOriginBtn);
      await tester.tap(centerOriginBtn);
      await tester.pumpAndSettle();

      final shatterChip = find.text('Shatter: Triangle');
      await tester.ensureVisible(shatterChip);
      await tester.tap(shatterChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('EcTransition.shatter('), findsOneWidget);

      final shatter3dChip = find.text('Shatter 3D');
      await tester.ensureVisible(shatter3dChip);
      await tester.tap(shatter3dChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('EcTransition.shatter3d('), findsOneWidget);

      final hexChip = find.text('hexagon');
      await tester.ensureVisible(hexChip);
      await tester.tap(hexChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('shape: .hexagon'), findsOneWidget);

      final gridRevealChip = find.text('Grid Reveal');
      await tester.ensureVisible(gridRevealChip);
      await tester.tap(gridRevealChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('EcTransition.gridReveal('), findsOneWidget);

      final gridHexChip = find.text('hexagon');
      await tester.ensureVisible(gridHexChip);
      await tester.tap(gridHexChip);
      await tester.pumpAndSettle();
      expect(find.textContaining('shape: .hexagon'), findsOneWidget);

      // Tab 2: Dual-Side Card (Hover me + Custom mix & match)
      await tester.tap(find.text('Dual-Side Card'));
      await tester.pumpAndSettle();
      expect(find.text('Front Face'), findsOneWidget);
      expect(find.text('Hover me'), findsOneWidget);
      expect(
        find.textContaining('freely combining any two EcTransition effects'),
        findsOneWidget,
      );
      final customChip = find.text('Custom (Mix & Match)');
      await tester.ensureVisible(customChip);
      await tester.tap(customChip);
      await tester.pumpAndSettle();
      expect(find.text('Front exit (firstTransition)'), findsOneWidget);
      expect(find.text('Back enter (secondTransition)'), findsOneWidget);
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
      expect(find.text('EcTransitionAnimated'), findsOneWidget);
    },
  );
}
