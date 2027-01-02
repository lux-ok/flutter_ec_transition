import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ec_transition_flutter/ec_transition_flutter.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _BuildCounter extends StatelessWidget {
  const _BuildCounter({required this.onBuild, required this.child});

  final VoidCallback onBuild;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return child;
  }
}

class _StatefulProbe extends StatefulWidget {
  const _StatefulProbe({required this.onInitState});

  final VoidCallback onInitState;

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  int count = 0;

  @override
  void initState() {
    super.initState();
    widget.onInitState();
    count = 42;
  }

  @override
  Widget build(BuildContext context) => Text('COUNT:$count');
}

void main() {
  const blue = Color(0xFF2196F3);
  const red = Color(0xFFF44336);
  const green = Color(0xFF4CAF50);
  const orange = Color(0xFFFF9800);
  const white = Color(0xFFFFFFFF);

  Widget wrap(Widget child) => Directionality(
    textDirection: .ltr,
    child: Align(alignment: .topLeft, child: child),
  );

  // ===========================================================================
  // Core distance / reverse animation tests
  // ===========================================================================

  testWidgets(
    'EcTransition.slide supports fractional and fixed pixel distance',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.5,
      );
      addTearDown(controller.dispose);
      final boxKey = GlobalKey();

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => const EcTransition.slide().build(
              context: context,
              animation: controller,
              origin: Alignment.centerLeft,
              child: SizedBox(key: boxKey, width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, -100.0);

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => const EcTransition.slide().build(
              context: context,
              animation: controller,
              origin: Alignment.centerLeft,
              distance: 80.0,
              child: SizedBox(key: boxKey, width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, -40.0);
    },
  );

  testWidgets(
    'EcTransition.float defaults translateFactor to 0 without distance and 1 with distance',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(controller.dispose);
      final boxKey = GlobalKey();

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => const EcTransition.float().build(
              context: context,
              animation: controller,
              origin: Alignment.centerLeft,
              child: SizedBox(key: boxKey, width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, 0.0);

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => const EcTransition.float().build(
              context: context,
              animation: controller,
              origin: Alignment.centerLeft,
              distance: 120.0,
              child: SizedBox(key: boxKey, width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, -120.0);

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.float(translateFactor: 0.0).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  distance: 120.0,
                  child: SizedBox(key: boxKey, width: 200, height: 100),
                ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, 0.0);
    },
  );

  testWidgets(
    'EcTransition.custom receives distance and ReverseAnimation shifts away with negative distance',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(controller.dispose);
      final reverse = ReverseAnimation(controller);
      final boxKey = GlobalKey();

      double? seenNullDistance = -1;
      double? seenPixelDistance;

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                EcTransition.custom((
                  context,
                  animation,
                  origin,
                  distance,
                  child,
                ) {
                  seenNullDistance = distance;
                  return child;
                }).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: const SizedBox(width: 100, height: 100),
                ),
          ),
        ),
      );
      expect(seenNullDistance, isNull);

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                EcTransition.custom((
                  context,
                  animation,
                  origin,
                  distance,
                  child,
                ) {
                  seenPixelDistance = distance;
                  return child;
                }).build(
                  context: context,
                  animation: reverse,
                  origin: Alignment.centerLeft,
                  distance: -160.0,
                  child: const SizedBox(width: 100, height: 100),
                ),
          ),
        ),
      );
      expect(seenPixelDistance, -160.0);

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => const EcTransition.slide().build(
              context: context,
              animation: reverse,
              origin: Alignment.centerLeft,
              distance: -160.0,
              child: SizedBox(key: boxKey, width: 300, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, 0.0);

      controller.value = 1.0;
      await tester.pump();
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, 160.0);
    },
  );

  // ===========================================================================
  // Performance invariants
  // ===========================================================================

  final allBuiltInTransitions = <(String, EcTransition)>[
    ('slide', const EcTransition.slide(fadeStrength: 0.5)),
    ('float', const EcTransition.float(fadeStrength: 0.5)),
    ('fade', const EcTransition.fade(minOpacity: 0.2)),
    ('stretch', const EcTransition.stretch(fadeStrength: 0.5)),
    ('perspective', const EcTransition.perspective(fadeStrength: 0.5)),
    ('rotate', const EcTransition.rotate(fadeStrength: 0.5)),
    ('wipe', const EcTransition.wipe(parallaxFactor: 0.3, fadeStrength: 0.5)),
    ('circularReveal', const EcTransition.circularReveal(fadeStrength: 0.5)),
    ('pillReveal', const EcTransition.pillReveal(fadeStrength: 0.5)),
    ('curtain', const EcTransition.curtain(fadeStrength: 0.5)),
    ('blur', const EcTransition.blur()),
    ('skew', const EcTransition.skew(fadeStrength: 0.5)),
    ('arc', const EcTransition.arc(angle: 8.0, fadeStrength: 0.5)),
    ('shatter', const EcTransition.shatter(shape: .triangle, tileSize: 36.0)),
    (
      'compose',
      const EcTransition.compose([
        EcTransition.blur(sigma: 6.0, fadeStrength: 0.0),
        EcTransition.float(
          scale: 0.9,
          anchor: Alignment.center,
          fadeStrength: 0.5,
        ),
      ]),
    ),
  ];

  testWidgets(
    'zero per-frame widget rebuilds across all built-in transitions',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in allBuiltInTransitions) {
        var buildCount = 0;
        controller.value = 0.0;

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey(name),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: _BuildCounter(
                    onBuild: () => buildCount++,
                    child: const SizedBox(width: 200, height: 100),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(buildCount, 1, reason: '$name initial build');

        for (final value in const [0.25, 0.5, 0.75, 1.0, 0.5, 0.0]) {
          controller.value = value;
          await tester.pump();
          expect(buildCount, 1, reason: '$name rebuilt child at value=$value');
        }
      }
    },
  );

  testWidgets(
    'preserves child State without GlobalKey across full animation lifecycle',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in const <(String, EcTransition)>[
        ('slide', EcTransition.slide()),
        ('fade', EcTransition.fade()),
        ('blur', EcTransition.blur()),
        ('wipe', EcTransition.wipe()),
        ('pillReveal', EcTransition.pillReveal()),
        ('circularReveal', EcTransition.circularReveal()),
      ]) {
        var initCount = 0;
        controller.value = 0.0;

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey('state_$name'),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(
                    width: 200,
                    height: 100,
                    child: _StatefulProbe(onInitState: () => initCount++),
                  ),
                ),
              ),
            ),
          ),
        );

        for (final value in const [0.5, 1.0, 0.5, 0.0, 1.0]) {
          controller.value = value;
          await tester.pump();
        }

        expect(initCount, 1, reason: '$name reparented child');
        final state = tester.state<_StatefulProbeState>(
          find.byType(_StatefulProbe),
        );
        expect(state.count, 42, reason: '$name lost child state');
      }
    },
  );

  testWidgets(
    'zero compositing and identity transform at rest (value == 1.0)',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 1.0,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in allBuiltInTransitions) {
        final boxKey = GlobalKey();
        controller.value = 1.0;

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey('rest_$name'),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(key: boxKey, width: 200, height: 100),
                ),
              ),
            ),
          ),
        );

        final childBox = tester.renderObject<RenderBox>(find.byKey(boxKey));
        RenderObject? cursor = childBox.parent;
        var checkedAny = false;
        while (cursor != null && cursor is RenderProxyBox) {
          if (cursor.runtimeType.toString().startsWith('_RenderEc')) {
            checkedAny = true;
            expect(
              // ignore: invalid_use_of_protected_member
              cursor.alwaysNeedsCompositing,
              isFalse,
              reason: '$name kept compositing enabled at rest',
            );
          }
          cursor = cursor.parent;
        }
        expect(checkedAny, isTrue, reason: '$name render object not found');
        expect(
          childBox.getTransformTo(null),
          Matrix4.identity(),
          reason: '$name transform not identity at rest',
        );
      }
    },
  );

  testWidgets(
    'active transforms enable compositing for smooth rasterization and disable it at rest',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.5,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in const <(String, EcTransition)>[
        ('slide', EcTransition.slide()),
        ('float', EcTransition.float()),
        ('perspective', EcTransition.perspective()),
        ('rotate', EcTransition.rotate()),
        ('skew', EcTransition.skew()),
        ('arc', EcTransition.arc()),
        ('stretch', EcTransition.stretch()),
        ('parallaxWipe', EcTransition.wipe(parallaxFactor: 0.35)),
      ]) {
        final boxKey = GlobalKey();
        controller.value = 0.5;

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey('active_comp_$name'),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(key: boxKey, width: 200, height: 100),
                ),
              ),
            ),
          ),
        );

        final childBox = tester.renderObject<RenderBox>(find.byKey(boxKey));
        final renderTransition = childBox.parent! as RenderProxyBox;
        expect(
          // ignore: invalid_use_of_protected_member
          renderTransition.alwaysNeedsCompositing,
          isTrue,
          reason: '$name should rasterize via composited layer while active',
        );

        controller.value = 1.0;
        await tester.pump();
        expect(
          // ignore: invalid_use_of_protected_member
          renderTransition.alwaysNeedsCompositing,
          isFalse,
          reason: '$name should disable compositing at rest',
        );
      }
    },
  );

  // ===========================================================================
  // Overshoot & multi-direction smoke tests
  // ===========================================================================

  testWidgets(
    'all transitions handle all 9 origins and overshoot values safely',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        lowerBound: -0.2,
        upperBound: 1.2,
        value: 0.0,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in allBuiltInTransitions) {
        for (final origin in const [
          Alignment.topLeft,
          Alignment.topCenter,
          Alignment.topRight,
          Alignment.centerLeft,
          Alignment.center,
          Alignment.centerRight,
          Alignment.bottomLeft,
          Alignment.bottomCenter,
          Alignment.bottomRight,
        ]) {
          await tester.pumpWidget(
            wrap(
              KeyedSubtree(
                key: ValueKey('${name}_$origin'),
                child: Builder(
                  builder: (context) => transition.build(
                    context: context,
                    animation: controller,
                    origin: origin,
                    child: const SizedBox(width: 200, height: 100),
                  ),
                ),
              ),
            ),
          );
          for (final value in const [-0.15, 0.0, 0.5, 1.0, 1.15]) {
            controller.value = value;
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: '$name ($origin) threw at value=$value',
            );
          }
        }
      }
    },
  );

  // ===========================================================================
  // Enhanced existing-constructor properties & geometry verification
  // ===========================================================================

  testWidgets('float supports custom alignment (centered zoom)', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.5,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              const EcTransition.float(
                scale: 0.5,
                anchor: Alignment.center,
              ).build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(25.0, 0.001));
  });

  testWidgets(
    'perspective supports oppositeOrigin (cube), hideBack (flip), and rotationAxis (tilt)',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.5,
      );
      addTearDown(controller.dispose);
      final cubeKey = GlobalKey();

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.perspective(
                  angle: -90.0,
                  perspective: 0.0,
                  oppositeOrigin: true,
                  translateFactor: 1.0,
                ).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(key: cubeKey, width: 200, height: 100),
                ),
          ),
        ),
      );
      expect(tester.getTopRight(find.byKey(cubeKey)).dx, closeTo(100.0, 0.001));

      var taps = 0;
      controller.value = 0.2;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.perspective(
                  angle: 180.0,
                  anchor: Alignment.center,
                  translateFactor: 0.0,
                  hideBack: true,
                ).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => taps++,
                    child: const SizedBox(
                      width: 200,
                      height: 100,
                      child: ColoredBox(color: red),
                    ),
                  ),
                ),
          ),
        ),
      );
      await tester.tapAt(const Offset(100, 50));
      expect(taps, 0);

      controller.value = 0.8;
      await tester.pump();
      await tester.tapAt(const Offset(100, 50));
      expect(taps, 1);

      final tiltKey = GlobalKey();
      controller.value = 0.5;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.perspective(
                  angle: 60.0,
                  perspective: 0.0,
                  rotationAxis: .horizontal,
                  anchor: Alignment.bottomCenter,
                  translateFactor: 0.0,
                ).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(key: tiltKey, width: 200, height: 100),
                ),
          ),
        ),
      );
      final m = tester
          .renderObject<RenderBox>(find.byKey(tiltKey))
          .getTransformTo(null);
      expect(m.storage[0], closeTo(1.0, 0.001));
      expect(m.storage[5], closeTo(math.cos(30.0 * math.pi / 180.0), 0.001));
    },
  );

  testWidgets('wipe supports parallaxFactor and resets cleanly at rest', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.5,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              const EcTransition.wipe(parallaxFactor: 0.4).build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(-40.0, 0.001));

    controller.value = 1.0;
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(boxKey)).dx, 0.0);
  });

  testWidgets(
    'stretch and blur default translateFactor to 0 without distance and 1 with distance',
    (tester) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.5,
      );
      addTearDown(controller.dispose);

      for (final (name, transition) in const <(String, EcTransition)>[
        ('stretch', EcTransition.stretch(minScale: 0.5)),
        ('blur', EcTransition.blur(sigma: 8.0, fadeStrength: 0.0)),
      ]) {
        final boxKey = GlobalKey();

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey('no_dist_$name'),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(key: boxKey, width: 200, height: 100),
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(boxKey)).dx,
          closeTo(0.0, 0.001),
          reason: '$name should not translate without distance',
        );

        await tester.pumpWidget(
          wrap(
            KeyedSubtree(
              key: ValueKey('with_dist_$name'),
              child: Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  distance: 120.0,
                  child: SizedBox(key: boxKey, width: 200, height: 100),
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getTopLeft(find.byKey(boxKey)).dx,
          closeTo(-60.0, 0.001),
          reason: '$name should translate by distance by default',
        );
      }

      final blurKey = GlobalKey();
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.blur(
                  sigma: 8.0,
                  translateFactor: 0.0,
                  fadeStrength: 0.0,
                ).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  distance: 120.0,
                  child: SizedBox(key: blurKey, width: 200, height: 100),
                ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(blurKey)).dx, closeTo(0.0, 0.001));
    },
  );

  testWidgets('arc applies parabolic perpendicular offset peaking at 0.5', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.0,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              const EcTransition.arc(
                arcOffset: 40.0,
                translateFactor: 0.0,
              ).build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(0.0, 0.001));

    controller.value = 0.5;
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(-40.0, 0.001));

    controller.value = 1.0;
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(0.0, 0.001));
  });

  testWidgets('skew peaks mid-flight and settles to identity at rest', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.5,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              const EcTransition.skew(skew: 0.3, translateFactor: 0.0).build(
                context: context,
                animation: controller,
                origin: Alignment.centerRight,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
        ),
      ),
    );
    final midTransform = tester
        .renderObject<RenderBox>(find.byKey(boxKey))
        .getTransformTo(null);
    expect(midTransform.storage[4], closeTo(math.tan(0.3), 0.001));

    controller.value = 1.0;
    await tester.pump();
    expect(
      tester.renderObject<RenderBox>(find.byKey(boxKey)).getTransformTo(null),
      Matrix4.identity(),
    );
  });

  testWidgets('stretch scales only primary axis and hides cleanly at 0.0', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.0,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();
    var taps = 0;

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => const EcTransition.stretch().build(
            context: context,
            animation: controller,
            origin: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => taps++,
              child: SizedBox(
                key: boxKey,
                width: 200,
                height: 100,
                child: const ColoredBox(color: blue),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(50, 50));
    expect(taps, 0);

    controller.value = 0.5;
    await tester.pump();
    expect(tester.getSize(find.byKey(boxKey)).width, 200.0);
    final transform = tester
        .renderObject<RenderBox>(find.byKey(boxKey))
        .getTransformTo(null);
    expect(transform.storage[0], closeTo(0.5, 0.001));
    expect(transform.storage[5], closeTo(1.0, 0.001));

    await tester.tapAt(const Offset(50, 50));
    expect(taps, 1);
  });

  testWidgets('wipe, curtain, pillReveal, and circularReveal clip hit-tests', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.5,
    );
    addTearDown(controller.dispose);

    final cases = <(String, EcTransition, Offset hit, Offset miss)>[
      (
        'wipe',
        const EcTransition.wipe(),
        const Offset(50, 50),
        const Offset(150, 50),
      ),
      (
        'curtain',
        const EcTransition.curtain(),
        const Offset(100, 50),
        const Offset(10, 50),
      ),
      (
        'pillReveal',
        const EcTransition.pillReveal(startRadius: 20, crossAxisScale: 0.5),
        const Offset(50, 50),
        const Offset(180, 50),
      ),
      (
        'circularReveal',
        const EcTransition.circularReveal(anchor: Alignment.centerLeft),
        const Offset(50, 50),
        const Offset(190, 95),
      ),
    ];

    for (final (name, transition, hitPoint, missPoint) in cases) {
      var taps = 0;
      controller.value = 0.5;
      await tester.pumpWidget(
        wrap(
          KeyedSubtree(
            key: ValueKey('clip_$name'),
            child: Builder(
              builder: (context) => transition.build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => taps++,
                  child: const SizedBox(
                    width: 200,
                    height: 100,
                    child: ColoredBox(color: green),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tapAt(missPoint);
      expect(taps, 0, reason: '$name should block clipped hit-test');
      await tester.tapAt(hitPoint);
      expect(taps, 1, reason: '$name should allow visible hit-test');

      controller.value = 1.0;
      await tester.pump();
      await tester.tapAt(missPoint);
      expect(taps, 2, reason: '$name should allow full hit-test at rest');
    }
  });

  testWidgets('compose chains transitions and empty compose reports isNone', (
    tester,
  ) async {
    expect(const EcTransition.compose([]).isNone, isTrue);
    expect(const EcTransition.compose([EcTransition.none()]).isNone, isTrue);
    expect(const EcTransition.compose([EcTransition.fade()]).isNone, isFalse);

    final controller = AnimationController(
      vsync: const TestVSync(),
      value: 0.5,
    );
    addTearDown(controller.dispose);
    final boxKey = GlobalKey();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) =>
              const EcTransition.compose([
                EcTransition.slide(translateFactor: 1.0),
                EcTransition.none(),
                EcTransition.float(
                  scale: 0.5,
                  anchor: Alignment.center,
                  fadeStrength: 0.0,
                ),
              ]).build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(-75.0, 0.001));
  });

  // ===========================================================================
  // Equality & assertions
  // ===========================================================================

  test('value equality and hashCode hold for all transition variants', () {
    Widget customBuilder(
      BuildContext context,
      Animation<double> animation,
      AlignmentGeometry origin,
      double? distance,
      Widget child,
    ) => child;

    final pairs = <(EcTransition, EcTransition, EcTransition)>[
      (
        const EcTransition.none(),
        const EcTransition.none(),
        const EcTransition.fade(),
      ),
      (
        EcTransition.custom(customBuilder),
        EcTransition.custom(customBuilder),
        const EcTransition.none(),
      ),
      (
        const EcTransition.compose([EcTransition.fade(), EcTransition.wipe()]),
        const EcTransition.compose([EcTransition.fade(), EcTransition.wipe()]),
        const EcTransition.compose([EcTransition.wipe(), EcTransition.fade()]),
      ),
      (
        const EcTransition.slide(translateFactor: 0.5, fadeStrength: 0.2),
        const EcTransition.slide(translateFactor: 0.5, fadeStrength: 0.2),
        const EcTransition.slide(translateFactor: 0.8, fadeStrength: 0.2),
      ),
      (
        const EcTransition.float(scale: 0.8, anchor: Alignment.center),
        const EcTransition.float(scale: 0.8, anchor: Alignment.center),
        const EcTransition.float(scale: 0.8, anchor: Alignment.topLeft),
      ),
      (
        const EcTransition.fade(minOpacity: 0.1),
        const EcTransition.fade(minOpacity: 0.1),
        const EcTransition.fade(minOpacity: 0.3),
      ),
      (
        const EcTransition.stretch(minScale: 0.2, translateFactor: 0.5),
        const EcTransition.stretch(minScale: 0.2, translateFactor: 0.5),
        const EcTransition.stretch(minScale: 0.2, translateFactor: 1.0),
      ),
      (
        const EcTransition.perspective(
          angle: 20,
          oppositeOrigin: true,
          rotationAxis: .horizontal,
          hideBack: true,
        ),
        const EcTransition.perspective(
          angle: 20,
          oppositeOrigin: true,
          rotationAxis: .horizontal,
          hideBack: true,
        ),
        const EcTransition.perspective(
          angle: 20,
          oppositeOrigin: false,
          rotationAxis: .horizontal,
          hideBack: true,
        ),
      ),
      (
        const EcTransition.rotate(angle: 8),
        const EcTransition.rotate(angle: 8),
        const EcTransition.rotate(angle: 12),
      ),
      (
        const EcTransition.wipe(parallaxFactor: 0.3, fadeStrength: 0.4),
        const EcTransition.wipe(parallaxFactor: 0.3, fadeStrength: 0.4),
        const EcTransition.wipe(parallaxFactor: 0.6, fadeStrength: 0.4),
      ),
      (
        const EcTransition.circularReveal(minRadius: 10),
        const EcTransition.circularReveal(minRadius: 10),
        const EcTransition.circularReveal(minRadius: 20),
      ),
      (
        const EcTransition.pillReveal(startRadius: 32, crossAxisScale: 0.5),
        const EcTransition.pillReveal(startRadius: 32, crossAxisScale: 0.5),
        const EcTransition.pillReveal(startRadius: 64, crossAxisScale: 0.5),
      ),
      (
        const EcTransition.curtain(axis: .horizontal),
        const EcTransition.curtain(axis: .horizontal),
        const EcTransition.curtain(axis: .vertical),
      ),
      (
        const EcTransition.blur(
          sigma: 8,
          translateFactor: 0.5,
          tileMode: ui.TileMode.clamp,
        ),
        const EcTransition.blur(
          sigma: 8,
          translateFactor: 0.5,
          tileMode: ui.TileMode.clamp,
        ),
        const EcTransition.blur(
          sigma: 8,
          translateFactor: 1.0,
          tileMode: ui.TileMode.clamp,
        ),
      ),
      (
        const EcTransition.skew(skew: 0.2),
        const EcTransition.skew(skew: 0.2),
        const EcTransition.skew(skew: 0.4),
      ),
      (
        const EcTransition.arc(arcOffset: 24, angle: 6),
        const EcTransition.arc(arcOffset: 24, angle: 6),
        const EcTransition.arc(arcOffset: 48, angle: 6),
      ),
    ];

    for (final (a, b, c) in pairs) {
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    }
  });

  test('constructor assertions reject out-of-range parameters', () {
    expect(() => EcTransition.slide(fadeStrength: 1.5), throwsAssertionError);
    expect(() => EcTransition.fade(minOpacity: -0.1), throwsAssertionError);
    expect(() => EcTransition.blur(sigma: -1.0), throwsAssertionError);
    expect(
      () => EcTransition.circularReveal(minRadius: -1.0),
      throwsAssertionError,
    );
    expect(() => EcTransition.stretch(minScale: -0.2), throwsAssertionError);
    expect(
      () => EcTransition.pillReveal(crossAxisScale: 1.5),
      throwsAssertionError,
    );
    expect(
      () => EcTransition.pillReveal(startRadius: -1.0),
      throwsAssertionError,
    );
  });

  // ===========================================================================
  // Shell widgets & route
  // ===========================================================================

  group('EcTransitionAnimated', () {
    testWidgets(
      'animates visible toggle with zero per-frame child rebuilds and unmounts when maintainState is false',
      (tester) async {
        var buildCount = 0;
        var endCalls = 0;
        final visible = ValueNotifier<bool>(false);
        addTearDown(visible.dispose);

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: ValueListenableBuilder<bool>(
              valueListenable: visible,
              builder: (context, isVisible, child) => EcTransitionAnimated(
                visible: isVisible,
                transition: const EcTransition.slide(fadeStrength: 0.5),
                duration: const Duration(milliseconds: 200),
                onEnd: () => endCalls++,
                child: child!,
              ),
              child: _BuildCounter(
                onBuild: () => buildCount++,
                child: const SizedBox(
                  width: 120,
                  height: 60,
                  child: Text('PANEL'),
                ),
              ),
            ),
          ),
        );

        expect(find.text('PANEL'), findsNothing);
        expect(buildCount, 0);

        visible.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('PANEL'), findsOneWidget);
        expect(buildCount, 1);

        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
        expect(buildCount, 1);

        await tester.pumpAndSettle();
        expect(buildCount, 1);
        expect(endCalls, 1);

        visible.value = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(buildCount, 1);

        await tester.pumpAndSettle();
        expect(find.text('PANEL'), findsNothing);
        expect(endCalls, 2);
      },
    );

    testWidgets(
      'maintainState preserves child State and blocks taps while hidden',
      (tester) async {
        var initCount = 0;
        var taps = 0;
        final visible = ValueNotifier<bool>(true);
        addTearDown(visible.dispose);

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Align(
              alignment: .topLeft,
              child: ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (context, isVisible, child) => EcTransitionAnimated(
                  visible: isVisible,
                  transition: const EcTransition.fade(),
                  duration: const Duration(milliseconds: 100),
                  maintainState: true,
                  child: child!,
                ),
                child: GestureDetector(
                  onTap: () => taps++,
                  child: SizedBox(
                    width: 120,
                    height: 60,
                    child: _StatefulProbe(onInitState: () => initCount++),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tapAt(const Offset(40, 30));
        expect(taps, 1);
        expect(initCount, 1);

        visible.value = false;
        await tester.pump();
        await tester.tapAt(const Offset(40, 30));
        expect(taps, 1);
        await tester.pumpAndSettle();

        expect(initCount, 1);
        final state = tester.state<_StatefulProbeState>(
          find.byType(_StatefulProbe, skipOffstage: false),
        );
        expect(state.count, 42);
      },
    );

    testWidgets('animateOnInit animates from 0 to 1 on mount', (tester) async {
      final boxKey = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Align(
            alignment: .topLeft,
            child: EcTransitionAnimated(
              visible: true,
              animateOnInit: true,
              curve: Curves.linear,
              duration: const Duration(milliseconds: 200),
              transition: const EcTransition.slide(),
              origin: Alignment.centerLeft,
              child: SizedBox(key: boxKey, width: 200, height: 100),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(-200.0, 0.01));

      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(-100.0, 0.01));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(0.0, 0.01));
    });
  });

  group('EcTransitionCrossFade', () {
    testWidgets(
      '3D flip card switches seamlessly with zero per-frame rebuilds and isolates pointer events',
      (tester) async {
        var frontBuilds = 0;
        var backBuilds = 0;
        var frontInit = 0;
        var backInit = 0;
        var frontTaps = 0;
        var backTaps = 0;
        var endCalls = 0;
        final showSecond = ValueNotifier<bool>(false);
        addTearDown(showSecond.dispose);

        const flip = EcTransition.perspective(
          angle: 180.0,
          anchor: Alignment.center,
          translateFactor: 0.0,
          hideBack: true,
        );

        final frontCard = _BuildCounter(
          onBuild: () => frontBuilds++,
          child: GestureDetector(
            onTap: () => frontTaps++,
            child: ColoredBox(
              color: blue,
              child: Center(
                child: _StatefulProbe(onInitState: () => frontInit++),
              ),
            ),
          ),
        );
        final backCard = _BuildCounter(
          onBuild: () => backBuilds++,
          child: GestureDetector(
            onTap: () => backTaps++,
            child: ColoredBox(
              color: orange,
              child: Center(
                child: _StatefulProbe(onInitState: () => backInit++),
              ),
            ),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: Center(
              child: SizedBox(
                width: 200,
                height: 120,
                child: ValueListenableBuilder<bool>(
                  valueListenable: showSecond,
                  builder: (context, second, _) => EcTransitionCrossFade(
                    showSecond: second,
                    firstTransition: flip,
                    origin: Alignment.centerLeft,
                    oppositeOrigin: true,
                    duration: const Duration(milliseconds: 200),
                    onEnd: () => endCalls++,
                    firstChild: frontCard,
                    secondChild: backCard,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(frontInit, 1);
        expect(backInit, 1);
        expect(frontBuilds, 1);
        expect(backBuilds, 1);

        await tester.tapAt(
          tester.getCenter(find.byType(EcTransitionCrossFade)),
        );
        expect(frontTaps, 1);
        expect(backTaps, 0);

        showSecond.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pumpAndSettle();

        expect(frontInit, 1);
        expect(backInit, 1);
        expect(frontBuilds, 1);
        expect(backBuilds, 1);
        expect(endCalls, 1);

        await tester.tapAt(
          tester.getCenter(find.byType(EcTransitionCrossFade)),
        );
        expect(frontTaps, 1);
        expect(backTaps, 1);
      },
    );

    testWidgets(
      'supports distinct transitions and unmounts inactive child when maintainState is false',
      (tester) async {
        final showSecond = ValueNotifier<bool>(false);
        addTearDown(showSecond.dispose);

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: ValueListenableBuilder<bool>(
              valueListenable: showSecond,
              builder: (context, second, _) => EcTransitionCrossFade(
                showSecond: second,
                firstTransition: const EcTransition.blur(sigma: 8.0),
                secondTransition: const EcTransition.wipe(),
                maintainState: false,
                duration: const Duration(milliseconds: 120),
                firstChild: const Text('FRONT'),
                secondChild: const Text('BACK'),
              ),
            ),
          ),
        );

        expect(find.text('FRONT'), findsOneWidget);
        expect(find.text('BACK'), findsNothing);

        showSecond.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.text('FRONT'), findsOneWidget);
        expect(find.text('BACK'), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.text('FRONT'), findsNothing);
        expect(find.text('BACK'), findsOneWidget);
      },
    );
  });

  group('EcTransitionPageRoute', () {
    testWidgets(
      'pushes and pops with primary and secondary transitions without rebuilding route child',
      (tester) async {
        var page1Builds = 0;
        var page2Builds = 0;
        final page1Key = GlobalKey();
        final page2Key = GlobalKey();
        final navKey = GlobalKey<NavigatorState>();

        await tester.pumpWidget(
          WidgetsApp(
            color: white,
            navigatorKey: navKey,
            onGenerateRoute: (_) => EcTransitionPageRoute<void>(
              transition: const EcTransition.slide(),
              secondaryTransition: const EcTransition.slide(
                translateFactor: 0.3,
              ),
              origin: Alignment.centerRight,
              curve: Curves.linear,
              transitionDuration: const Duration(milliseconds: 200),
              builder: (_) => _BuildCounter(
                onBuild: () => page1Builds++,
                child: SizedBox.expand(
                  key: page1Key,
                  child: const Text('PAGE_1'),
                ),
              ),
            ),
          ),
        );

        expect(page1Builds, 1);
        expect(tester.getTopLeft(find.byKey(page1Key)).dx, 0.0);

        navKey.currentState!.push(
          EcTransitionPageRoute<void>(
            transition: const EcTransition.slide(),
            origin: Alignment.centerRight,
            curve: Curves.linear,
            transitionDuration: const Duration(milliseconds: 200),
            builder: (_) => _BuildCounter(
              onBuild: () => page2Builds++,
              child: SizedBox.expand(
                key: page2Key,
                child: const Text('PAGE_2'),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getTopLeft(find.byKey(page1Key)).dx,
          closeTo(-120.0, 1.0),
        );
        expect(tester.getTopLeft(find.byKey(page2Key)).dx, closeTo(400.0, 1.0));
        expect(page1Builds, 1);
        expect(page2Builds, 1);

        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byKey(page2Key)).dx, closeTo(0.0, 0.1));
        expect(page1Builds, 1);
        expect(page2Builds, 1);

        navKey.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(page1Builds, 1);
        expect(page2Builds, 1);

        await tester.pumpAndSettle();
        expect(find.byKey(page2Key), findsNothing);
        expect(tester.getTopLeft(find.byKey(page1Key)).dx, closeTo(0.0, 0.1));
      },
    );
  });

  group('EcTransitionPage', () {
    testWidgets(
      'creates EcTransitionPageRoute for Navigator 2.0 pages with zero per-frame rebuilds',
      (tester) async {
        var page1Builds = 0;
        var page2Builds = 0;
        final page1Key = GlobalKey();
        final page2Key = GlobalKey();
        final showSecond = ValueNotifier<bool>(false);
        addTearDown(showSecond.dispose);

        final page1 = EcTransitionPage<void>(
          key: const ValueKey('page1'),
          name: '/page1',
          transition: const EcTransition.slide(),
          secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
          origin: Alignment.centerRight,
          curve: Curves.linear,
          transitionDuration: const Duration(milliseconds: 200),
          child: _BuildCounter(
            onBuild: () => page1Builds++,
            child: SizedBox.expand(key: page1Key, child: const Text('PAGE_1')),
          ),
        );

        final page2 = EcTransitionPage<void>(
          key: const ValueKey('page2'),
          name: '/page2',
          transition: const EcTransition.slide(),
          origin: Alignment.centerRight,
          curve: Curves.linear,
          transitionDuration: const Duration(milliseconds: 200),
          child: _BuildCounter(
            onBuild: () => page2Builds++,
            child: SizedBox.expand(key: page2Key, child: const Text('PAGE_2')),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: .ltr,
            child: ValueListenableBuilder<bool>(
              valueListenable: showSecond,
              builder: (context, second, _) => Navigator(
                pages: [page1, if (second) page2],
                onDidRemovePage: (_) {},
              ),
            ),
          ),
        );

        expect(page1Builds, 1);
        expect(find.byKey(page2Key), findsNothing);

        final route1 = ModalRoute.of(page1Key.currentContext!);
        expect(route1, isA<EcTransitionPageRoute<void>>());
        expect(route1!.settings, same(page1));

        showSecond.value = true;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getTopLeft(find.byKey(page1Key)).dx,
          closeTo(-120.0, 1.0),
        );
        expect(tester.getTopLeft(find.byKey(page2Key)).dx, closeTo(400.0, 1.0));
        expect(page1Builds, 1);
        expect(page2Builds, 1);

        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byKey(page2Key)).dx, closeTo(0.0, 0.1));

        showSecond.value = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(page1Builds, 1);
        expect(page2Builds, 1);

        await tester.pumpAndSettle();
        expect(find.byKey(page2Key), findsNothing);
        expect(tester.getTopLeft(find.byKey(page1Key)).dx, closeTo(0.0, 0.1));
      },
    );
  });

  group('clipOverflow and pillReveal endRadius', () {
    testWidgets(
      'wipe, curtain, pillReveal, and circularReveal expand clip bounds with clipOverflow',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);

        final transitions = <EcTransition>[
          const EcTransition.wipe(clipOverflow: 24.0),
          const EcTransition.wipe(parallaxFactor: 0.3, clipOverflow: 24.0),
          const EcTransition.curtain(clipOverflow: 24.0),
          const EcTransition.pillReveal(
            startRadius: 48.0,
            endRadius: 20.0,
            clipOverflow: 24.0,
          ),
          const EcTransition.circularReveal(clipOverflow: 24.0),
        ];

        for (final transition in transitions) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: const SizedBox(width: 200, height: 100),
                ),
              ),
            ),
          );
          for (final v in [0.0, 0.5, 1.0, 1.15, -0.15]) {
            controller.value = v;
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
        }

        // Verify value equality includes clipOverflow and endRadius.
        expect(
          const EcTransition.wipe(clipOverflow: 16.0),
          const EcTransition.wipe(clipOverflow: 16.0),
        );
        expect(
          const EcTransition.wipe(clipOverflow: 16.0),
          isNot(const EcTransition.wipe(clipOverflow: 0.0)),
        );
        expect(
          const EcTransition.pillReveal(endRadius: 20.0, clipOverflow: 16.0),
          isNot(
            const EcTransition.pillReveal(endRadius: 0.0, clipOverflow: 16.0),
          ),
        );
        expect(
          const EcTransition.curtain(clipOverflow: 12.0),
          isNot(const EcTransition.curtain(clipOverflow: 0.0)),
        );
        expect(
          const EcTransition.circularReveal(clipOverflow: 12.0),
          isNot(const EcTransition.circularReveal(clipOverflow: 0.0)),
        );

        // Verify assertions reject negative values.
        expect(
          () => EcTransition.wipe(clipOverflow: -1.0),
          throwsAssertionError,
        );
        expect(
          () => EcTransition.curtain(clipOverflow: -1.0),
          throwsAssertionError,
        );
        expect(
          () => EcTransition.circularReveal(clipOverflow: -1.0),
          throwsAssertionError,
        );
        expect(
          () => EcTransition.pillReveal(endRadius: -1.0),
          throwsAssertionError,
        );
        expect(
          () => EcTransition.pillReveal(clipOverflow: -1.0),
          throwsAssertionError,
        );
      },
    );

    testWidgets(
      'wipe and curtain clipOverflow allow hit-tests inside overflow margin',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 1.0,
        );
        addTearDown(controller.dispose);
        final key = GlobalKey();

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) =>
                  const EcTransition.wipe(clipOverflow: 20.0).build(
                    context: context,
                    animation: controller,
                    origin: Alignment.centerLeft,
                    child: SizedBox(
                      key: key,
                      width: 100,
                      height: 60,
                      child: const ColoredBox(color: blue),
                    ),
                  ),
            ),
          ),
        );

        // At value 0.5 with overflow 20 on width 100 -> totalW = 140, left = -20
        // clipRect spans x in [-20, 50], y in [-20, 80].
        controller.value = 0.5;
        await tester.pump();
        expect(tester.takeException(), isNull);
        final renderProxy = tester.renderObject<RenderProxyBox>(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_EcClipRectTransitionWidget',
          ),
        );
        final hitResult = BoxHitTestResult();
        expect(
          renderProxy.hitTest(hitResult, position: const Offset(40, 30)),
          isTrue,
        );
        expect(
          renderProxy.hitTest(hitResult, position: const Offset(60, 30)),
          isFalse,
        );
      },
    );
  });

  group('EcTransition.shatter', () {
    testWidgets(
      'all shapes render with zero rebuilds, State preservation, and zero compositing',
      (tester) async {
        for (final shape in EcShatterShape.values) {
          var builds = 0;
          var inits = 0;
          final controller = AnimationController(
            vsync: const TestVSync(),
            value: 1.0,
          );
          addTearDown(controller.dispose);

          final transition = EcTransition.shatter(
            shape: shape,
            tileSize: 36.0,
            scatter: 100.0,
            minScale: 0.2,
            maxScale: 1.4,
            seed: 7,
          );

          await tester.pumpWidget(
            wrap(
              KeyedSubtree(
                key: ValueKey(shape),
                child: Builder(
                  builder: (context) => transition.build(
                    context: context,
                    animation: controller,
                    origin: Alignment.centerLeft,
                    child: _BuildCounter(
                      onBuild: () => builds++,
                      child: SizedBox(
                        width: 180,
                        height: 120,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(color: blue),
                          child: _StatefulProbe(onInitState: () => inits++),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

          final renderObj = tester.renderObject<RenderProxyBox>(
            find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_EcShatterTransitionWidget',
            ),
          );

          expect(builds, 1);
          expect(inits, 1);
          // ignore: invalid_use_of_protected_member
          expect(renderObj.alwaysNeedsCompositing, isFalse);

          for (final dir in const [
            Alignment.topLeft,
            Alignment.topCenter,
            Alignment.topRight,
            Alignment.centerLeft,
            Alignment.center,
            Alignment.centerRight,
            Alignment.bottomLeft,
            Alignment.bottomCenter,
            Alignment.bottomRight,
          ]) {
            await tester.pumpWidget(
              wrap(
                KeyedSubtree(
                  key: ValueKey(shape),
                  child: Builder(
                    builder: (context) => transition.build(
                      context: context,
                      animation: controller,
                      origin: dir,
                      child: _BuildCounter(
                        onBuild: () => builds++,
                        child: SizedBox(
                          width: 180,
                          height: 120,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(color: green),
                            child: _StatefulProbe(onInitState: () => inits++),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            for (final v in [0.9, 0.5, 0.1, 0.0, -0.15, 0.6, 1.0, 1.15]) {
              controller.value = v;
              await tester.pump();
              // ignore: invalid_use_of_protected_member
              expect(renderObj.alwaysNeedsCompositing, isFalse);
            }
          }

          expect(inits, 1);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('shatter blocks hit-testing at 0.0 and allows at rest', (
      tester,
    ) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(controller.dispose);
      var taps = 0;

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) =>
                const EcTransition.shatter(shape: .triangle).build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => taps++,
                    child: const SizedBox(
                      width: 120,
                      height: 80,
                      child: ColoredBox(color: red),
                    ),
                  ),
                ),
          ),
        ),
      );

      await tester.tapAt(const Offset(40, 40));
      expect(taps, 0);

      controller.value = 1.0;
      await tester.pump();
      await tester.tapAt(const Offset(40, 40));
      expect(taps, 1);
    });

    testWidgets('shatter works with EcTransitionCrossFade and PageRoute', (
      tester,
    ) async {
      final showSecond = ValueNotifier<bool>(false);
      addTearDown(showSecond.dispose);

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: ValueListenableBuilder<bool>(
            valueListenable: showSecond,
            builder: (context, second, _) => EcTransitionCrossFade(
              showSecond: second,
              firstTransition: const EcTransition.shatter(
                shape: .triangle,
                tileSize: 32.0,
              ),
              secondTransition: const EcTransition.fade(),
              duration: const Duration(milliseconds: 120),
              firstChild: const SizedBox(
                width: 160,
                height: 100,
                child: ColoredBox(color: blue, child: Text('SIDE_A')),
              ),
              secondChild: const SizedBox(
                width: 160,
                height: 100,
                child: ColoredBox(color: orange, child: Text('SIDE_B')),
              ),
            ),
          ),
        ),
      );

      showSecond.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(find.text('SIDE_B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('shatter value equality, hashCode, and assertions', () {
      const a = EcTransition.shatter(
        shape: .shard,
        tileSize: 32.0,
        scatter: 140.0,
        minScale: 0.1,
        maxScale: 1.5,
        seed: 42,
      );
      const b = EcTransition.shatter(
        shape: .shard,
        tileSize: 32.0,
        scatter: 140.0,
        minScale: 0.1,
        maxScale: 1.5,
        seed: 42,
      );
      const c = EcTransition.shatter(shape: .triangle, seed: 42);
      const d = EcTransition.shatter(
        shape: .shard,
        tileSize: 32.0,
        scatter: 140.0,
        minScale: 0.1,
        maxScale: 1.5,
        scrimColor: Color(0x33000000),
        seed: 42,
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a, isNot(equals(d)));

      expect(() => EcTransition.shatter(tileSize: 0.0), throwsAssertionError);
      expect(() => EcTransition.shatter(scatter: -1.0), throwsAssertionError);
      expect(() => EcTransition.shatter(minScale: -0.1), throwsAssertionError);
      expect(
        () => EcTransition.shatter(minScale: 1.2, maxScale: 0.8),
        throwsAssertionError,
      );
      expect(() => EcTransition.shatter(stagger: 0.9), throwsAssertionError);
      expect(
        () => EcTransition.shatter(fadeStrength: 1.5),
        throwsAssertionError,
      );
      expect(
        () => EcTransition.shatter(clipOverflow: -1.0),
        throwsAssertionError,
      );
    });

    testWidgets(
      'shatter scrimColor renders cleanly across active and resting states',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) =>
                  const EcTransition.shatter(
                    shape: .triangle,
                    tileSize: 32.0,
                    scrimColor: Color(0x33000000),
                  ).build(
                    context: context,
                    animation: controller,
                    origin: Alignment.centerLeft,
                    child: const SizedBox(
                      width: 160,
                      height: 100,
                      child: ColoredBox(color: white),
                    ),
                  ),
            ),
          ),
        );

        for (final v in [0.0, 0.25, 0.5, 0.75, 1.0]) {
          controller.value = v;
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('EcTransitionSwitcher', () {
    testWidgets(
      'switches on transitionKey, ignores same-key updates, and falls back to child.key/runtimeType',
      (tester) async {
        var ends = 0;
        final config = ValueNotifier<_SwitcherCase>(
          const _SwitcherCase(
            transitionKey: '/home',
            child: Text('HOME'),
            duration: Duration(milliseconds: 100),
          ),
        );
        addTearDown(config.dispose);

        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<_SwitcherCase>(
              valueListenable: config,
              builder: (_, c, _) => EcTransitionSwitcher(
                transitionKey: c.transitionKey,
                transition: c.transition,
                secondaryTransition: c.secondaryTransition,
                origin: c.origin,
                oppositeSecondaryOrigin: c.oppositeSecondaryOrigin,
                reverse: c.reverse,
                duration: c.duration,
                reverseDuration: c.reverseDuration,
                curve: c.curve,
                reverseCurve: c.reverseCurve,
                onEnd: () => ends++,
                child: c.child,
              ),
            ),
          ),
        );

        expect(find.text('HOME'), findsOneWidget);
        expect(ends, 0);

        // Same transitionKey updates in place without re-animating or firing onEnd.
        config.value = const _SwitcherCase(
          transitionKey: '/home',
          child: Text('HOME_UPDATED'),
          duration: Duration(milliseconds: 100),
        );
        await tester.pump();
        expect(find.text('HOME'), findsNothing);
        expect(find.text('HOME_UPDATED'), findsOneWidget);
        expect(ends, 0);

        // New transitionKey triggers switch.
        config.value = const _SwitcherCase(
          transitionKey: '/detail',
          child: Text('DETAIL'),
          duration: Duration(milliseconds: 100),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('HOME_UPDATED'), findsOneWidget);
        expect(find.text('DETAIL'), findsOneWidget);
        expect(ends, 0);

        await tester.pumpAndSettle();
        expect(find.text('HOME_UPDATED'), findsNothing);
        expect(find.text('DETAIL'), findsOneWidget);
        expect(ends, 1);

        // Null transitionKey fallback: same type + key -> no transition.
        var fallbackEnds = 0;
        final fallbackChild = ValueNotifier<Widget>(
          const Text('K1_A', key: ValueKey('k1')),
        );
        addTearDown(fallbackChild.dispose);

        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<Widget>(
              valueListenable: fallbackChild,
              builder: (_, child, _) => EcTransitionSwitcher(
                duration: const Duration(milliseconds: 80),
                onEnd: () => fallbackEnds++,
                child: child,
              ),
            ),
          ),
        );

        fallbackChild.value = const Text('K1_B', key: ValueKey('k1'));
        await tester.pump();
        expect(find.text('K1_A'), findsNothing);
        expect(find.text('K1_B'), findsOneWidget);
        expect(fallbackEnds, 0);

        // Different key -> switches.
        fallbackChild.value = const Text('K2', key: ValueKey('k2'));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('K2'), findsOneWidget);
        expect(fallbackEnds, 1);

        // Same key, different runtimeType -> switches.
        fallbackChild.value = const SizedBox(
          key: ValueKey('k2'),
          child: Text('TYPE_CHANGE'),
        );
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('TYPE_CHANGE'), findsOneWidget);
        expect(fallbackEnds, 2);
      },
    );

    testWidgets(
      'forward switch preserves z-order, secondaryTransition, zero rebuilds, pointer isolation, and zero resting compositing',
      (tester) async {
        var aBuilds = 0;
        var bBuilds = 0;
        var aTaps = 0;
        var bTaps = 0;
        var ends = 0;
        final aKey = GlobalKey();
        final bKey = GlobalKey();

        final childA = _BuildCounter(
          onBuild: () => aBuilds++,
          child: GestureDetector(
            key: aKey,
            behavior: .opaque,
            onTap: () => aTaps++,
            child: const SizedBox(width: 200, height: 100, child: Text('A')),
          ),
        );
        final childB = _BuildCounter(
          onBuild: () => bBuilds++,
          child: GestureDetector(
            key: bKey,
            behavior: .opaque,
            onTap: () => bTaps++,
            child: const SizedBox(width: 200, height: 100, child: Text('B')),
          ),
        );

        final current = ValueNotifier<String>('a');
        addTearDown(current.dispose);

        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<String>(
              valueListenable: current,
              builder: (_, key, _) => EcTransitionSwitcher(
                transitionKey: key,
                transition: const EcTransition.slide(),
                secondaryTransition: const EcTransition.slide(
                  translateFactor: 0.3,
                ),
                origin: Alignment.centerRight,
                curve: Curves.linear,
                duration: const Duration(milliseconds: 200),
                onEnd: () => ends++,
                child: key == 'a' ? childA : childB,
              ),
            ),
          ),
        );
        expect(aBuilds, 1);

        current.value = 'b';
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Forward z-order: [outgoing(A), current(B)]
        final stack = tester.widget<Stack>(find.byType(Stack));
        expect(stack.children.length, 2);
        expect(tester.getTopLeft(find.byKey(aKey)).dx, closeTo(-30.0, 0.5));
        expect(tester.getTopLeft(find.byKey(bKey)).dx, closeTo(100.0, 0.5));
        expect(aBuilds, 1);
        expect(bBuilds, 1);
        expect(ends, 0);

        // Tap hits current B, never outgoing A.
        await tester.tapAt(const Offset(150, 50));
        expect(aTaps, 0);
        expect(bTaps, 1);

        await tester.pumpAndSettle();
        expect(find.byKey(aKey), findsNothing);
        expect(tester.getTopLeft(find.byKey(bKey)).dx, closeTo(0.0, 0.1));
        expect(ends, 1);
        expect(bBuilds, 1);

        // Verify zero resting compositing between child B and RenderStack.
        final stackRo = tester.renderObject(find.byType(Stack));
        RenderObject? node = tester.renderObject(find.byKey(bKey));
        while (node != null && node != stackRo) {
          expect(
            // ignore: invalid_use_of_protected_member
            node.alwaysNeedsCompositing,
            isFalse,
            reason: '${node.runtimeType} should not force compositing at rest',
          );
          node = node.parent;
        }
      },
    );

    testWidgets(
      'secondaryTransition supports null fallback, none, and oppositeSecondaryOrigin=false',
      (tester) async {
        final aKey = GlobalKey();
        final bKey = GlobalKey();
        final config = ValueNotifier<_SwitcherCase>(
          _SwitcherCase(
            transitionKey: '1',
            transition: const EcTransition.slide(),
            origin: Alignment.centerRight,
            curve: Curves.linear,
            duration: const Duration(milliseconds: 200),
            child: SizedBox(key: aKey, width: 200, height: 100),
          ),
        );
        addTearDown(config.dispose);

        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<_SwitcherCase>(
              valueListenable: config,
              builder: (_, c, _) => EcTransitionSwitcher(
                transitionKey: c.transitionKey,
                transition: c.transition,
                secondaryTransition: c.secondaryTransition,
                origin: c.origin,
                oppositeSecondaryOrigin: c.oppositeSecondaryOrigin,
                curve: c.curve,
                duration: c.duration,
                child: c.child,
              ),
            ),
          ),
        );

        // null fallback mirrors slide with flipped direction.
        config.value = _SwitcherCase(
          transitionKey: '2',
          transition: const EcTransition.slide(),
          origin: Alignment.centerRight,
          curve: Curves.linear,
          duration: const Duration(milliseconds: 200),
          child: SizedBox(key: bKey, width: 200, height: 100),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getTopLeft(find.byKey(aKey)).dx, closeTo(-100.0, 0.5));
        expect(tester.getTopLeft(find.byKey(bKey)).dx, closeTo(100.0, 0.5));
        await tester.pumpAndSettle();

        // EcTransition.none() keeps outgoing stationary.
        final cKey = GlobalKey();
        config.value = _SwitcherCase(
          transitionKey: '3',
          transition: const EcTransition.slide(),
          secondaryTransition: const EcTransition.none(),
          origin: Alignment.centerRight,
          curve: Curves.linear,
          duration: const Duration(milliseconds: 200),
          child: SizedBox(key: cKey, width: 200, height: 100),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getTopLeft(find.byKey(bKey)).dx, closeTo(0.0, 0.1));
        expect(tester.getTopLeft(find.byKey(cKey)).dx, closeTo(100.0, 0.5));
        await tester.pumpAndSettle();

        // oppositeSecondaryOrigin: false shares direction (.right).
        final dKey = GlobalKey();
        config.value = _SwitcherCase(
          transitionKey: '4',
          transition: const EcTransition.slide(),
          secondaryTransition: const EcTransition.slide(translateFactor: 0.4),
          origin: Alignment.centerRight,
          oppositeSecondaryOrigin: false,
          curve: Curves.linear,
          duration: const Duration(milliseconds: 200),
          child: SizedBox(key: dKey, width: 200, height: 100),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getTopLeft(find.byKey(cKey)).dx, closeTo(40.0, 0.5));
        expect(tester.getTopLeft(find.byKey(dKey)).dx, closeTo(100.0, 0.5));
      },
    );

    testWidgets(
      'reverse switch flips z-order, uses reverseDuration/reverseCurve, routes taps through outgoing, and preserves State',
      (tester) async {
        var inits = 0;
        var outgoingTaps = 0;
        var currentTaps = 0;
        final outBoxKey = GlobalKey();
        final curBoxKey = GlobalKey();

        final config = ValueNotifier<_SwitcherCase>(
          _SwitcherCase(
            transitionKey: 'detail',
            transition: const EcTransition.slide(),
            secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
            origin: Alignment.centerRight,
            duration: const Duration(milliseconds: 100),
            reverseDuration: const Duration(milliseconds: 400),
            curve: Curves.linear,
            reverseCurve: Curves.easeInCubic,
            child: GestureDetector(
              key: outBoxKey,
              behavior: .opaque,
              onTap: () => outgoingTaps++,
              child: const SizedBox(
                width: 200,
                height: 100,
                child: Text('DETAIL'),
              ),
            ),
          ),
        );
        addTearDown(config.dispose);

        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<_SwitcherCase>(
              valueListenable: config,
              builder: (_, c, _) => EcTransitionSwitcher(
                transitionKey: c.transitionKey,
                transition: c.transition,
                secondaryTransition: c.secondaryTransition,
                origin: c.origin,
                reverse: c.reverse,
                duration: c.duration,
                reverseDuration: c.reverseDuration,
                curve: c.curve,
                reverseCurve: c.reverseCurve,
                child: c.child,
              ),
            ),
          ),
        );

        config.value = _SwitcherCase(
          transitionKey: 'prev',
          transition: const EcTransition.slide(),
          secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
          origin: Alignment.centerRight,
          reverse: true,
          duration: const Duration(milliseconds: 100),
          reverseDuration: const Duration(milliseconds: 400),
          curve: Curves.linear,
          reverseCurve: Curves.easeInCubic,
          child: GestureDetector(
            key: curBoxKey,
            behavior: .opaque,
            onTap: () => currentTaps++,
            child: SizedBox(
              width: 200,
              height: 100,
              child: _StatefulProbe(onInitState: () => inits++),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final t = Curves.easeInCubic.transform(0.5);
        expect(
          tester.getTopLeft(find.byKey(curBoxKey)).dx,
          closeTo(-(1.0 - t) * 60.0, 0.5),
        );
        expect(
          tester.getTopLeft(find.byKey(outBoxKey)).dx,
          closeTo(t * 200.0, 0.5),
        );

        // Reverse z-order: [current, outgoing] — outgoing is painted last (on top).
        final stack = tester.widget<Stack>(find.byType(Stack));
        expect(stack.children.length, 2);
        final topSlot = stack.children.last as KeyedSubtree;
        final bottomSlot = stack.children.first as KeyedSubtree;
        expect(topSlot.key, isNot(bottomSlot.key));
        final outSlotKey = tester
            .widget<KeyedSubtree>(
              find
                  .ancestor(
                    of: find.byKey(outBoxKey),
                    matching: find.byType(KeyedSubtree),
                  )
                  .first,
            )
            .key;
        expect(topSlot.key, outSlotKey);

        // Taps on overlapping area pass through outgoing to current underneath.
        await tester.tapAt(const Offset(50, 50));
        expect(outgoingTaps, 0);
        expect(currentTaps, 1);

        // State preserved across active -> settled without GlobalKey.
        await tester.pumpAndSettle();
        expect(inits, 1);
        expect(find.text('COUNT:42'), findsOneWidget);
      },
    );

    testWidgets('handles mid-flight interruption A -> B -> C', (tester) async {
      final events = <String>[];
      final childA = _LifecycleProbe(label: 'A', events: events);
      final childB = _LifecycleProbe(label: 'B', events: events);
      final childC = _LifecycleProbe(label: 'C', events: events);

      final current = ValueNotifier<String>('a');
      addTearDown(current.dispose);

      await tester.pumpWidget(
        wrap(
          ValueListenableBuilder<String>(
            valueListenable: current,
            builder: (_, key, _) => EcTransitionSwitcher(
              transitionKey: key,
              duration: const Duration(milliseconds: 200),
              curve: Curves.linear,
              child: switch (key) {
                'a' => childA,
                'b' => childB,
                _ => childC,
              },
            ),
          ),
        ),
      );
      expect(events, ['init:A']);

      current.value = 'b';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(events, ['init:A', 'init:B']);

      current.value = 'c';
      await tester.pump();
      expect(events, ['init:A', 'init:B', 'init:C', 'dispose:A']);

      await tester.pumpAndSettle();
      expect(events, ['init:A', 'init:B', 'init:C', 'dispose:A', 'dispose:B']);
    });

    testWidgets(
      'settles synchronously with Duration.zero without framework assertions',
      (tester) async {
        var zeroEnds = 0;
        final zeroKey = ValueNotifier<String>('x');
        addTearDown(zeroKey.dispose);
        await tester.pumpWidget(
          wrap(
            ValueListenableBuilder<String>(
              valueListenable: zeroKey,
              builder: (_, key, _) => EcTransitionSwitcher(
                transitionKey: key,
                duration: Duration.zero,
                onEnd: () => zeroEnds++,
                child: Text(key),
              ),
            ),
          ),
        );
        zeroKey.value = 'y';
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('x'), findsNothing);
        expect(find.text('y'), findsOneWidget);
        expect(zeroEnds, 1);
      },
    );
  });

  group('2D origin, center, corners, RTL & clamping', () {
    testWidgets(
      'center origin produces zero translation, no NaN distance, and no resting/idle slide layer',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);
        final boxKey = GlobalKey();

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.slide().build(
                context: context,
                animation: controller,
                origin: Alignment.center,
                distance: 120.0,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
            ),
          ),
        );
        expect(tester.getTopLeft(find.byKey(boxKey)), Offset.zero);
        final slideBox = tester.renderObject<RenderProxyBox>(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_EcMatrixTransitionWidget',
          ),
        );
        // ignore: invalid_use_of_protected_member
        expect(slideBox.alwaysNeedsCompositing, isFalse);

        // Centered float zooms symmetrically with zero translation even when distance is set.
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.float(scale: 0.5).build(
                context: context,
                animation: controller,
                origin: Alignment.center,
                distance: 120.0,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
            ),
          ),
        );
        expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(25.0, 0.001));
        expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(12.5, 0.001));

        // Centered stretch scales uniformly in 2D.
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) =>
                  const EcTransition.stretch(minScale: 0.5).build(
                    context: context,
                    animation: controller,
                    origin: Alignment.center,
                    child: SizedBox(key: boxKey, width: 200, height: 100),
                  ),
            ),
          ),
        );
        expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(25.0, 0.001));
        expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(12.5, 0.001));

        // Centered wipe/curtain/pillReveal/circularReveal/perspective/rotate/skew/arc/shatter all render cleanly.
        for (final transition in const [
          EcTransition.wipe(parallaxFactor: 0.5),
          EcTransition.curtain(),
          EcTransition.pillReveal(),
          EcTransition.circularReveal(),
          EcTransition.perspective(angle: 20),
          EcTransition.rotate(angle: 12),
          EcTransition.skew(skew: 0.2),
          EcTransition.arc(arcOffset: 24, angle: 8),
          EcTransition.shatter(shape: .triangle, tileSize: 40),
        ]) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.center,
                  distance: 100.0,
                  child: const SizedBox(
                    width: 200,
                    height: 100,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Color(0xFF00AAFF)),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$transition');
        }
      },
    );

    testWidgets(
      'diagonal corners compute fractional and Euclidean distance, 2D clips, 3D axis, skew, arc, and shatter',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);
        final boxKey = GlobalKey();

        // Fractional translation at bottomRight: (0.5 * 200, 0.5 * 100) = (100, 50)
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.slide().build(
                context: context,
                animation: controller,
                origin: Alignment.bottomRight,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
            ),
          ),
        );
        expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(100.0, 0.001));
        expect(tester.getTopLeft(find.byKey(boxKey)).dy, closeTo(50.0, 0.001));

        // Fixed Euclidean distance at topLeft: (-1/sqrt(2), -1/sqrt(2)) * 0.5 * 100
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.slide().build(
                context: context,
                animation: controller,
                origin: Alignment.topLeft,
                distance: 100.0,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
            ),
          ),
        );
        const expectedDiag = -50.0 / 1.4142135623730951;
        expect(
          tester.getTopLeft(find.byKey(boxKey)).dx,
          closeTo(expectedDiag, 0.01),
        );
        expect(
          tester.getTopLeft(find.byKey(boxKey)).dy,
          closeTo(expectedDiag, 0.01),
        );

        // Diagonal perspective with oppositeOrigin, 2D stretch, wipe, curtain, skew, arc, and shatter.
        for (final transition in const [
          EcTransition.perspective(angle: 35, oppositeOrigin: true),
          EcTransition.stretch(minScale: 0.5),
          EcTransition.wipe(parallaxFactor: 0.2),
          EcTransition.curtain(),
          EcTransition.pillReveal(),
          EcTransition.skew(skew: 0.25),
          EcTransition.arc(arcOffset: 30, angle: 6),
          EcTransition.shatter(shape: .square, tileSize: 40),
        ]) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.topLeft,
                  distance: 80.0,
                  child: const SizedBox(
                    width: 160,
                    height: 100,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Color(0xFF4F46E5)),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$transition');
        }

        // Diagonal wipe hit-tests inside corner region and rejects opposite corner.
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.wipe().build(
                context: context,
                animation: controller,
                origin: Alignment.topLeft,
                child: SizedBox(width: 200, height: 100),
              ),
            ),
          ),
        );
        expect(tester.hitTestOnBinding(const Offset(50, 25)).path, isNotEmpty);
        expect(
          tester
              .hitTestOnBinding(const Offset(180, 90))
              .path
              .any(
                (entry) =>
                    entry.target.runtimeType.toString() ==
                    '_RenderEcClipRectTransition',
              ),
          isFalse,
        );
      },
    );

    testWidgets(
      'RTL AlignmentDirectional resolves per Directionality and negates cleanly in shells',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);
        final boxKey = GlobalKey();

        Widget buildSlide(TextDirection dir) => Directionality(
          textDirection: dir,
          child: Align(
            alignment: Alignment.topLeft,
            child: Builder(
              builder: (context) => const EcTransition.slide().build(
                context: context,
                animation: controller,
                origin: AlignmentDirectional.centerStart,
                child: SizedBox(key: boxKey, width: 200, height: 100),
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildSlide(.ltr));
        expect(
          tester.getTopLeft(find.byKey(boxKey)).dx,
          closeTo(-100.0, 0.001),
        );

        await tester.pumpWidget(buildSlide(.rtl));
        expect(tester.getTopLeft(find.byKey(boxKey)).dx, closeTo(100.0, 0.001));

        // CrossFade negates AlignmentDirectional cleanly in RTL.
        AlignmentGeometry? firstOrigin;
        AlignmentGeometry? secondOrigin;
        await tester.pumpWidget(
          Directionality(
            textDirection: .rtl,
            child: EcTransitionCrossFade(
              showSecond: false,
              origin: AlignmentDirectional.centerStart,
              oppositeOrigin: true,
              firstTransition: EcTransition.custom((
                context,
                animation,
                origin,
                distance,
                child,
              ) {
                firstOrigin = origin;
                return child;
              }),
              secondTransition: EcTransition.custom((
                context,
                animation,
                origin,
                distance,
                child,
              ) {
                secondOrigin = origin;
                return child;
              }),
              firstChild: const Text('A'),
              secondChild: const Text('B'),
            ),
          ),
        );
        expect(firstOrigin, AlignmentDirectional.centerStart);
        // Trigger second slot mount.
        await tester.pumpWidget(
          Directionality(
            textDirection: .rtl,
            child: EcTransitionCrossFade(
              showSecond: true,
              origin: AlignmentDirectional.centerStart,
              oppositeOrigin: true,
              firstTransition: EcTransition.custom((
                context,
                animation,
                origin,
                distance,
                child,
              ) {
                firstOrigin = origin;
                return child;
              }),
              secondTransition: EcTransition.custom((
                context,
                animation,
                origin,
                distance,
                child,
              ) {
                secondOrigin = origin;
                return child;
              }),
              firstChild: const Text('A'),
              secondChild: const Text('B'),
            ),
          ),
        );
        expect(secondOrigin, -AlignmentDirectional.centerStart);
      },
    );

    testWidgets(
      'out-of-bounds origins clamp safely on wipe, pillReveal, and circularReveal',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 0.5,
        );
        addTearDown(controller.dispose);

        for (final transition in const [
          EcTransition.wipe(),
          EcTransition.pillReveal(),
          EcTransition.circularReveal(),
        ]) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => transition.build(
                  context: context,
                  animation: controller,
                  origin: const Alignment(2.0, -1.5),
                  child: const SizedBox(width: 200, height: 100),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$transition');
        }
      },
    );
  });

  group('EcTransition.shatter3d', () {
    testWidgets(
      'rests with zero compositing, animates across all 9 origins, RTL, explicit colors, and buildShatter3d',
      (tester) async {
        final controller = AnimationController(
          vsync: const TestVSync(),
          value: 1.0,
        );
        addTearDown(controller.dispose);
        final child = DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
            ),
          ),
          child: const SizedBox(width: 200, height: 120, child: Text('3D')),
        );

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) => const EcTransition.shatter3d().build(
                context: context,
                animation: controller,
                origin: Alignment.centerLeft,
                child: child,
              ),
            ),
          ),
        );
        final renderBox = tester.renderObject<RenderProxyBox>(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_EcShatter3dTransitionWidget',
          ),
        );
        // ignore: invalid_use_of_protected_member
        expect(renderBox.alwaysNeedsCompositing, isFalse);

        // Animate across all 9 standard origins mid-flight (auto-sampling).
        const origins = <Alignment>[
          Alignment.topLeft,
          Alignment.topCenter,
          Alignment.topRight,
          Alignment.centerLeft,
          Alignment.center,
          Alignment.centerRight,
          Alignment.bottomLeft,
          Alignment.bottomCenter,
          Alignment.bottomRight,
        ];
        controller.value = 0.45;
        for (final origin in origins) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => const EcTransition.shatter3d().build(
                  context: context,
                  animation: controller,
                  origin: origin,
                  child: child,
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'origin=$origin');
        }

        // RTL AlignmentDirectional.
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: Builder(
                builder: (context) => const EcTransition.shatter3d().build(
                  context: context,
                  animation: controller,
                  origin: AlignmentDirectional.centerStart,
                  child: child,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Explicit color + secondaryColor, solidifyRatio: 0.0, perspective: 0.0.
        for (final cfg in const [
          EcTransition.shatter3d(
            color: Color(0xFF4F46E5),
            secondaryColor: Color(0xFF0EA5E9),
          ),
          EcTransition.shatter3d(solidifyRatio: 0.0, perspective: 0.0),
          EcTransition.shatter3d(solidifyRatio: 0.5, stagger: 0.0),
        ]) {
          await tester.pumpWidget(
            wrap(
              Builder(
                builder: (context) => cfg.build(
                  context: context,
                  animation: controller,
                  origin: Alignment.topRight,
                  distance: 140.0,
                  child: child,
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$cfg');
        }

        // Static builder and value == 0.0 hit-test suppression.
        var taps = 0;
        controller.value = 0.0;
        await tester.pumpWidget(
          wrap(
            EcTransition.buildShatter3d(
              animation: controller,
              origin: Alignment.center,
              color: const Color(0xFF334155),
              child: GestureDetector(
                behavior: .opaque,
                onTap: () => taps++,
                child: const SizedBox(width: 200, height: 120),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byType(GestureDetector), warnIfMissed: false);
        expect(taps, 0);

        controller.value = 1.0;
        await tester.pump();
        await tester.tap(find.byType(GestureDetector));
        expect(taps, 1);

        // All 7 shapes animate cleanly across edge, corner, and center origins.
        controller.value = 0.5;
        for (final shape in EcTransitionShatter3dShape.values) {
          for (final origin in const [
            Alignment.centerLeft,
            Alignment.topLeft,
            Alignment.center,
            Alignment.bottomCenter,
          ]) {
            await tester.pumpWidget(
              wrap(
                Builder(
                  builder: (context) => EcTransition.shatter3d(shape: shape)
                      .build(
                        context: context,
                        animation: controller,
                        origin: origin,
                        child: child,
                      ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'shape=$shape origin=$origin',
            );
          }
        }
      },
    );

    test('equality, hashCode, and parameter assertions', () {
      const a = EcTransition.shatter3d(
        shape: EcTransitionShatter3dShape.hexagon,
        tileSize: 36,
        depth: 180,
        color: Color(0xFF123456),
        seed: 7,
      );
      const b = EcTransition.shatter3d(
        shape: EcTransitionShatter3dShape.hexagon,
        tileSize: 36,
        depth: 180,
        color: Color(0xFF123456),
        seed: 7,
      );
      const c = EcTransition.shatter3d(
        shape: EcTransitionShatter3dShape.diamond,
        tileSize: 36,
        depth: 180,
        color: Color(0xFF123456),
        seed: 7,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));

      expect(
        () => EcTransition.shatter3d(tileSize: 0.0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(depth: -1.0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(perspective: -0.001),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(minScale: 1.0, maxScale: 0.5),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(stagger: 0.9),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(solidifyRatio: 0.6),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(fadeStrength: 1.2),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.shatter3d(clipOverflow: -1.0),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('EcTransition.gridReveal', () {
    testWidgets(
      'rests cleanly, preserves child State, zero rebuilds, and supports all 6 shapes',
      (tester) async {
        final controller = AnimationController(vsync: tester, value: 1.0);
        addTearDown(controller.dispose);

        var initCount = 0;
        var buildCount = 0;
        final events = <String>[];
        final child = _LifecycleProbe(label: 'grid', events: events);

        Widget wrap(Widget inner) => Directionality(
          textDirection: .ltr,
          child: Center(child: SizedBox(width: 240, height: 160, child: inner)),
        );

        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) {
                buildCount++;
                return const EcTransition.gridReveal().build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: SizedBox(width: 240, height: 160, child: _GridProbe()),
                );
              },
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(buildCount, 1);

        // Rest fast-path must disable compositing.
        final renderObj = tester.renderObject<RenderProxyBox>(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_EcGridRevealTransitionWidget',
          ),
        );
        // ignore: invalid_use_of_protected_member
        expect(renderObj.alwaysNeedsCompositing, isFalse);

        // Driving progress triggers zero widget rebuilds and preserves State.
        await tester.pumpWidget(
          wrap(
            Builder(
              builder: (context) {
                initCount++;
                return const EcTransition.gridReveal().build(
                  context: context,
                  animation: controller,
                  origin: Alignment.centerLeft,
                  child: child,
                );
              },
            ),
          ),
        );
        await tester.pump();
        expect(events, ['init:grid']);
        for (final v in [0.0, 0.25, 0.5, 0.85, 1.0, -0.2, 1.2]) {
          controller.value = v;
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'value=$v');
        }
        expect(initCount, 1);
        expect(events, ['init:grid']);

        // Static builder + hit-test suppression at 0.0 and pass-through at 1.0.
        var taps = 0;
        controller.value = 0.0;
        await tester.pumpWidget(
          wrap(
            EcTransition.buildGridReveal(
              animation: controller,
              origin: Alignment.center,
              invert: false,
              child: GestureDetector(
                behavior: .opaque,
                onTap: () => taps++,
                child: const SizedBox(width: 200, height: 120),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.byType(GestureDetector), warnIfMissed: false);
        expect(taps, 0);

        controller.value = 1.0;
        await tester.pump();
        await tester.tap(find.byType(GestureDetector));
        expect(taps, 1);

        // All 6 shapes x invert false/true x angle x 4 origins x overshoot.
        for (final shape in EcTransitionGridRevealShape.values) {
          for (final invert in const [false, true]) {
            for (final origin in const [
              Alignment.centerLeft,
              Alignment.topLeft,
              Alignment.center,
              Alignment.bottomCenter,
            ]) {
              final cfg = EcTransition.gridReveal(
                shape: shape,
                angle: 45.0,
                invert: invert,
                fadeStrength: 0.3,
                clipOverflow: 16.0,
                seed: 3,
              );
              await tester.pumpWidget(
                wrap(
                  Builder(
                    builder: (context) => cfg.build(
                      context: context,
                      animation: controller,
                      origin: origin,
                      child: const SizedBox(width: 240, height: 160),
                    ),
                  ),
                ),
              );
              for (final v in const [0.0, 0.5, 1.0, -0.2, 1.2]) {
                controller.value = v;
                await tester.pump();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: 'shape=$shape invert=$invert origin=$origin v=$v',
                );
              }
            }
          }
        }
      },
    );

    test('equality, hashCode, and parameter assertions', () {
      const a = EcTransition.gridReveal(
        shape: EcTransitionGridRevealShape.hexagon,
        tileSize: 32,
        stagger: 0.4,
        randomness: 0.25,
        angle: 30,
        invert: true,
        fadeStrength: 0.5,
        clipOverflow: 12,
        seed: 5,
      );
      const b = EcTransition.gridReveal(
        shape: EcTransitionGridRevealShape.hexagon,
        tileSize: 32,
        stagger: 0.4,
        randomness: 0.25,
        angle: 30,
        invert: true,
        fadeStrength: 0.5,
        clipOverflow: 12,
        seed: 5,
      );
      const c = EcTransition.gridReveal(
        shape: EcTransitionGridRevealShape.diamond,
        tileSize: 32,
        stagger: 0.4,
        randomness: 0.25,
        angle: 30,
        invert: true,
        fadeStrength: 0.5,
        clipOverflow: 12,
        seed: 5,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));

      expect(
        () => EcTransition.gridReveal(tileSize: 0.0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.gridReveal(stagger: 0.9),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.gridReveal(randomness: 1.5),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.gridReveal(fadeStrength: -0.1),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => EcTransition.gridReveal(clipOverflow: -1.0),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}

class _GridProbe extends StatelessWidget {
  const _GridProbe();

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF4F46E5));
}

class _SwitcherCase {
  const _SwitcherCase({
    this.transitionKey,
    required this.child,
    this.transition = const EcTransition.fade(),
    this.secondaryTransition,
    this.origin = Alignment.centerRight,
    this.oppositeSecondaryOrigin = true,
    this.reverse = false,
    this.duration = const Duration(milliseconds: 300),
    this.reverseDuration,
    this.curve = Curves.easeOutCubic,
    this.reverseCurve,
  });

  final Object? transitionKey;
  final Widget child;
  final EcTransition transition;
  final EcTransition? secondaryTransition;
  final AlignmentGeometry origin;
  final bool oppositeSecondaryOrigin;
  final bool reverse;
  final Duration duration;
  final Duration? reverseDuration;
  final Curve curve;
  final Curve? reverseCurve;
}

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({required this.label, required this.events});

  final String label;
  final List<String> events;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  @override
  void initState() {
    super.initState();
    widget.events.add('init:${widget.label}');
  }

  @override
  void dispose() {
    widget.events.add('dispose:${widget.label}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(widget.label);
}
