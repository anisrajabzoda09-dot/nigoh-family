// Файл: намуди зимистона — танҳо дар моҳи декабр барф меборад, ва дар рӯзҳои аввали январ
// табрики Соли нав бо мушакбозӣ як бор нишон дода мешавад.

import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';

/// Соати фасл (дар тестҳо иваз мешавад).
DateTime Function() seasonClock = DateTime.now;

/// Дар тестҳои widget аниматсияи беохир pumpAndSettle-ро қатъ мекунад — он ҷо хомӯш аст.
bool seasonalEnabled = !Platform.environment.containsKey('FLUTTER_TEST');

/// Оё ҳоло моҳи декабр аст (намуди Соли нав).
bool get isDecember => seasonClock().month == DateTime.december;

/// Оё вақти табрики Соли нав аст (1–7 январ).
bool get isNewYearWeek {
  final now = seasonClock();
  return now.month == DateTime.january && now.day <= 7;
}

/// Барфи нарм дар болои барнома — танҳо дар декабр, ба ламс халал намерасонад.
class WinterOverlay extends StatelessWidget {
  const WinterOverlay({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!seasonalEnabled || !isDecember || reduced) return child;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        child,
        const Positioned.fill(
          child: IgnorePointer(child: ExcludeSemantics(child: Snowfall())),
        ),
      ],
    );
  }
}

class _Flake {
  _Flake(math.Random r) {
    reset(r, initial: true);
  }
  late double x, y, radius, speed, drift, phase, opacity;

  void reset(math.Random r, {bool initial = false}) {
    x = r.nextDouble();
    y = initial ? r.nextDouble() : -0.05;
    radius = 1.2 + r.nextDouble() * 2.6;
    speed = 0.018 + r.nextDouble() * 0.035; // қисми экран дар сония
    drift = 0.004 + r.nextDouble() * 0.012;
    phase = r.nextDouble() * math.pi * 2;
    opacity = 0.35 + r.nextDouble() * 0.45;
  }
}

/// Барфборӣ: ~36 барфак, оҳиста ва сабук (батареяро кам сарф мекунад).
class Snowfall extends StatefulWidget {
  const Snowfall({super.key, this.count = 36});
  final int count;

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  final _random = math.Random(2026);
  late final List<_Flake> _flakes = List.generate(
    widget.count,
    (_) => _Flake(_random),
  );
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  Duration _last = Duration.zero;
  final _clock = Stopwatch()..start();

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _step() {
    final now = _clock.elapsed;
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    final t = now.inMilliseconds / 1000.0;
    for (final f in _flakes) {
      f.y += f.speed * dt;
      f.x += math.sin(t * 0.8 + f.phase) * f.drift * dt;
      if (f.y > 1.05) f.reset(_random);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ticker,
    builder: (_, _) {
      _step();
      return CustomPaint(painter: _SnowPainter(_flakes), size: Size.infinite);
    },
  );
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes);
  final List<_Flake> flakes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final f in flakes) {
      paint.color = Colors.white.withValues(alpha: f.opacity);
      final c = Offset(f.x * size.width, f.y * size.height);
      canvas.drawCircle(c, f.radius, paint);
      // Ҳалқаи нозуки кабуд, то барф дар заминаи сафед ҳам намоён бошад.
      paint.color = const Color(0xFF7FA6FF).withValues(alpha: f.opacity * .35);
      canvas.drawCircle(
        c,
        f.radius + .8,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7,
      );
      paint.style = PaintingStyle.fill;
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) => true;
}

/// Табрики Соли нав: дар ҳафтаи аввали январ як бор дар сол, бо мушакбозӣ.
class NewYearGate extends StatefulWidget {
  const NewYearGate({super.key, required this.child});
  final Widget child;

  static String prefKey(int year) => 'nigoh.new_year.$year';

  @override
  State<NewYearGate> createState() => _NewYearGateState();
}

class _NewYearGateState extends State<NewYearGate> {
  bool show = false;
  late final int year = seasonClock().year;

  @override
  void initState() {
    super.initState();
    if (seasonalEnabled && isNewYearWeek) _check();
  }

  Future<void> _check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(NewYearGate.prefKey(year)) == true) return;
      if (mounted) setState(() => show = true);
    } catch (_) {}
  }

  Future<void> _close() async {
    setState(() => show = false);
    try {
      await (await SharedPreferences.getInstance()).setBool(
        NewYearGate.prefKey(year),
        true,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    children: [
      widget.child,
      if (show)
        Positioned.fill(
          child: NewYearGreeting(year: year, onClose: _close),
        ),
    ],
  );
}

/// Экрани табрик: «Соли нав муборак!», рақами сол ва мушакҳо.
class NewYearGreeting extends StatefulWidget {
  const NewYearGreeting({super.key, required this.year, required this.onClose});
  final int year;
  final VoidCallback onClose;

  @override
  State<NewYearGreeting> createState() => _NewYearGreetingState();
}

class _NewYearGreetingState extends State<NewYearGreeting>
    with TickerProviderStateMixin {
  late final AnimationController intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();
  late final AnimationController fireworks = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(count: 4);

  @override
  void dispose() {
    intro.dispose();
    fireworks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Theme(
      data: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      child: Material(
        key: const ValueKey('new-year-greeting'),
        color: const Color(0xFF080C24),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -.3),
                    radius: 1.1,
                    colors: [Color(0xFF2A2F8F), Color(0xFF080C24)],
                  ),
                ),
              ),
            ),
            if (!reduced)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: fireworks,
                  builder: (_, _) =>
                      CustomPaint(painter: _FireworksPainter(fireworks.value)),
                ),
              ),
            const Positioned.fill(
              child: IgnorePointer(child: Snowfall(count: 24)),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: FadeTransition(
                    opacity: CurvedAnimation(
                      parent: intro,
                      curve: Curves.easeOut,
                    ),
                    child: ScaleTransition(
                      scale: Tween(begin: .82, end: 1.0).animate(
                        CurvedAnimation(
                          parent: intro,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🎄', style: TextStyle(fontSize: 72)),
                          const SizedBox(height: 10),
                          ShaderMask(
                            shaderCallback: (r) => const LinearGradient(
                              colors: [
                                Color(0xFFFFE08A),
                                Color(0xFFFFB020),
                                Color(0xFFFF7AA8),
                              ],
                            ).createShader(r),
                            child: Text(
                              '${widget.year}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 84,
                                fontWeight: FontWeight.w900,
                                height: 1,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            tr('Соли нав муборак!'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            tr(
                              'Бигзор соли нав ба оилаи шумо саломатӣ, хурсандӣ ва оромӣ орад. Ташаккур, ки бо NIGOH ҳастед!',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .82),
                              fontSize: 16,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 30),
                          FilledButton(
                            key: const ValueKey('new-year-close'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFFB020),
                              foregroundColor: const Color(0xFF231A00),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 34,
                                vertical: 16,
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            onPressed: widget.onClose,
                            child: Text(tr('Ташаккур! 🎉')),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FireworksPainter extends CustomPainter {
  _FireworksPainter(this.t);
  final double t;

  static const _colors = [
    Color(0xFFFFD166),
    Color(0xFFFF6B9A),
    Color(0xFF7BDFF2),
    Color(0xFFB8F27B),
    Color(0xFFC59BFF),
  ];
  static const _bursts = [
    (.22, .22, 0.0),
    (.78, .18, .25),
    (.5, .12, .5),
    (.3, .36, .7),
    (.72, .34, .85),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, (bx, by, delay)) in _bursts.indexed) {
      final local = ((t - delay) % 1.0 + 1.0) % 1.0;
      if (local > .7) continue;
      final p = local / .7;
      final center = Offset(bx * size.width, by * size.height);
      final radius = size.shortestSide * .2 * Curves.easeOut.transform(p);
      final fade = (1 - p).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: fade);
      for (var k = 0; k < 18; k++) {
        final a = k / 18 * math.pi * 2;
        final o = center + Offset(math.cos(a), math.sin(a) + p * .35) * radius;
        canvas.drawCircle(o, 2.6 * fade + .6, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter old) => old.t != t;
}
