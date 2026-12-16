// Файл: корти coin дар телефони фарзанд — тавозун, баробари сомонӣ (1 coin = 5 сомонӣ),
// нишонаҳои ҳафтаи ҷорӣ ва мукофотҳои охирин.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../l10n/l10n.dart';
import '../../ui/coins.dart';

class ChildCoinsCard extends StatefulWidget {
  const ChildCoinsCard({super.key, required this.api, required this.childId});

  final NigohApi api;
  final int childId;

  @override
  State<ChildCoinsCard> createState() => _ChildCoinsCardState();
}

class _ChildCoinsCardState extends State<ChildCoinsCard> {
  int? _coins;
  List<WeekBadge> _badges = const [];
  List<Map<String, dynamic>> _history = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Мукофоти нав бе аз нав кушодани барнома пайдо мешавад.
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await widget.api.coins(widget.childId);
      if (!mounted) return;
      setState(() {
        _coins = (res['coins'] as num?)?.toInt() ?? 0;
        _badges = WeekBadge.list(res['badges']);
        _history = [
          for (final h in (res['history'] as List? ?? const []))
            if (h is Map) Map<String, dynamic>.from(h),
        ];
      });
    } catch (_) {
      // Бе интернет корт пинҳон мемонад — ин маълумоти иловагӣ аст.
    }
  }

  @override
  Widget build(BuildContext context) {
    final coins = _coins;
    if (coins == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final lastGrant = _history.where((h) => h['kind'] == 'grant').firstOrNull;
    return Container(
      key: const ValueKey('child-coins'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4D1), Color(0xFFFFE08A)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF5B400).withValues(alpha: .25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ShiningCoin(size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Coin-ҳои ман'),
                      style: const TextStyle(
                        color: Color(0xFF7A4E00),
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: coins.toDouble()),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text(
                        '${v.round()} coin',
                        style: const TextStyle(
                          color: Color(0xFF3D2600),
                          fontWeight: FontWeight.w900,
                          fontSize: 28,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .75),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '= ${somoniText(coins)}',
                  key: const ValueKey('child-coins-somoni'),
                  style: const TextStyle(
                    color: Color(0xFF3D2600),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            lastGrant != null
                ? tr('Охирин мукофот: +{n} coin', {'n': lastGrant['amount']})
                : tr(
                    'Ҳафтаи хуб гузарон — волидайн барои ҳафта то 5 coin медиҳанд.',
                  ),
            style: const TextStyle(color: Color(0xFF5C3B00), height: 1.35),
          ),
          if (_badges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              tr('Нишонаҳои ин ҳафта'),
              style: const TextStyle(
                color: Color(0xFF7A4E00),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final b in _badges)
                  Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: scheme.copyWith(
                        secondaryContainer: Colors.white,
                        onSecondaryContainer: const Color(0xFF3D2600),
                      ),
                    ),
                    child: BadgeChip(badge: b),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
