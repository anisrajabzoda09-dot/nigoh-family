// Файл: аниматсияи оғози барнома — логотип, се матни маънодор ва баромади
// «сӯрохи доиравӣ», ки барномаро аз марказ мекушояд.

import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'theme.dart';

/// Ҳангоми оғоз [child]-ро бо экрани NIGOH мепӯшонад ва баъд бо аниматсия мекушояд.
class IntroSplash extends StatefulWidget {
  const IntroSplash({super.key, required this.child, this.enabled});

  final Widget child;

  /// null — худкор: дар тестҳо ва бо «ҳаракати кам» нишон дода намешавад.
  final bool? enabled;

  static const total = Duration(milliseconds: 3200);

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: IntroSplash.total,
  );
  bool _done = false;

  bool get _enabled =>
      widget.enabled ?? !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    if (!_enabled) {
      _done = true;
      return;
    }
    _c.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // «Ҳаракати кам»-и система: аниматсия намешавад.
    if (!_done && MediaQuery.maybeDisableAnimationsOf(context) == true) {
      _c.stop();
      _done = true;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Қисми [begin]..[end]-и вақти умумӣ бо [curve].
  double _seg(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_c.value - begin) / (end - begin)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    // Сохтор ҳамеша Stack аст, то [child] (навигатор ва NIGOH AI) пас аз аниматсия аз нав сохта нашавад.
    if (_done) {
      return Stack(fit: StackFit.expand, children: [widget.child]);
    }
    final taglines = [
      tr('Оромии дили волидайн'),
      tr('Вақти экран, ҷой ва бехатарӣ — дар як ҷо'),
      'NIGOH AI by Munis',
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final size = MediaQuery.sizeOf(context);
              final logoIn = _seg(0, .28, Curves.elasticOut);
              final exit = _seg(.78, 1, Curves.easeInCubic);
              final radius =
                  exit *
                  math.sqrt(
                    size.width * size.width + size.height * size.height,
                  );
              return ClipPath(
                clipper: _HoleClipper(radius),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1B2A6B), NigohPalette.abyss],
                    ),
                  ),
                  child: Opacity(
                    opacity: 1 - _seg(.74, .9),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.scale(
                          scale: logoIn * (1 + exit * 1.6),
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: NigohPalette.darkPrimary.withValues(
                                    alpha:
                                        .25 +
                                        .25 *
                                            math
                                                .sin(_c.value * math.pi * 4)
                                                .abs(),
                                  ),
                                  blurRadius: 40,
                                  spreadRadius: 6,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/branding/nigoh_family_icon.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),
                        Opacity(
                          opacity: _seg(.18, .34),
                          child: const Text(
                            'NIGOH Family',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.4,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (var i = 0; i < taglines.length; i++)
                          Builder(
                            builder: (_) {
                              final t = _seg(.30 + i * .12, .46 + i * .12);
                              return Opacity(
                                opacity: t,
                                child: Transform.translate(
                                  offset: Offset(0, 14 * (1 - t)),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      taglines[i],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: i == taglines.length - 1
                                            ? NigohPalette.darkTeal
                                            : Colors.white.withValues(
                                                alpha: .8,
                                              ),
                                        fontSize: i == taglines.length - 1
                                            ? 13
                                            : 15,
                                        fontWeight: i == taglines.length - 1
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        letterSpacing: i == taglines.length - 1
                                            ? 1.2
                                            : 0,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Экранро бурида, дар марказ сӯрохи доиравии [radius] мемонад.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.radius);
  final double radius;

  @override
  Path getClip(Size size) {
    final path = Path()..addRect(Offset.zero & size);
    if (radius <= 0) return path;
    return Path.combine(
      PathOperation.difference,
      path,
      Path()..addOval(
        Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
      ),
    );
  }

  @override
  bool shouldReclip(_HoleClipper old) => old.radius != radius;
}
