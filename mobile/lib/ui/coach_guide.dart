// Файл: раҳнамои аввал — бори аввал баъд аз насб ва иҷозатҳо экрани воқеиро торик карда, қисмҳои
// муҳимро (тугмаҳои панели поён ва ғ.) равшан мекунад ва бо ду-се ҷумла мефаҳмонад, ки чӣ кор мекунанд.
// Аз «Танзимот → Раҳнамои барнома» боз дидан мумкин аст.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import 'nigoh_design.dart';
import 'widgets.dart';

/// Як қадами раҳнамо: ҷои равшаншаванда (ихтиёрӣ), нишона, сарлавҳа ва шарҳ.
class GuideTip {
  const GuideTip({required this.icon, required this.title, required this.body, this.target, this.color});

  final IconData icon;
  final String title;
  final String body;
  final Color? color;

  /// Росткунҷаи равшаншаванда дар экран; `null` — корти мобайнӣ бе равшанкунӣ.
  final Rect? Function()? target;
}

/// Ҳолати раҳнамо: «бояд нишон дода шавад» (баъди насб) ва дархости аз нав дидан аз Танзимот.
class GuideFlags {
  GuideFlags._();

  static String _key(String role) => 'nigoh.guide.pending.$role';

  /// Аз Танзимот: экрани асосӣ раҳнаморо аз нав нишон медиҳад.
  static final ValueNotifier<int> replay = ValueNotifier(0);

  /// Баъди тамом шудани иҷозатҳо (насби нав) ишора мегузорад.
  static Future<void> markPending(String role) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_key(role), true);
    } catch (_) {}
  }

  /// Агар раҳнамо интизор бошад, `true` медиҳад ва ишораро тоза мекунад.
  static Future<bool> takePending(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = prefs.getBool(_key(role)) ?? false;
      if (pending) await prefs.remove(_key(role));
      return pending;
    } catch (_) {
      return false;
    }
  }
}

/// Росткунҷаи тугмаи [index] аз [count]-и панели поён (бо калиди [barKey]).
Rect? bottomBarItemRect(GlobalKey barKey, int index, int count) {
  final box = barKey.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  final origin = box.localToGlobal(Offset.zero);
  final w = box.size.width / count;
  return Rect.fromLTWH(origin.dx + w * index + 4, origin.dy + 2, w - 8, 66);
}

/// Раҳнаморо ҳамчун қабати шаффоф болои экран нишон медиҳад.
Future<void> showCoachGuide(BuildContext context, List<GuideTip> tips) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: false,
      transitionDuration: Duration(milliseconds: reducedMotion(context) ? 0 : 220),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (_, _, _) => _CoachGuide(tips: tips),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _CoachGuide extends StatefulWidget {
  const _CoachGuide({required this.tips});
  final List<GuideTip> tips;

  @override
  State<_CoachGuide> createState() => _CoachGuideState();
}

class _CoachGuideState extends State<_CoachGuide> with SingleTickerProviderStateMixin {
  int _i = 0;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _pulse.value = .5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _next() {
    if (_i < widget.tips.length - 1) {
      setState(() => _i++);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tip = widget.tips[_i];
    final hole = tip.target?.call();
    final size = MediaQuery.sizeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final last = _i == widget.tips.length - 1;
    final color = tip.color ?? NigohDesign.blue;
    final card = Material(
      key: ValueKey('guide-card-$_i'),
      color: scheme.surface,
      elevation: 8,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)),
                  child: Icon(tip.icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(tip.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(tip.body, style: TextStyle(fontSize: 15, height: 1.45, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var d = 0; d < widget.tips.length; d++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 5),
                    width: d == _i ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: d == _i ? color : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                const Spacer(),
                if (!last)
                  TextButton(
                    key: const ValueKey('guide-skip'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tr('Гузаштан')),
                  ),
                const SizedBox(width: 4),
                FilledButton(
                  key: const ValueKey('guide-next'),
                  onPressed: _next,
                  child: Text(last ? tr('Фаҳмидам') : tr('Баъдӣ')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    // Корт дар он тарафе меистад, ки ҷой зиёд аст.
    final above = hole != null && hole.center.dy > size.height * .5;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: tr('Раҳнамои барнома'),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _next,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => CustomPaint(painter: _HolePainter(hole: hole, pulse: _pulse.value, color: color)),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: hole == null ? Alignment.center : (above ? Alignment.topCenter : Alignment.bottomCenter),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  hole != null && !above ? hole.bottom + 16 : 16,
                  16,
                  hole != null && above ? size.height - hole.top + 16 : 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: reducedMotion(context) ? 0 : 200),
                    child: card,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Пардаи торик бо сӯрохи мудаввар ва ҳалқаи тапанда дар атрофи қисми равшан.
class _HolePainter extends CustomPainter {
  _HolePainter({required this.hole, required this.pulse, required this.color});

  final Rect? hole;
  final double pulse;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Paint()..color = Colors.black.withValues(alpha: .62);
    final full = Path()..addRect(Offset.zero & size);
    if (hole == null) {
      canvas.drawPath(full, scrim);
      return;
    }
    final r = RRect.fromRectAndRadius(hole!.inflate(4), const Radius.circular(22));
    canvas.drawPath(Path.combine(PathOperation.difference, full, Path()..addRRect(r)), scrim);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color.withValues(alpha: 1 - pulse);
    canvas.drawRRect(r.inflate(2 + pulse * 10), ring);
    canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..color = Colors.white);
  }

  @override
  bool shouldRepaint(_HolePainter old) => old.hole != hole || old.pulse != pulse || old.color != color;
}
