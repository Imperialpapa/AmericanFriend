import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:eng_friend/core/theme/app_colors.dart';

/// Alex — abstract pebble mascot.
///
/// Body is an asymmetric blob (per-corner elliptical radii), with a sage
/// gradient, soft highlight, optional mustard cheek blush, and per-emotion
/// decorations. No mouth, no gender cues.
///
/// Motion: idle breathing + blinks, thinking dots bounce, celebrate sparkle
/// twinkles, [speaking] adds a rhythmic hop (Alex has no mouth). Emotion
/// changes morph smoothly. Off when [animate] is false or the system
/// "reduce motion" setting is on.
///
/// The loop runs for as long as Alex is thinking or speaking. Otherwise it stops
/// a few seconds after the last change and Alex only blinks now and then: an
/// endless loop redraws the chat screen at 60–120 fps for as long as it is open.
enum AlexEmotion { calm, thinking, celebrate, listening }

class AlexAvatar extends StatefulWidget {
  final double size;
  final AlexEmotion emotion;

  /// Rhythmic hop while Alex's reply is being read aloud.
  final bool speaking;

  /// Off for small avatars repeated many times (message list) — keeps the
  /// screen from running a ticker per bubble.
  final bool animate;

  const AlexAvatar({
    super.key,
    this.size = 64,
    this.emotion = AlexEmotion.calm,
    this.speaking = false,
    this.animate = true,
  });

  @override
  State<AlexAvatar> createState() => _AlexAvatarState();
}

class _AlexAvatarState extends State<AlexAvatar> with TickerProviderStateMixin {
  // Every periodic effect runs an integer number of cycles per loop, so the
  // wrap-around is seamless: breath ×1, dots ×4, sparkle ×2, hop ×12.
  static const _loopDuration = Duration(milliseconds: 4800);
  static const _morphDuration = Duration(milliseconds: 350);

  /// Loops to run after a change before resting.
  static const _idleLoops = 2;

  /// Blinks while resting. Two alternating gaps so it does not look metronomic.
  static const _restBlinkDuration = Duration(milliseconds: 290);
  static const _restBlinkGaps = [
    Duration(milliseconds: 3200),
    Duration(milliseconds: 5400),
  ];

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: _loopDuration,
  )..addStatusListener(_onLoopStatus);
  late final AnimationController _restBlink = AnimationController(
    vsync: this,
    duration: _restBlinkDuration,
  )..addStatusListener(_onRestBlinkStatus);
  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: _morphDuration,
    value: 1,
  );

  late _Mood _fromMood = _moodFor(widget.emotion);
  late AlexEmotion _fromEmotion = widget.emotion;

  bool _motionAllowed = false;
  int _finishedLoops = 0;
  int _restBlinks = 0;
  Timer? _restBlinkTimer;

  bool get _busy =>
      widget.speaking || widget.emotion == AlexEmotion.thinking;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = widget.animate && !MediaQuery.disableAnimationsOf(context);
    _restartMotion();
  }

  @override
  void didUpdateWidget(AlexAvatar old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate ||
        old.emotion != widget.emotion ||
        old.speaking != widget.speaking) {
      _motionAllowed =
          widget.animate && !MediaQuery.disableAnimationsOf(context);
      _restartMotion();
    }
    if (old.emotion != widget.emotion) {
      // Morph from wherever the previous morph currently is, not its target.
      _fromMood = _currentMood(old.emotion);
      _fromEmotion = old.emotion;
      if (_motionAllowed) {
        _morph.forward(from: 0);
      } else {
        _morph.value = 1;
      }
    }
  }

  void _restartMotion() {
    _restBlinkTimer?.cancel();
    if (_motionAllowed) {
      _finishedLoops = 0;
      if (!_loop.isAnimating) _loop.forward(from: 0);
    } else {
      _loop
        ..stop()
        ..value = 0;
      _restBlink
        ..stop()
        ..value = 0;
      _morph.value = 1;
    }
  }

  /// Every effect is back at its neutral position at the end of a loop, so this
  /// is where the motion can stop without a jump.
  void _onLoopStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _finishedLoops++;
    if (_busy || _finishedLoops < _idleLoops) {
      _loop.forward(from: 0);
    } else {
      _scheduleRestBlink();
    }
  }

  void _scheduleRestBlink() {
    _restBlinkTimer?.cancel();
    final gap = _restBlinkGaps[_restBlinks++ % _restBlinkGaps.length];
    _restBlinkTimer = Timer(gap, () => _restBlink.forward(from: 0));
  }

  void _onRestBlinkStatus(AnimationStatus status) {
    // A change during the blink may have restarted the loop, which has its own.
    if (status == AnimationStatus.completed && !_loop.isAnimating) {
      _scheduleRestBlink();
    }
  }

  @override
  void dispose() {
    _restBlinkTimer?.cancel();
    _restBlink.dispose();
    _loop.dispose();
    _morph.dispose();
    super.dispose();
  }

  double get _morphT => Curves.easeOutCubic.transform(_morph.value);

  _Mood _currentMood(AlexEmotion target) =>
      _Mood.lerp(_fromMood, _moodFor(target), _morphT);

  /// 0→1 for the decoration of [e] while morphing into it, 1→0 while leaving.
  double _presence(AlexEmotion e) {
    final t = _morphT;
    final toward = widget.emotion == e ? t : 0.0;
    final away = _fromEmotion == e ? 1 - t : 0.0;
    return math.max(toward, away);
  }

  @override
  Widget build(BuildContext context) {
    final avatar = AnimatedBuilder(
      animation: Listenable.merge([_loop, _morph, _restBlink]),
      builder: (context, _) => _paint(context, _loop.value),
    );
    // Its own layer, so a moving Alex does not repaint the screen around it.
    return widget.animate ? RepaintBoundary(child: avatar) : avatar;
  }

  Widget _paint(BuildContext context, double t) {
    final size = widget.size;
    final palette = KFPalette.of(context);
    final mood = _currentMood(widget.emotion);
    final moving = _motionAllowed;

    final breath = moving ? math.sin(2 * math.pi * t) : 0.0;
    final hop = moving && widget.speaking
        ? math.sin(math.pi * ((12 * t) % 1)).abs()
        : 0.0;
    final restBlink = 1 - (2 * _restBlink.value - 1).abs();
    final blink = moving ? math.max(_blinkAmount(t), restBlink) : 0.0;

    final eyeWidth = math.max(3.0, size * 0.09);
    final eyeHeight = math.max(1.0, mood.eyeHeight * (1 - 0.85 * blink));
    final eyeGap = size * mood.eyeGap;
    final blushSize = size * 0.12;

    final sparkle = _presence(AlexEmotion.celebrate);
    final dots = _presence(AlexEmotion.thinking);

    // Breathing: stretch up / narrow slightly, anchored at the bottom.
    // Hop: lift + squash on landing.
    final scaleY = 1 + 0.025 * breath + 0.04 * hop;
    final scaleX = 1 - 0.012 * breath - 0.02 * hop;
    final lift = -size * 0.06 * hop;

    return Transform.rotate(
      angle: mood.tilt * math.pi / 180,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Drop shadow (below the body) — shrinks a little while hopping
            Positioned(
              left: size * (0.12 + 0.06 * hop),
              right: size * (0.12 + 0.06 * hop),
              bottom: -size * 0.02,
              height: size * 0.08,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.04),
                  boxShadow: [
                    BoxShadow(
                      color: palette.sageDeep.withValues(
                        alpha: 0.18 * (1 - 0.4 * hop),
                      ),
                      blurRadius: 6,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),

            Positioned.fill(
              child: Transform.translate(
                offset: Offset(0, lift),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Body — asymmetric blob with sage gradient
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: _bodyRadius(mood, size),
                            gradient: LinearGradient(
                              begin: const Alignment(-0.2, -1),
                              end: const Alignment(0.6, 1),
                              colors: [palette.sage, palette.sageDeep],
                            ),
                          ),
                        ),
                      ),

                      // Soft top-left highlight — plain ellipse with alpha
                      Positioned(
                        top: size * 0.14,
                        left: size * 0.18,
                        width: size * 0.28,
                        height: size * 0.22,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0x59FFFFFF),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),

                      // Eyes
                      Positioned(
                        top: size * 0.46 - eyeHeight / 2,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _eye(eyeWidth, eyeHeight, mood.eyeCorner),
                              SizedBox(width: eyeGap),
                              _eye(eyeWidth, eyeHeight, mood.eyeCorner),
                            ],
                          ),
                        ),
                      ),

                      // Mustard cheek blush
                      if (mood.blush > 0) ...[
                        Positioned(
                          top: size * 0.58,
                          left: size * 0.14,
                          child: _blush(blushSize, mood.blush, palette.mustard),
                        ),
                        Positioned(
                          top: size * 0.58,
                          right: size * 0.14,
                          child: _blush(blushSize, mood.blush, palette.mustard),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Celebrate sparkle (top-right) — twinkles
            if (sparkle > 0)
              Positioned(
                top: -size * 0.12,
                right: -size * 0.08,
                width: size * 0.22,
                height: size * 0.22,
                child: Opacity(
                  opacity: sparkle,
                  child: Transform.rotate(
                    angle: moving ? 2 * math.pi * t : 0,
                    child: Transform.scale(
                      scale:
                          sparkle *
                          (moving ? 0.85 + 0.2 * math.sin(4 * math.pi * t) : 1),
                      child: CustomPaint(
                        painter: _SparklePainter(palette.mustard),
                      ),
                    ),
                  ),
                ),
              ),

            // Thinking dots (top-right) — bounce one after another
            if (dots > 0)
              Positioned(
                top: -size * 0.14,
                right: -size * 0.18,
                child: Opacity(
                  opacity: dots,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, alpha) in const [
                        (0, 0.5),
                        (1, 0.7),
                        (2, 1.0),
                      ]) ...[
                        if (i > 0) const SizedBox(width: 3),
                        Transform.translate(
                          offset: Offset(
                            0,
                            moving ? -size * 0.05 * _dotBounce(t, i) : 0,
                          ),
                          child: _thinkingDot(size * 0.06, alpha, palette.sage),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Two blinks per loop at uneven gaps (≈1.4s, then ≈2.7s later) so it does
  /// not look metronomic. Each lasts ~150ms.
  static double _blinkAmount(double t) {
    const width = 0.03;
    for (final at in const [0.30, 0.86]) {
      final d = (t - at).abs();
      if (d < width) return 1 - d / width;
    }
    return 0;
  }

  /// 4 bounces per loop, each dot a beat behind the previous one.
  static double _dotBounce(double t, int i) {
    final phase = (4 * t - i * 0.15) % 1;
    return phase < 0.4 ? math.sin(math.pi * phase / 0.4) : 0;
  }

  Widget _eye(double w, double h, double corner) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xFF1A2420),
        borderRadius: BorderRadius.circular(corner),
      ),
    );
  }

  Widget _blush(double size, double opacity, Color color) {
    return Container(
      width: size,
      height: size * 0.7,
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity * 0.45),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _thinkingDot(double size, double opacity, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }

  /// Per-corner elliptical radii to produce an asymmetric blob.
  /// Mirrors the CSS `border-radius: a% b% c% d% / e% f% g% h%` syntax.
  BorderRadius _bodyRadius(_Mood m, double s) {
    final r = m.bodyRadius;
    return BorderRadius.only(
      topLeft: Radius.elliptical(s * r.tlX, s * r.tlY),
      topRight: Radius.elliptical(s * r.trX, s * r.trY),
      bottomRight: Radius.elliptical(s * r.brX, s * r.brY),
      bottomLeft: Radius.elliptical(s * r.blX, s * r.blY),
    );
  }

  static _Mood _moodFor(AlexEmotion e) {
    switch (e) {
      case AlexEmotion.calm:
        return const _Mood(
          bodyRadius: _BodyRadius(
            0.58,
            0.50,
            0.42,
            0.55,
            0.55,
            0.45,
            0.45,
            0.50,
          ),
          eyeHeight: 6,
          eyeGap: 0.42,
          eyeCorner: 999,
          blush: 0.9,
          tilt: 0,
        );
      case AlexEmotion.thinking:
        return const _Mood(
          bodyRadius: _BodyRadius(
            0.55,
            0.45,
            0.45,
            0.60,
            0.60,
            0.40,
            0.40,
            0.55,
          ),
          eyeHeight: 3,
          eyeGap: 0.36,
          eyeCorner: 2,
          blush: 0.4,
          tilt: -6,
        );
      case AlexEmotion.celebrate:
        return const _Mood(
          bodyRadius: _BodyRadius(
            0.60,
            0.60,
            0.40,
            0.40,
            0.50,
            0.60,
            0.50,
            0.40,
          ),
          eyeHeight: 8,
          eyeGap: 0.44,
          eyeCorner: 999,
          blush: 1.0,
          tilt: 4,
        );
      case AlexEmotion.listening:
        return const _Mood(
          bodyRadius: _BodyRadius(
            0.55,
            0.55,
            0.45,
            0.45,
            0.50,
            0.50,
            0.50,
            0.50,
          ),
          eyeHeight: 7,
          eyeGap: 0.42,
          eyeCorner: 999,
          blush: 0.7,
          tilt: 0,
        );
    }
  }
}

class _Mood {
  final _BodyRadius bodyRadius;
  final double eyeHeight;
  final double eyeGap;
  final double eyeCorner;
  final double blush;
  final double tilt;

  const _Mood({
    required this.bodyRadius,
    required this.eyeHeight,
    required this.eyeGap,
    required this.eyeCorner,
    required this.blush,
    required this.tilt,
  });

  static _Mood lerp(_Mood a, _Mood b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    return _Mood(
      bodyRadius: _BodyRadius.lerp(a.bodyRadius, b.bodyRadius, t),
      eyeHeight: lerpDouble(a.eyeHeight, b.eyeHeight, t)!,
      eyeGap: lerpDouble(a.eyeGap, b.eyeGap, t)!,
      // 999 → 2 linearly would stay fully round until the very end; the eye is
      // at most ~8px tall, so clamp first.
      eyeCorner: lerpDouble(
        math.min(a.eyeCorner, 6),
        math.min(b.eyeCorner, 6),
        t,
      )!,
      blush: lerpDouble(a.blush, b.blush, t)!,
      tilt: lerpDouble(a.tilt, b.tilt, t)!,
    );
  }
}

class _BodyRadius {
  final double tlX, tlY, trX, trY, brX, brY, blX, blY;
  const _BodyRadius(
    this.tlX,
    this.tlY,
    this.trX,
    this.trY,
    this.brX,
    this.brY,
    this.blX,
    this.blY,
  );

  static _BodyRadius lerp(_BodyRadius a, _BodyRadius b, double t) {
    double l(double x, double y) => lerpDouble(x, y, t)!;
    return _BodyRadius(
      l(a.tlX, b.tlX),
      l(a.tlY, b.tlY),
      l(a.trX, b.trX),
      l(a.trY, b.trY),
      l(a.brX, b.brX),
      l(a.brY, b.brY),
      l(a.blX, b.blX),
      l(a.blY, b.blY),
    );
  }
}

class _SparklePainter extends CustomPainter {
  final Color color;
  _SparklePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.6, h * 0.4)
      ..lineTo(w, h * 0.5)
      ..lineTo(w * 0.6, h * 0.6)
      ..lineTo(w * 0.5, h)
      ..lineTo(w * 0.4, h * 0.6)
      ..lineTo(0, h * 0.5)
      ..lineTo(w * 0.4, h * 0.4)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.color != color;
}
