import 'package:ec_transition_flutter/ec_transition_flutter.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const EcTransitionDemoApp());
}

/// Interactive gallery app for `ec_transition_flutter`.
class EcTransitionDemoApp extends StatefulWidget {
  const EcTransitionDemoApp({super.key});

  @override
  State<EcTransitionDemoApp> createState() => _EcTransitionDemoAppState();
}

class _EcTransitionDemoAppState extends State<EcTransitionDemoApp> {
  ThemeMode _themeMode = .system;

  void _toggleTheme(Brightness currentBrightness) {
    setState(() {
      _themeMode = currentBrightness == .dark ? .light : .dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final seed = const Color(0xFF4F46E5);
    return MaterialApp(
      title: 'ec_transition_flutter Demo',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: .light),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: .dark),
      ),
      home: _DemoHomePage(onToggleTheme: _toggleTheme),
    );
  }
}

class _DemoHomePage extends StatefulWidget {
  const _DemoHomePage({required this.onToggleTheme});

  final ValueChanged<Brightness> onToggleTheme;

  @override
  State<_DemoHomePage> createState() => _DemoHomePageState();
}

class _DemoHomePageState extends State<_DemoHomePage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final pages = const [
      _PlaygroundTab(),
      _DualSideCardTab(),
      _WidgetsAndRouteTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ec_transition_flutter'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: brightness == .dark
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            icon: Icon(
              brightness == .dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            onPressed: () => widget.onToggleTheme(brightness),
          ),
        ],
      ),
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            label: 'Playground',
          ),
          NavigationDestination(
            icon: Icon(Icons.flip_rounded),
            label: 'Dual-Side Card',
          ),
          NavigationDestination(
            icon: Icon(Icons.layers_rounded),
            label: 'Widgets & Route',
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Shared metadata & helpers
// =============================================================================

enum _TransitionPreset {
  slide('Slide'),
  float('Float'),
  zoom('Zoom (recipe)'),
  fade('Fade'),
  stretch('Stretch'),
  perspective('Perspective'),
  cube('3D Cube (recipe)'),
  flip('3D Flip (recipe)'),
  tilt('Tilt (recipe)'),
  rotate('Rotate'),
  wipe('Wipe'),
  parallax('Parallax Wipe (recipe)'),
  circularReveal('Circular Reveal'),
  pillReveal('Pill Reveal'),
  curtain('Curtain'),
  gridReveal('Grid Reveal'),
  blur('Blur'),
  skew('Skew'),
  arc('Arc'),
  shatterSquare('Shatter: Square'),
  shatterTriangle('Shatter: Triangle'),
  shatterShard('Shatter: Shard'),
  shatter3d('Shatter 3D'),
  composeBlurZoom('Compose: Blur + Zoom');

  const _TransitionPreset(this.label);
  final String label;
}

class _CurveOption {
  const _CurveOption(this.label, this.curve);
  final String label;
  final Curve curve;
}

const _curveOptions = <_CurveOption>[
  _CurveOption('easeOutCubic', Curves.easeOutCubic),
  _CurveOption('easeInOutCubic', Curves.easeInOutCubic),
  _CurveOption('linear', Curves.linear),
  _CurveOption('easeOutBack', Curves.easeOutBack),
];

class _OriginOption {
  const _OriginOption(this.name, this.glyph, this.alignment);
  final String name;
  final String glyph;
  final Alignment alignment;
}

const _originOptions = <_OriginOption>[
  _OriginOption('topLeft', '↖', Alignment.topLeft),
  _OriginOption('topCenter', '↑', Alignment.topCenter),
  _OriginOption('topRight', '↗', Alignment.topRight),
  _OriginOption('centerLeft', '←', Alignment.centerLeft),
  _OriginOption('center', '•', Alignment.center),
  _OriginOption('centerRight', '→', Alignment.centerRight),
  _OriginOption('bottomLeft', '↙', Alignment.bottomLeft),
  _OriginOption('bottomCenter', '↓', Alignment.bottomCenter),
  _OriginOption('bottomRight', '↘', Alignment.bottomRight),
];

String _originLabel(AlignmentGeometry origin) {
  for (final opt in _originOptions) {
    if (opt.alignment == origin) return opt.name;
  }
  return origin.toString();
}

class _OriginPicker extends StatelessWidget {
  const _OriginPicker({required this.selected, required this.onChanged});

  final AlignmentGeometry selected;
  final ValueChanged<Alignment> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var row = 0; row < 3; row++)
          Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [
              for (var col = 0; col < 3; col++)
                Builder(
                  builder: (context) {
                    final opt = _originOptions[row * 3 + col];
                    final isSelected = selected == opt.alignment;
                    return Tooltip(
                      message: 'Alignment.${opt.name}',
                      child: SizedBox(
                        width: 44,
                        height: 36,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: isSelected
                                ? scheme.primaryContainer
                                : null,
                            foregroundColor: isSelected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                            side: BorderSide(
                              color: isSelected
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                            ),
                          ),
                          onPressed: () => onChanged(opt.alignment),
                          child: Text(opt.glyph),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

String _fmt(double value) => value.toStringAsFixed(2);

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.icon,
    this.width = 320,
    this.height = 210,
    this.showShadow = true,
    this.badge,
  });

  final String title;
  final String subtitle;
  final List<Color> colors;
  final IconData icon;
  final double width;
  final double height;
  final bool showShadow;
  final String? badge;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ),
      boxShadow: showShadow
          ? const [
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ]
          : null,
    ),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: .start,
      mainAxisAlignment: .spaceBetween,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          crossAxisAlignment: .start,
          children: [
            Icon(icon, color: const Color(0xFFFFFFFF), size: 36),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0x55FFFFFF)),
                ),
                child: Row(
                  mainAxisSize: .min,
                  spacing: 4,
                  children: [
                    const Icon(
                      Icons.touch_app_rounded,
                      color: Color(0xFFFFFFFF),
                      size: 14,
                    ),
                    Text(
                      badge!,
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(
                color: Color(0xFFFFFFFF),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: .ellipsis,
              style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StageBox extends StatelessWidget {
  const _StageBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 320),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: .hardEdge,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(10),
      child: FittedBox(fit: .scaleDown, child: child),
    );
  }
}

class _CodeSnippetCard extends StatelessWidget {
  const _CodeSnippetCard({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            child: SelectableText(
              code,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          IconButton(
            tooltip: 'Copy code',
            icon: const Icon(Icons.copy_rounded, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copied Dart snippet'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          Text(
            _fmt(value),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontFamily: 'monospace'),
          ),
        ],
      ),
      Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
    ],
  );
}

// =============================================================================
// Tab 1: Interactive Scrubbing Playground
// =============================================================================

class _PlaygroundTab extends StatefulWidget {
  const _PlaygroundTab();

  @override
  State<_PlaygroundTab> createState() => _PlaygroundTabState();
}

class _PlaygroundTabState extends State<_PlaygroundTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  CurvedAnimation? _curved;

  _TransitionPreset _preset = .slide;
  AlignmentGeometry _origin = Alignment.centerLeft;
  int _curveIndex = 0;
  double _durationMs = 1000;
  bool _looping = false;

  // Tunable parameters
  double _fadeStrength = 0.0;
  double _translateFactor = 1.0;
  double _scale = 0.85;
  double _angle = 20.0;
  double _sigma = 12.0;
  double _parallaxFactor = 0.35;
  double _skew = 0.25;
  double _arcOffset = 48.0;
  double _startRadius = 48.0;
  double _endRadius = 20.0;
  double _crossAxisScale = 0.4;
  double _clipOverflow = 32.0;
  double _tileSize = 36.0;
  double _scatter = 120.0;
  double _minScale = 0.2;
  double _maxScale = 1.35;
  double _rotation = 45.0;
  double _stagger = 0.45;
  double _depth = 220.0;
  double _solidifyRatio = 0.18;
  EcTransitionShatter3dShape _shatter3dShape = .triangle;
  EcTransitionGridRevealShape _gridShape = .circle;
  double _gridRandomness = 0.18;
  bool _gridInvert = false;
  bool _shatterScrim = false;

  Color _shatterScrimColor(ColorScheme scheme) => scheme.onSurface.withValues(
    alpha: scheme.brightness == .dark ? 0.16 : 0.18,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 1.0,
      duration: Duration(milliseconds: _durationMs.round()),
    );
    _rebuildCurvedAnimation();
  }

  void _rebuildCurvedAnimation() {
    _curved?.dispose();
    _curved = CurvedAnimation(
      parent: _controller,
      curve: _curveOptions[_curveIndex].curve,
    );
  }

  @override
  void dispose() {
    _curved?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _selectPreset(_TransitionPreset preset) {
    setState(() {
      _preset = preset;
      switch (preset) {
        case .slide:
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .float:
          _scale = 0.9;
          _translateFactor = 0.0;
          _fadeStrength = 0.0;
        case .zoom:
          _scale = 0.85;
          _fadeStrength = 1.0;
        case .fade:
          _fadeStrength = 1.0;
        case .stretch:
          _scale = 0.0;
          _fadeStrength = 0.0;
        case .perspective:
          _angle = 20.0;
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .cube:
          _angle = -90.0;
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .flip:
          _angle = 180.0;
          _translateFactor = 0.0;
          _fadeStrength = 0.0;
        case .tilt:
          _angle = 24.0;
          _scale = 0.94;
          _translateFactor = 0.25;
          _fadeStrength = 1.0;
        case .rotate:
          _angle = 8.0;
          _scale = 1.0;
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .wipe:
          _parallaxFactor = 0.0;
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .parallax:
          _parallaxFactor = 0.35;
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .circularReveal:
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .pillReveal:
          _startRadius = 48.0;
          _endRadius = 20.0;
          _crossAxisScale = 0.4;
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .curtain:
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .gridReveal:
          _gridShape = .circle;
          _tileSize = 36.0;
          _stagger = 0.50;
          _gridRandomness = 0.18;
          _angle = 0.0;
          _gridInvert = false;
          _clipOverflow = 32.0;
          _fadeStrength = 0.0;
        case .blur:
          _sigma = 12.0;
          _scale = 1.0;
          _fadeStrength = 1.0;
        case .skew:
          _skew = 0.25;
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .arc:
          _arcOffset = 48.0;
          _angle = 6.0;
          _translateFactor = 1.0;
          _fadeStrength = 0.0;
        case .shatterSquare || .shatterTriangle || .shatterShard:
          _tileSize = 36.0;
          _scatter = 120.0;
          _minScale = 0.2;
          _maxScale = 1.35;
          _rotation = 45.0;
          _stagger = 0.45;
          _translateFactor = 0.6;
          _clipOverflow = 32.0;
          _fadeStrength = 1.0;
        case .shatter3d:
          _tileSize = 44.0;
          _scatter = 110.0;
          _depth = 220.0;
          _minScale = 0.35;
          _maxScale = 1.25;
          _rotation = 160.0;
          _stagger = 0.50;
          _solidifyRatio = 0.18;
          _translateFactor = 0.65;
          _clipOverflow = 48.0;
          _fadeStrength = 1.0;
        case .composeBlurZoom:
          _sigma = 10.0;
          _scale = 0.9;
          _fadeStrength = 1.0;
      }
    });
    _playForward();
  }

  void _stopLoop() {
    if (_looping) {
      setState(() => _looping = false);
    }
  }

  void _playForward() {
    _stopLoop();
    _controller.duration = Duration(milliseconds: _durationMs.round());
    _controller.forward(from: 0.0);
  }

  void _playReverse() {
    _stopLoop();
    _controller.duration = Duration(milliseconds: _durationMs.round());
    _controller.reverse(from: 1.0);
  }

  void _toggleLoop() {
    setState(() => _looping = !_looping);
    _controller.duration = Duration(milliseconds: _durationMs.round());
    if (_looping) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  EcTransition _buildTransition() => switch (_preset) {
    .slide => EcTransition.slide(
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .float => EcTransition.float(
      scale: _scale,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .zoom => EcTransition.float(
      scale: _scale,
      anchor: Alignment.center,
      fadeStrength: _fadeStrength,
    ),
    .fade => const EcTransition.fade(),
    .stretch => EcTransition.stretch(
      minScale: _scale.clamp(0.0, 1.0),
      fadeStrength: _fadeStrength,
    ),
    .perspective => EcTransition.perspective(
      angle: _angle,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .cube => EcTransition.perspective(
      angle: _angle,
      perspective: 0.0012,
      oppositeOrigin: true,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .flip => EcTransition.perspective(
      angle: _angle,
      anchor: Alignment.center,
      translateFactor: 0.0,
      hideBack: true,
      fadeStrength: _fadeStrength,
    ),
    .tilt => EcTransition.perspective(
      angle: _angle,
      scale: _scale,
      rotationAxis: .horizontal,
      anchor: Alignment.bottomCenter,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .rotate => EcTransition.rotate(
      scale: _scale,
      angle: _angle,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .wipe || .parallax => EcTransition.wipe(
      parallaxFactor: _parallaxFactor,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .circularReveal => EcTransition.circularReveal(
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .pillReveal => EcTransition.pillReveal(
      startRadius: _startRadius,
      endRadius: _endRadius,
      crossAxisScale: _crossAxisScale,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .curtain => EcTransition.curtain(
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .gridReveal => EcTransition.gridReveal(
      shape: _gridShape,
      tileSize: _tileSize,
      stagger: _stagger,
      randomness: _gridRandomness,
      angle: _angle,
      invert: _gridInvert,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .blur => EcTransition.blur(
      sigma: _sigma,
      scale: _scale,
      fadeStrength: _fadeStrength,
    ),
    .skew => EcTransition.skew(
      skew: _skew,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .arc => EcTransition.arc(
      arcOffset: _arcOffset,
      angle: _angle,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
    ),
    .shatterSquare => EcTransition.shatter(
      shape: .square,
      tileSize: _tileSize,
      scatter: _scatter,
      minScale: _minScale,
      maxScale: _maxScale,
      rotation: _rotation,
      stagger: _stagger,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
      scrimColor: _shatterScrim
          ? _shatterScrimColor(Theme.of(context).colorScheme)
          : null,
    ),
    .shatterTriangle => EcTransition.shatter(
      shape: .triangle,
      tileSize: _tileSize,
      scatter: _scatter,
      minScale: _minScale,
      maxScale: _maxScale,
      rotation: _rotation,
      stagger: _stagger,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
      scrimColor: _shatterScrim
          ? _shatterScrimColor(Theme.of(context).colorScheme)
          : null,
    ),
    .shatterShard => EcTransition.shatter(
      shape: .shard,
      tileSize: _tileSize,
      scatter: _scatter,
      minScale: _minScale,
      maxScale: _maxScale,
      rotation: _rotation,
      stagger: _stagger,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
      scrimColor: _shatterScrim
          ? _shatterScrimColor(Theme.of(context).colorScheme)
          : null,
    ),
    .shatter3d => EcTransition.shatter3d(
      shape: _shatter3dShape,
      tileSize: _tileSize,
      scatter: _scatter,
      depth: _depth,
      minScale: _minScale,
      maxScale: _maxScale,
      rotation: _rotation,
      stagger: _stagger,
      solidifyRatio: _solidifyRatio,
      translateFactor: _translateFactor,
      fadeStrength: _fadeStrength,
      clipOverflow: _clipOverflow,
    ),
    .composeBlurZoom => EcTransition.compose([
      EcTransition.blur(sigma: _sigma, fadeStrength: 0.0),
      EcTransition.float(
        scale: _scale,
        anchor: Alignment.center,
        fadeStrength: _fadeStrength,
      ),
    ]),
  };

  String _codeSnippet() => switch (_preset) {
    .slide =>
      'const EcTransition.slide(\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .float =>
      'const EcTransition.float(\n  scale: ${_fmt(_scale)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .zoom =>
      'const EcTransition.float(\n  scale: ${_fmt(_scale)},\n  anchor: Alignment.center,\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .fade => 'const EcTransition.fade()',
    .stretch =>
      'const EcTransition.stretch(\n  minScale: ${_fmt(_scale.clamp(0.0, 1.0))},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .perspective =>
      'const EcTransition.perspective(\n  angle: ${_fmt(_angle)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .cube =>
      'const EcTransition.perspective(\n  angle: ${_fmt(_angle)},\n  perspective: 0.0012,\n  oppositeOrigin: true,\n  translateFactor: ${_fmt(_translateFactor)},\n)',
    .flip =>
      'const EcTransition.perspective(\n  angle: ${_fmt(_angle)},\n  anchor: Alignment.center,\n  translateFactor: 0.0,\n  hideBack: true,\n)',
    .tilt =>
      'const EcTransition.perspective(\n  angle: ${_fmt(_angle)},\n  scale: ${_fmt(_scale)},\n  rotationAxis: .horizontal,\n  anchor: Alignment.bottomCenter,\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .rotate =>
      'const EcTransition.rotate(\n  scale: ${_fmt(_scale)},\n  angle: ${_fmt(_angle)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .wipe || .parallax =>
      'const EcTransition.wipe(\n  parallaxFactor: ${_fmt(_parallaxFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},${_clipOverflow > 0 ? '\n  clipOverflow: ${_fmt(_clipOverflow)},' : ''}\n)',
    .circularReveal =>
      'const EcTransition.circularReveal(\n  fadeStrength: ${_fmt(_fadeStrength)},${_clipOverflow > 0 ? '\n  clipOverflow: ${_fmt(_clipOverflow)},' : ''}\n)',
    .pillReveal =>
      'const EcTransition.pillReveal(\n  startRadius: ${_fmt(_startRadius)},\n  endRadius: ${_fmt(_endRadius)},\n  crossAxisScale: ${_fmt(_crossAxisScale)},\n  fadeStrength: ${_fmt(_fadeStrength)},${_clipOverflow > 0 ? '\n  clipOverflow: ${_fmt(_clipOverflow)},' : ''}\n)',
    .curtain =>
      'const EcTransition.curtain(\n  fadeStrength: ${_fmt(_fadeStrength)},${_clipOverflow > 0 ? '\n  clipOverflow: ${_fmt(_clipOverflow)},' : ''}\n)',
    .gridReveal =>
      'const EcTransition.gridReveal(\n  shape: .${_gridShape.name},\n  tileSize: ${_fmt(_tileSize)},\n  stagger: ${_fmt(_stagger)},\n  randomness: ${_fmt(_gridRandomness)},\n  angle: ${_fmt(_angle)},\n  invert: $_gridInvert,\n  fadeStrength: ${_fmt(_fadeStrength)},${_clipOverflow > 0 ? '\n  clipOverflow: ${_fmt(_clipOverflow)},' : ''}\n)',
    .blur =>
      'const EcTransition.blur(\n  sigma: ${_fmt(_sigma)},\n  scale: ${_fmt(_scale)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .skew =>
      'const EcTransition.skew(\n  skew: ${_fmt(_skew)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .arc =>
      'const EcTransition.arc(\n  arcOffset: ${_fmt(_arcOffset)},\n  angle: ${_fmt(_angle)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n)',
    .shatterSquare || .shatterTriangle || .shatterShard =>
      'const EcTransition.shatter(\n  shape: .${switch (_preset) {
        .shatterSquare => 'square',
        .shatterTriangle => 'triangle',
        _ => 'shard',
      }},\n  tileSize: ${_fmt(_tileSize)},\n  scatter: ${_fmt(_scatter)},\n  minScale: ${_fmt(_minScale)},\n  maxScale: ${_fmt(_maxScale)},\n  rotation: ${_fmt(_rotation)},\n  stagger: ${_fmt(_stagger)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n  clipOverflow: ${_fmt(_clipOverflow)},${_shatterScrim ? '\n  scrimColor: colorScheme.onSurface.withValues(alpha: 0.18),' : ''}\n)',
    .shatter3d =>
      'const EcTransition.shatter3d(\n  shape: .${_shatter3dShape.name},\n  tileSize: ${_fmt(_tileSize)},\n  scatter: ${_fmt(_scatter)},\n  depth: ${_fmt(_depth)},\n  minScale: ${_fmt(_minScale)},\n  maxScale: ${_fmt(_maxScale)},\n  rotation: ${_fmt(_rotation)},\n  stagger: ${_fmt(_stagger)},\n  solidifyRatio: ${_fmt(_solidifyRatio)},\n  translateFactor: ${_fmt(_translateFactor)},\n  fadeStrength: ${_fmt(_fadeStrength)},\n  clipOverflow: ${_fmt(_clipOverflow)},\n)',
    .composeBlurZoom =>
      'const EcTransition.compose([\n  EcTransition.blur(sigma: ${_fmt(_sigma)}, fadeStrength: 0.0),\n  EcTransition.float(\n    scale: ${_fmt(_scale)},\n    anchor: Alignment.center,\n    fadeStrength: ${_fmt(_fadeStrength)},\n  ),\n])',
  };

  List<Widget> _parameterSliders() {
    final items = <Widget>[];
    if (_preset != .fade) {
      items.add(
        _LabeledSlider(
          label: 'fadeStrength',
          value: _fadeStrength,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => setState(() => _fadeStrength = v),
        ),
      );
    }
    if (const [
      _TransitionPreset.slide,
      _TransitionPreset.float,
      _TransitionPreset.perspective,
      _TransitionPreset.cube,
      _TransitionPreset.tilt,
      _TransitionPreset.rotate,
      _TransitionPreset.skew,
      _TransitionPreset.arc,
      _TransitionPreset.shatterSquare,
      _TransitionPreset.shatterTriangle,
      _TransitionPreset.shatterShard,
      _TransitionPreset.shatter3d,
    ].contains(_preset)) {
      items.add(
        _LabeledSlider(
          label: 'translateFactor',
          value: _translateFactor,
          min: -1.0,
          max: 1.5,
          onChanged: (v) => setState(() => _translateFactor = v),
        ),
      );
    }
    if (const [
      _TransitionPreset.float,
      _TransitionPreset.zoom,
      _TransitionPreset.tilt,
      _TransitionPreset.rotate,
      _TransitionPreset.blur,
      _TransitionPreset.composeBlurZoom,
    ].contains(_preset)) {
      items.add(
        _LabeledSlider(
          label: 'scale',
          value: _scale,
          min: 0.2,
          max: 1.4,
          onChanged: (v) => setState(() => _scale = v),
        ),
      );
    }
    if (_preset == .stretch) {
      items.add(
        _LabeledSlider(
          label: 'minScale',
          value: _scale.clamp(0.0, 1.0),
          min: 0.0,
          max: 0.9,
          onChanged: (v) => setState(() => _scale = v),
        ),
      );
    }
    if (const [
      _TransitionPreset.perspective,
      _TransitionPreset.cube,
      _TransitionPreset.flip,
      _TransitionPreset.tilt,
      _TransitionPreset.rotate,
      _TransitionPreset.arc,
    ].contains(_preset)) {
      items.add(
        _LabeledSlider(
          label: 'angle (deg)',
          value: _angle,
          min: -180.0,
          max: 180.0,
          onChanged: (v) => setState(() => _angle = v),
        ),
      );
    }
    if (_preset == .wipe || _preset == .parallax) {
      items.add(
        _LabeledSlider(
          label: 'parallaxFactor',
          value: _parallaxFactor,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => setState(() => _parallaxFactor = v),
        ),
      );
    }
    if (_preset == .blur || _preset == .composeBlurZoom) {
      items.add(
        _LabeledSlider(
          label: 'sigma',
          value: _sigma,
          min: 0.0,
          max: 28.0,
          onChanged: (v) => setState(() => _sigma = v),
        ),
      );
    }
    if (_preset == .skew) {
      items.add(
        _LabeledSlider(
          label: 'skew',
          value: _skew,
          min: -0.6,
          max: 0.6,
          onChanged: (v) => setState(() => _skew = v),
        ),
      );
    }
    if (_preset == .arc) {
      items.add(
        _LabeledSlider(
          label: 'arcOffset',
          value: _arcOffset,
          min: -100.0,
          max: 100.0,
          onChanged: (v) => setState(() => _arcOffset = v),
        ),
      );
    }
    if (_preset == .pillReveal) {
      items.addAll([
        _LabeledSlider(
          label: 'startRadius',
          value: _startRadius,
          min: 0.0,
          max: 96.0,
          onChanged: (v) => setState(() => _startRadius = v),
        ),
        _LabeledSlider(
          label: 'endRadius',
          value: _endRadius,
          min: 0.0,
          max: 48.0,
          onChanged: (v) => setState(() => _endRadius = v),
        ),
        _LabeledSlider(
          label: 'crossAxisScale',
          value: _crossAxisScale,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => setState(() => _crossAxisScale = v),
        ),
      ]);
    }
    if (const [
      _TransitionPreset.wipe,
      _TransitionPreset.parallax,
      _TransitionPreset.circularReveal,
      _TransitionPreset.pillReveal,
      _TransitionPreset.curtain,
      _TransitionPreset.gridReveal,
      _TransitionPreset.shatterSquare,
      _TransitionPreset.shatterTriangle,
      _TransitionPreset.shatterShard,
      _TransitionPreset.shatter3d,
    ].contains(_preset)) {
      items.add(
        _LabeledSlider(
          label: 'clipOverflow',
          value: _clipOverflow,
          min: 0.0,
          max: 64.0,
          onChanged: (v) => setState(() => _clipOverflow = v),
        ),
      );
    }
    if (_preset == .gridReveal) {
      items.addAll([
        Text('shape', style: Theme.of(context).textTheme.labelMedium),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final shape in EcTransitionGridRevealShape.values)
              ChoiceChip(
                label: Text(shape.name),
                selected: _gridShape == shape,
                onSelected: (_) {
                  setState(() => _gridShape = shape);
                  _playForward();
                },
              ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('invert (perforation holes)'),
          value: _gridInvert,
          onChanged: (v) => setState(() => _gridInvert = v),
        ),
        _LabeledSlider(
          label: 'tileSize',
          value: _tileSize,
          min: 16.0,
          max: 80.0,
          onChanged: (v) => setState(() => _tileSize = v),
        ),
        _LabeledSlider(
          label: 'stagger',
          value: _stagger,
          min: 0.0,
          max: 0.85,
          onChanged: (v) => setState(() => _stagger = v),
        ),
        _LabeledSlider(
          label: 'randomness',
          value: _gridRandomness,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => setState(() => _gridRandomness = v),
        ),
        _LabeledSlider(
          label: 'angle (deg)',
          value: _angle,
          min: -180.0,
          max: 180.0,
          onChanged: (v) => setState(() => _angle = v),
        ),
      ]);
    }
    if (const [
      _TransitionPreset.shatterSquare,
      _TransitionPreset.shatterTriangle,
      _TransitionPreset.shatterShard,
      _TransitionPreset.shatter3d,
    ].contains(_preset)) {
      items.addAll([
        _LabeledSlider(
          label: 'tileSize',
          value: _tileSize,
          min: 18.0,
          max: 80.0,
          onChanged: (v) => setState(() => _tileSize = v),
        ),
        _LabeledSlider(
          label: 'scatter',
          value: _scatter,
          min: 0.0,
          max: 240.0,
          onChanged: (v) => setState(() => _scatter = v),
        ),
        _LabeledSlider(
          label: 'minScale',
          value: _minScale,
          min: 0.0,
          max: 1.0,
          onChanged: (v) => setState(() {
            _minScale = v;
            if (_maxScale < v) _maxScale = v;
          }),
        ),
        _LabeledSlider(
          label: 'maxScale',
          value: _maxScale,
          min: 0.5,
          max: 2.0,
          onChanged: (v) => setState(() {
            _maxScale = v;
            if (_minScale > v) _minScale = v;
          }),
        ),
        _LabeledSlider(
          label: 'rotation (deg)',
          value: _rotation,
          min: 0.0,
          max: 180.0,
          onChanged: (v) => setState(() => _rotation = v),
        ),
        _LabeledSlider(
          label: 'stagger',
          value: _stagger,
          min: 0.0,
          max: 0.8,
          onChanged: (v) => setState(() => _stagger = v),
        ),
        if (_preset == .shatter3d) ...[
          Text('shape', style: Theme.of(context).textTheme.labelMedium),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in EcTransitionShatter3dShape.values)
                ChoiceChip(
                  label: Text(s.name),
                  selected: _shatter3dShape == s,
                  onSelected: (_) {
                    setState(() => _shatter3dShape = s);
                    _playForward();
                  },
                ),
            ],
          ),
          _LabeledSlider(
            label: 'depth',
            value: _depth,
            min: 0.0,
            max: 480.0,
            onChanged: (v) => setState(() => _depth = v),
          ),
          _LabeledSlider(
            label: 'solidifyRatio',
            value: _solidifyRatio,
            min: 0.0,
            max: 0.5,
            onChanged: (v) => setState(() => _solidifyRatio = v),
          ),
        ] else
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('scrimColor (theme contrast)'),
            subtitle: const Text(
              'Tint non-transparent fragments with colorScheme.onSurface',
            ),
            value: _shatterScrim,
            onChanged: (v) => setState(() => _shatterScrim = v),
          ),
      ]);
    }
    return items;
  }

  Widget _buildStage() {
    final transition = _buildTransition();
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        _StageBox(
          child: transition.build(
            context: context,
            animation: _curved!,
            origin: _origin,
            child: const _PreviewCard(
              title: 'EcTransition',
              subtitle: 'Zero per-frame widget rebuilds',
              colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
              icon: Icons.auto_awesome_rounded,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: .center,
          children: [
            FilledButton.icon(
              onPressed: _playForward,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Enter'),
            ),
            OutlinedButton.icon(
              onPressed: _playReverse,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Exit'),
            ),
            FilterChip(
              label: const Text('Loop'),
              selected: _looping,
              onSelected: (_) => _toggleLoop(),
            ),
          ],
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _LabeledSlider(
            label: 'Scrub progress (0.0 → 1.0)',
            value: _controller.value,
            min: 0.0,
            max: 1.0,
            onChanged: (v) {
              _stopLoop();
              _controller.value = v;
            },
          ),
        ),
        _CodeSnippetCard(code: _codeSnippet()),
      ],
    );
  }

  Widget _buildControls() => Column(
    crossAxisAlignment: .stretch,
    spacing: 12,
    children: [
      Text('Preset', style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final preset in _TransitionPreset.values)
            ChoiceChip(
              label: Text(preset.label),
              selected: _preset == preset,
              onSelected: (_) => _selectPreset(preset),
            ),
        ],
      ),
      Text('Origin', style: Theme.of(context).textTheme.titleSmall),
      _OriginPicker(
        selected: _origin,
        onChanged: (next) {
          setState(() => _origin = next);
          _playForward();
        },
      ),
      Text('Curve', style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (var i = 0; i < _curveOptions.length; i++)
            ChoiceChip(
              label: Text(_curveOptions[i].label),
              selected: _curveIndex == i,
              onSelected: (_) {
                setState(() {
                  _curveIndex = i;
                  _rebuildCurvedAnimation();
                });
                _playForward();
              },
            ),
        ],
      ),
      _LabeledSlider(
        label: 'Duration (ms)',
        value: _durationMs,
        min: 200,
        max: 3000,
        divisions: 28,
        onChanged: (v) => setState(() => _durationMs = v),
      ),
      const Divider(),
      Text('Parameters', style: Theme.of(context).textTheme.titleSmall),
      ..._parameterSliders(),
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 840) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: .start,
            spacing: 24,
            children: [
              Expanded(flex: 5, child: _buildStage()),
              Expanded(flex: 5, child: _buildControls()),
            ],
          ),
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 20,
          children: [_buildStage(), _buildControls()],
        ),
      );
    },
  );
}

// =============================================================================
// Tab 2: Dual-Side Card (EcTransitionCrossFade)
// =============================================================================

enum _CrossFadePreset {
  flip(
    '3D Flip',
    EcTransition.perspective(
      angle: 180.0,
      anchor: Alignment.center,
      translateFactor: 0.0,
      hideBack: true,
    ),
    null,
    true,
  ),
  cube(
    '3D Cube',
    EcTransition.perspective(
      angle: -90.0,
      perspective: 0.0012,
      oppositeOrigin: true,
    ),
    null,
    true,
  ),
  blurToWipe(
    'Blur → Wipe',
    EcTransition.blur(sigma: 12.0),
    EcTransition.wipe(parallaxFactor: 0.35, clipOverflow: 32.0),
    true,
  ),
  blurToCircle(
    'Blur → Circle',
    EcTransition.blur(sigma: 10.0),
    EcTransition.circularReveal(anchor: Alignment.center, clipOverflow: 32.0),
    true,
  ),
  shatterToFloat(
    'Shatter → Float',
    EcTransition.shatter(shape: .triangle, tileSize: 32.0),
    EcTransition.float(
      scale: 0.88,
      anchor: Alignment.center,
      fadeStrength: 1.0,
    ),
    true,
  ),
  slidePush('Slide Push', EcTransition.slide(), null, true);

  const _CrossFadePreset(
    this.label,
    this.first,
    this.second,
    this.oppositeOrigin,
  );

  final String label;
  final EcTransition first;
  final EcTransition? second;
  final bool oppositeOrigin;
}

enum _CustomSideEffect {
  fade('Fade', EcTransition.fade()),
  slide('Slide', EcTransition.slide()),
  float(
    'Zoom',
    EcTransition.float(
      scale: 0.85,
      anchor: Alignment.center,
      fadeStrength: 1.0,
    ),
  ),
  flip(
    '3D Flip',
    EcTransition.perspective(
      angle: 180.0,
      anchor: Alignment.center,
      translateFactor: 0.0,
      hideBack: true,
    ),
  ),
  wipe('Wipe', EcTransition.wipe(parallaxFactor: 0.3, clipOverflow: 32.0)),
  circle(
    'Circle',
    EcTransition.circularReveal(anchor: Alignment.center, clipOverflow: 32.0),
  ),
  pill('Pill', EcTransition.pillReveal(endRadius: 20.0, clipOverflow: 32.0)),
  curtain('Curtain', EcTransition.curtain(clipOverflow: 32.0)),
  blur('Blur', EcTransition.blur(sigma: 12.0)),
  shatterSquare(
    'Shatter □',
    EcTransition.shatter(shape: .square, tileSize: 34.0),
  ),
  shatterTriangle(
    'Shatter △',
    EcTransition.shatter(shape: .triangle, tileSize: 34.0),
  ),
  shatterShard(
    'Shatter Shard',
    EcTransition.shatter(shape: .shard, tileSize: 34.0),
  ),
  shatter3d('Shatter 3D', EcTransition.shatter3d(tileSize: 42.0));

  const _CustomSideEffect(this.label, this.transition);
  final String label;
  final EcTransition transition;
}

class _DualSideCardTab extends StatefulWidget {
  const _DualSideCardTab();

  @override
  State<_DualSideCardTab> createState() => _DualSideCardTabState();
}

class _DualSideCardTabState extends State<_DualSideCardTab> {
  _CrossFadePreset _preset = .flip;
  bool _useCustom = false;
  _CustomSideEffect _customFirst = .shatterTriangle;
  _CustomSideEffect _customSecond = .circle;
  AlignmentGeometry _origin = Alignment.centerLeft;
  bool _showSecond = false;
  bool _oppositeOrigin = true;
  bool _showShadow = true;
  double _durationMs = 1000.0;

  @override
  Widget build(BuildContext context) {
    final firstTransition = _useCustom
        ? _customFirst.transition
        : _preset.first;
    final secondTransition = _useCustom
        ? _customSecond.transition
        : _preset.second;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              _StageBox(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  onEnter: (_) => setState(() => _showSecond = true),
                  onExit: (_) => setState(() => _showSecond = false),
                  child: GestureDetector(
                    onTap: () => setState(() => _showSecond = !_showSecond),
                    child: SizedBox(
                      width: 340,
                      height: 220,
                      child: EcTransitionCrossFade(
                        showSecond: _showSecond,
                        firstTransition: firstTransition,
                        secondTransition: secondTransition,
                        origin: _origin,
                        oppositeOrigin: _oppositeOrigin,
                        duration: Duration(milliseconds: _durationMs.round()),
                        firstChild: _PreviewCard(
                          width: 340,
                          height: 220,
                          title: 'Front Face',
                          subtitle: 'Hover or tap to transition',
                          colors: const [Color(0xFF0EA5E9), Color(0xFF6366F1)],
                          icon: Icons.credit_card_rounded,
                          showShadow: _showShadow,
                          badge: 'Hover me',
                        ),
                        secondChild: _PreviewCard(
                          width: 340,
                          height: 220,
                          title: 'Back Face',
                          subtitle: 'Frame-locked: a + b == 1.0',
                          colors: const [Color(0xFFF97316), Color(0xFFEC4899)],
                          icon: Icons.verified_rounded,
                          showShadow: _showShadow,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: .center,
                children: [
                  FilledButton.icon(
                    onPressed: () => setState(() => _showSecond = !_showSecond),
                    icon: const Icon(Icons.flip_rounded),
                    label: Text(_showSecond ? 'Show Front' : 'Show Back'),
                  ),
                ],
              ),
              Text('Presets', style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in _CrossFadePreset.values)
                    ChoiceChip(
                      label: Text(preset.label),
                      selected: !_useCustom && _preset == preset,
                      onSelected: (_) => setState(() {
                        _useCustom = false;
                        _preset = preset;
                        _oppositeOrigin = preset.oppositeOrigin;
                        _showShadow = preset != .cube;
                      }),
                    ),
                  ChoiceChip(
                    label: const Text('Custom (Mix & Match)'),
                    selected: _useCustom,
                    onSelected: (_) => setState(() {
                      _useCustom = true;
                      _showShadow = true;
                    }),
                  ),
                ],
              ),
              Text(
                'EcTransitionCrossFade supports freely combining any two EcTransition effects (including compose/custom), not only these presets.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (_useCustom) ...[
                Text(
                  'Front exit (firstTransition)',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final fx in _CustomSideEffect.values)
                      ChoiceChip(
                        label: Text(fx.label),
                        selected: _customFirst == fx,
                        onSelected: (_) => setState(() => _customFirst = fx),
                      ),
                  ],
                ),
                Text(
                  'Back enter (secondTransition)',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final fx in _CustomSideEffect.values)
                      ChoiceChip(
                        label: Text(fx.label),
                        selected: _customSecond == fx,
                        onSelected: (_) => setState(() => _customSecond = fx),
                      ),
                  ],
                ),
              ],
              Text('Origin', style: Theme.of(context).textTheme.titleSmall),
              _OriginPicker(
                selected: _origin,
                onChanged: (next) => setState(() => _origin = next),
              ),
              _LabeledSlider(
                label: 'Duration (ms)',
                value: _durationMs,
                min: 200,
                max: 2000,
                divisions: 18,
                onChanged: (v) => setState(() => _durationMs = v),
              ),
              SwitchListTile(
                title: const Text('oppositeOrigin'),
                subtitle: const Text(
                  'Negate origin (-origin) for second child automatically',
                ),
                value: _oppositeOrigin,
                onChanged: (v) => setState(() => _oppositeOrigin = v),
              ),
              SwitchListTile(
                title: const Text('Show card shadow'),
                subtitle: const Text(
                  'Disabled by default for 3D Cube to avoid edge-on shadow slivers',
                ),
                value: _showShadow,
                onChanged: (v) => setState(() => _showShadow = v),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Tab 3: EcTransitionAnimated & EcTransitionPageRoute
// =============================================================================

enum _RouteSecondaryMode {
  auto('Auto'),
  none('None'),
  slideParallax('Slide 0.3'),
  blur('Blur'),
  float('Float');

  const _RouteSecondaryMode(this.label);
  final String label;
}

class _WidgetsAndRouteTab extends StatefulWidget {
  const _WidgetsAndRouteTab();

  @override
  State<_WidgetsAndRouteTab> createState() => _WidgetsAndRouteTabState();
}

class _WidgetsAndRouteTabState extends State<_WidgetsAndRouteTab> {
  bool _visible = true;
  bool _maintainState = true;
  AlignmentGeometry _origin = Alignment.centerLeft;
  _TransitionPreset _preset = .wipe;
  AlignmentGeometry _routeOrigin = Alignment.centerRight;
  _RouteSecondaryMode _secondaryMode = .auto;
  double _durationMs = 1000.0;

  EcTransition _selectedTransition() => switch (_preset) {
    .wipe => const EcTransition.wipe(parallaxFactor: 0.35, clipOverflow: 24.0),
    .pillReveal => const EcTransition.pillReveal(
      endRadius: 20.0,
      clipOverflow: 24.0,
    ),
    .circularReveal => const EcTransition.circularReveal(clipOverflow: 24.0),
    .curtain => const EcTransition.curtain(clipOverflow: 24.0),
    .blur => const EcTransition.blur(),
    .slide => const EcTransition.slide(),
    .arc => const EcTransition.arc(angle: 6.0),
    .shatterTriangle => const EcTransition.shatter(
      shape: .triangle,
      tileSize: 32.0,
    ),
    .shatter3d => const EcTransition.shatter3d(tileSize: 42.0),
    _ => const EcTransition.float(anchor: Alignment.center),
  };

  EcTransition _transitionForPreset(
    _TransitionPreset preset,
    ColorScheme scheme,
  ) {
    final shatterScrim = scheme.onSurface.withValues(
      alpha: scheme.brightness == .dark ? 0.16 : 0.18,
    );
    return switch (preset) {
      .slide => const EcTransition.slide(),
      .float => const EcTransition.float(scale: 0.9),
      .zoom => const EcTransition.float(
        scale: 0.85,
        anchor: Alignment.center,
        fadeStrength: 1.0,
      ),
      .fade => const EcTransition.fade(),
      .stretch => const EcTransition.stretch(),
      .perspective => const EcTransition.perspective(angle: 20.0),
      .cube => const EcTransition.perspective(
        angle: -90.0,
        perspective: 0.0012,
        oppositeOrigin: true,
      ),
      .flip => const EcTransition.perspective(
        angle: 180.0,
        anchor: Alignment.center,
        translateFactor: 0.0,
        hideBack: true,
      ),
      .tilt => const EcTransition.perspective(
        angle: 24.0,
        scale: 0.94,
        rotationAxis: .horizontal,
        anchor: Alignment.bottomCenter,
        translateFactor: 0.25,
        fadeStrength: 1.0,
      ),
      .rotate => const EcTransition.rotate(angle: 8.0),
      .wipe => const EcTransition.wipe(),
      .parallax => const EcTransition.wipe(parallaxFactor: 0.35),
      .circularReveal => const EcTransition.circularReveal(
        anchor: Alignment.center,
      ),
      .pillReveal => const EcTransition.pillReveal(),
      .curtain => const EcTransition.curtain(),
      .gridReveal => const EcTransition.gridReveal(),
      .blur => const EcTransition.blur(sigma: 14.0, scale: 1.05),
      .skew => const EcTransition.skew(),
      .arc => const EcTransition.arc(angle: 6.0),
      .shatterSquare => EcTransition.shatter(
        shape: .square,
        tileSize: 48.0,
        scatter: 160.0,
        clipOverflow: 0.0,
        scrimColor: shatterScrim,
      ),
      .shatterTriangle => EcTransition.shatter(
        shape: .triangle,
        tileSize: 48.0,
        scatter: 160.0,
        clipOverflow: 0.0,
        scrimColor: shatterScrim,
      ),
      .shatterShard => EcTransition.shatter(
        shape: .shard,
        tileSize: 48.0,
        scatter: 160.0,
        clipOverflow: 0.0,
        scrimColor: shatterScrim,
      ),
      .shatter3d => const EcTransition.shatter3d(
        tileSize: 52.0,
        scatter: 140.0,
        depth: 260.0,
        clipOverflow: 0.0,
      ),
      .composeBlurZoom => const EcTransition.compose([
        EcTransition.blur(sigma: 10.0, fadeStrength: 0.0),
        EcTransition.float(
          scale: 0.9,
          anchor: Alignment.center,
          fadeStrength: 1.0,
        ),
      ]),
    };
  }

  EcTransition _secondaryForPreset(_TransitionPreset preset) =>
      switch (_secondaryMode) {
        .auto => switch (preset) {
          .slide => const EcTransition.slide(translateFactor: 0.3),
          .cube => const EcTransition.perspective(
            angle: -90.0,
            perspective: 0.0012,
            oppositeOrigin: true,
          ),
          .flip => const EcTransition.perspective(
            angle: 180.0,
            anchor: Alignment.center,
            translateFactor: 0.0,
            hideBack: true,
          ),
          _ => const EcTransition.none(),
        },
        .none => const EcTransition.none(),
        .slideParallax => const EcTransition.slide(translateFactor: 0.3),
        .blur => const EcTransition.blur(sigma: 8.0, fadeStrength: 0.4),
        .float => const EcTransition.float(
          scale: 0.94,
          anchor: Alignment.center,
          fadeStrength: 0.3,
        ),
      };

  void _pushRoute(BuildContext context, _TransitionPreset preset) {
    final scheme = Theme.of(context).colorScheme;
    final primary = _transitionForPreset(preset, scheme);
    final secondary = _secondaryForPreset(preset);
    final isShatter = const [
      _TransitionPreset.shatterSquare,
      _TransitionPreset.shatterTriangle,
      _TransitionPreset.shatterShard,
      _TransitionPreset.shatter3d,
    ].contains(preset);
    Navigator.of(context).push(
      EcTransitionPageRoute<void>(
        transition: primary,
        secondaryTransition: secondary,
        origin: _routeOrigin,
        transitionDuration: Duration(milliseconds: _durationMs.round()),
        barrierColor: isShatter
            ? scheme.scrim.withValues(
                alpha: scheme.brightness == .dark ? 0.45 : 0.18,
              )
            : null,
        builder: (routeContext) => Scaffold(
          appBar: AppBar(title: Text(preset.label)),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: .min,
                spacing: 20,
                children: [
                  _PreviewCard(
                    width: 340,
                    height: 210,
                    title: preset.label,
                    subtitle:
                        'origin: ${_originLabel(_routeOrigin)} · secondary: ${_secondaryMode.label}',
                    colors: const [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                    icon: Icons.layers_rounded,
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(routeContext).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Pop Route'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final widgetPresets = const [
      _TransitionPreset.wipe,
      _TransitionPreset.pillReveal,
      _TransitionPreset.circularReveal,
      _TransitionPreset.curtain,
      _TransitionPreset.blur,
      _TransitionPreset.slide,
      _TransitionPreset.arc,
      _TransitionPreset.shatterTriangle,
      _TransitionPreset.shatter3d,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(
                'EcTransitionAnimated',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              _StageBox(
                child: EcTransitionAnimated(
                  visible: _visible,
                  maintainState: _maintainState,
                  origin: _origin,
                  transition: _selectedTransition(),
                  duration: Duration(milliseconds: _durationMs.round()),
                  child: const _StatefulDemoBadge(),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: .center,
                children: [
                  FilledButton(
                    onPressed: () => setState(() => _visible = !_visible),
                    child: Text(_visible ? 'Hide Panel' : 'Show Panel'),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in widgetPresets)
                    ChoiceChip(
                      label: Text(preset.label),
                      selected: _preset == preset,
                      onSelected: (_) => setState(() => _preset = preset),
                    ),
                ],
              ),
              _OriginPicker(
                selected: _origin,
                onChanged: (next) => setState(() => _origin = next),
              ),
              SwitchListTile(
                title: const Text('maintainState'),
                subtitle: const Text(
                  'Keep counter state while hidden (Offstage) vs unmount',
                ),
                value: _maintainState,
                onChanged: (v) => setState(() => _maintainState = v),
              ),
              _LabeledSlider(
                label: 'Duration (ms) — Widget & Route',
                value: _durationMs,
                min: 200,
                max: 2000,
                divisions: 18,
                onChanged: (v) => setState(() => _durationMs = v),
              ),
              const Divider(),
              Text(
                'EcTransitionPageRoute / EcTransitionPage (All Effects)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('Origin', style: Theme.of(context).textTheme.titleSmall),
              _OriginPicker(
                selected: _routeOrigin,
                onChanged: (next) => setState(() => _routeOrigin = next),
              ),
              Text(
                'Secondary transition',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final mode in _RouteSecondaryMode.values)
                    ChoiceChip(
                      label: Text(mode.label),
                      selected: _secondaryMode == mode,
                      onSelected: (_) => setState(() => _secondaryMode = mode),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _TransitionPreset.values)
                    FilledButton.tonal(
                      onPressed: () => _pushRoute(context, preset),
                      child: Text(preset.label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatefulDemoBadge extends StatefulWidget {
  const _StatefulDemoBadge();

  @override
  State<_StatefulDemoBadge> createState() => _StatefulDemoBadgeState();
}

class _StatefulDemoBadgeState extends State<_StatefulDemoBadge> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => Container(
    width: 300,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF0EA5E9)],
      ),
    ),
    child: Column(
      mainAxisSize: .min,
      spacing: 12,
      children: [
        Text(
          'Counter: $_count',
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        FilledButton.tonal(
          onPressed: () => setState(() => _count++),
          child: const Text('Increment'),
        ),
      ],
    ),
  );
}
