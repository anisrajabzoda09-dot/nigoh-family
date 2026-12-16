// Файл: тангаи NIGOH (coin), нишонаҳои ҳафта ва формати сомонӣ — барои волид ва фарзанд.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'widgets.dart';

/// Арзиши як coin бо сомонӣ (бо сервер якхела).
const coinSomoni = 5;

/// «15 сомонӣ» / «15 сомони» / «15 somoni».
String somoniText(int coins) => tr('{n} сомонӣ', {'n': coins * coinSomoni});

/// Тангаи тиллоии кашидашуда бо ҳарфи N (бе эмодзӣ — дар ҳама телефонҳо якхела).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 28, this.shine = 0});

  final double size;

  /// 0…1 — дурахши гузаранда (барои аниматсия).
  final double shine;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _CoinPainter(shine)),
  );
}

class _CoinPainter extends CustomPainter {
  _CoinPainter(this.shine);

  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE38A), Color(0xFFF5B400), Color(0xFFC98A00)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      c,
      r * .78,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .1
        ..color = const Color(0xFFFFF3C4).withValues(alpha: .8),
    );
    final text = TextPainter(
      text: TextSpan(
        text: 'N',
        style: TextStyle(
          color: const Color(0xFF8A5A00),
          fontWeight: FontWeight.w900,
          fontSize: r * 1.05,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, c - Offset(text.width / 2, text.height / 2));
    if (shine > 0 && shine < 1) {
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
      final x = -r + shine * 4 * r;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, r * .45, size.height),
        Paint()..color = Colors.white.withValues(alpha: .45),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.shine != shine;
}

/// Танга бо дурахши такроршаванда.
class ShiningCoin extends StatefulWidget {
  const ShiningCoin({super.key, this.size = 44});

  final double size;

  @override
  State<ShiningCoin> createState() => _ShiningCoinState();
}

class _ShiningCoinState extends State<ShiningCoin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating && !_c.isCompleted) {
      // Се бор медурахшад ва меистад — батарея сарфа мешавад.
      _c.repeat(count: 3);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final t = _c.value;
      // Дурахш дар 40% аввали давра, баъд истироҳат; танга каме «нафас мекашад».
      final shine = t < .4 ? t / .4 : 0.0;
      final scale = 1 + .04 * math.sin(t * 2 * math.pi);
      return Transform.scale(
        scale: scale,
        child: CoinIcon(size: widget.size, shine: shine),
      );
    },
  );
}

/// Нишонаи ҳафта.
class WeekBadge {
  const WeekBadge(this.key, this.emoji, this.title, this.hint);

  final String key;
  final String emoji;
  final String title;
  final String hint;

  static WeekBadge? of(String key) => switch (key) {
    'early_sleep' => WeekBadge(
      key,
      '🌙',
      tr('Хоби сарвақт'),
      tr('Шаб телефонро истифода накард'),
    ),
    'less_screen' => WeekBadge(
      key,
      '📉',
      tr('Кам-экран'),
      tr('Вақти экран аз ҳафтаи гузашта кам шуд'),
    ),
    'calm_day' => WeekBadge(
      key,
      '🏆',
      tr('Рӯзи ором'),
      tr('Як рӯз камтар аз 1 соат бо телефон'),
    ),
    'explorer' => WeekBadge(
      key,
      '🚶',
      tr('Сайёҳ'),
      tr('Дар ҳафта зиёда аз 10 км роҳ рафт'),
    ),
    'in_touch' => WeekBadge(
      key,
      '💬',
      tr('Дар тамос'),
      tr('Бо оила зиёд гап зад'),
    ),
    'steady' => WeekBadge(
      key,
      '🎯',
      tr('Устувор'),
      tr('Барномаи нав насб накард'),
    ),
    _ => null,
  };

  static List<WeekBadge> list(Object? raw) => [
    for (final k in (raw as List? ?? const [])) ?WeekBadge.of('$k'),
  ];
}

/// Нишона ҳамчун «чип»-и хурд.
class BadgeChip extends StatelessWidget {
  const BadgeChip({super.key, required this.badge, this.light = false});

  final WeekBadge badge;

  /// Дар заминаи рангаи «Ҳафта» (матни сафед).
  final bool light;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: badge.hint,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: light
              ? Colors.white.withValues(alpha: .2)
              : scheme.secondaryContainer.withValues(alpha: .6),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(badge.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              badge.title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: light ? Colors.white : scheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
