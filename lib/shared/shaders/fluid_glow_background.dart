import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Default music-red ambient palette used when fewer than
/// four colors are provided.
const _defaultPalette = <Color>[
  Color(0xFFE11D48),
  Color(0xFF9B1432),
  Color(0xFF4A0E1C),
  Color(0xFF1C1C1E),
];

/// GPU-accelerated 4-color organic mesh-gradient background powered by
/// `shaders/fluid_glow.frag`.
///
/// Automatically falls back to a static [LinearGradient] when [reducedMotion]
/// is `true` or the shader asset cannot be compiled. Immediately stops its
/// internal [Ticker] whenever [animate] is `false`, [reducedMotion] is `true`,
/// or the app is not in [AppLifecycleState.resumed].
class FluidGlowBackground extends StatefulWidget {
  const FluidGlowBackground({
    super.key,
    required this.palette,
    required this.animate,
    required this.reducedMotion,
    this.programOverride,
    this.programLoader,
    this.child,
  });

  /// Key attached to the static [LinearGradient] fallback [DecoratedBox].
  static const fallbackGradientKey = ValueKey<String>(
    'fluid_glow_fallback_gradient',
  );

  /// Key attached to the shader-backed [CustomPaint].
  static const shaderPaintKey = ValueKey<String>('fluid_glow_shader_paint');

  final List<Color> palette;
  final bool animate;
  final bool reducedMotion;
  final FragmentProgram? programOverride;

  /// Optional shader asset loader (defaults to loading
  /// `shaders/fluid_glow.frag` via [FragmentProgram.fromAsset]).
  final Future<FragmentProgram> Function()? programLoader;
  final Widget? child;

  @override
  State<FluidGlowBackground> createState() => FluidGlowBackgroundState();
}

@visibleForTesting
class FluidGlowBackgroundState extends State<FluidGlowBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _cycleDuration = Duration(seconds: 60);

  late final AnimationController _controller;
  FragmentProgram? _program;
  FragmentShader? _shader;
  bool _loadingProgram = false;
  bool _loadFailed = false;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  @visibleForTesting
  bool get isTickerActive => _controller.isAnimating;

  bool get _isVisible => _lifecycleState == AppLifecycleState.resumed;

  bool get _canRenderShader =>
      !widget.reducedMotion && _program != null && _shader != null;

  bool get _shouldAnimate => _canRenderShader && widget.animate && _isVisible;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycleDuration);
    _lifecycleState =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);

    final override = widget.programOverride;
    if (override != null) {
      _installProgram(override);
    } else if (!widget.reducedMotion) {
      unawaited(_loadShaderAsset());
    }
    _syncAnimation();
  }

  void _installProgram(FragmentProgram? program) {
    _shader?.dispose();
    _shader = null;
    _program = program;
    if (program != null) {
      _shader = program.fragmentShader();
      _loadFailed = false;
    }
  }

  Future<void> _loadShaderAsset() async {
    if (_loadingProgram || _program != null || _loadFailed) return;
    _loadingProgram = true;
    try {
      final loader =
          widget.programLoader ??
          () => FragmentProgram.fromAsset('shaders/fluid_glow.frag');
      final loaded = await loader();
      if (!mounted) return;
      if (widget.programOverride != null) return;
      setState(() {
        _installProgram(loaded);
      });
      _syncAnimation();
    } catch (err) {
      if (!mounted) return;
      debugPrint('FluidGlowBackground: shader fallback ($err)');
      setState(() {
        _loadFailed = true;
      });
    } finally {
      _loadingProgram = false;
    }
  }

  void _syncAnimation() {
    if (_shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant FluidGlowBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.programOverride != oldWidget.programOverride) {
      final override = widget.programOverride;
      if (override != null) {
        _installProgram(override);
      } else {
        _installProgram(null);
        _loadFailed = false;
        if (!widget.reducedMotion) {
          unawaited(_loadShaderAsset());
        }
      }
    } else if ((oldWidget.programLoader != widget.programLoader ||
            (oldWidget.reducedMotion && !widget.reducedMotion)) &&
        _program == null &&
        widget.programOverride == null &&
        !widget.reducedMotion) {
      if (oldWidget.programLoader != widget.programLoader) {
        _loadFailed = false;
      }
      if (!_loadFailed) {
        unawaited(_loadShaderAsset());
      }
    }
    _syncAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _shader?.dispose();
    super.dispose();
  }

  List<Color> _normalizedPalette() {
    if (widget.palette.isEmpty) {
      return _defaultPalette;
    }
    if (widget.palette.length >= 4) {
      return widget.palette.sublist(0, 4);
    }
    return List<Color>.generate(
      4,
      (index) => widget.palette[index % widget.palette.length],
      growable: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = _normalizedPalette();
    final child = widget.child;

    if (!_canRenderShader) {
      return DecoratedBox(
        key: FluidGlowBackground.fallbackGradientKey,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            key: FluidGlowBackground.shaderPaintKey,
            painter: _FluidGlowPainter(
              shader: _shader!,
              palette: colors,
              progress: _controller,
            ),
          ),
        ),
        ?child,
      ],
    );
  }
}

class _FluidGlowPainter extends CustomPainter {
  _FluidGlowPainter({
    required this.shader,
    required this.palette,
    required this.progress,
  }) : super(repaint: progress);

  final FragmentShader shader;
  final List<Color> palette;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final phase = progress.value * 2.0 * math.pi;

    var idx = 0;
    shader.setFloat(idx++, size.width);
    shader.setFloat(idx++, size.height);
    shader.setFloat(idx++, phase);
    for (final color in palette) {
      shader.setFloat(idx++, color.r);
      shader.setFloat(idx++, color.g);
      shader.setFloat(idx++, color.b);
      shader.setFloat(idx++, color.a);
    }

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _FluidGlowPainter oldDelegate) {
    if (!identical(oldDelegate.shader, shader) ||
        !identical(oldDelegate.progress, progress)) {
      return true;
    }
    for (var i = 0; i < 4; i++) {
      if (oldDelegate.palette[i] != palette[i]) {
        return true;
      }
    }
    return false;
  }
}
