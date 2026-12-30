import 'package:flutter_ec_transition/flutter_ec_transition.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const _ExampleApp());
}

class _ExampleApp extends StatelessWidget {
  const _ExampleApp();

  @override
  Widget build(BuildContext context) => const MaterialApp(home: _ExamplePage());
}

class _ExamplePage extends StatefulWidget {
  const _ExamplePage();

  @override
  State<_ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<_ExamplePage> {
  bool _visible = true;
  bool _flipped = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('flutter_ec_transition')),
    body: Center(
      child: Column(
        mainAxisSize: .min,
        spacing: 24,
        children: [
          EcAnimatedTransition(
            visible: _visible,
            transition: const EcTransition.wipe(parallaxFactor: 0.35),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Text('EcAnimatedTransition'),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => setState(() => _visible = !_visible),
            child: Text(_visible ? 'Hide Banner' : 'Show Banner'),
          ),
          GestureDetector(
            onTap: () => setState(() => _flipped = !_flipped),
            child: SizedBox(
              width: 220,
              height: 120,
              child: EcTransitionCrossFade(
                showSecond: _flipped,
                firstTransition: const EcTransition.perspective(
                  angle: 180.0,
                  alignment: Alignment.center,
                  translateFactor: 0.0,
                  hideBack: true,
                ),
                firstChild: const Card(
                  child: Center(child: Text('Front (tap to flip)')),
                ),
                secondChild: const Card(
                  child: Center(child: Text('Back (tap to flip)')),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
