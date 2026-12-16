// Файл: саҳифаи «Нишонаҳо ва мукофот» дар «Ҳафтаи фарзанд» — нишонаҳои ҳафта ва додани 1–5 coin
// (1 coin = 5 сомонӣ). Пешниҳоди NIGOH (шумораи нишонаҳо) аллакай интихоб шудааст.

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../l10n/l10n.dart';
import '../../ui/coins.dart';
import '../../ui/widgets.dart';

class WeekReward extends StatefulWidget {
  const WeekReward({
    super.key,
    required this.api,
    required this.childId,
    required this.childName,
    required this.badges,
    required this.suggested,
    this.onBusy,
  });

  final NigohApi api;
  final int childId;
  final String childName;
  final List<WeekBadge> badges;
  final int suggested;

  /// Ҳангоми интихоб/фиристодан ҳикоя таваққуф мекунад.
  final ValueChanged<bool>? onBusy;

  @override
  State<WeekReward> createState() => _WeekRewardState();
}

class _WeekRewardState extends State<WeekReward> {
  late int _amount = widget.suggested.clamp(1, 5);
  int? _balance;
  int _grantedThisWeek = 0;
  bool _sending = false;
  int? _sent;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await widget.api.coins(widget.childId);
      if (!mounted) return;
      setState(() {
        _balance = (res['coins'] as num?)?.toInt() ?? 0;
        _grantedThisWeek = (res['granted_this_week'] as num?)?.toInt() ?? 0;
        final left = 5 - _grantedThisWeek;
        if (left > 0) _amount = _amount.clamp(1, left);
      });
    } catch (_) {
      if (mounted) setState(() => _balance = null);
    }
  }

  int get _left => (5 - _grantedThisWeek).clamp(0, 5);

  Future<void> _send() async {
    widget.onBusy?.call(true);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final res = await widget.api.grantCoins(widget.childId, _amount);
      if (!mounted) return;
      setState(() {
        _sent = _amount;
        _balance = (res['coins'] as num?)?.toInt() ?? _balance;
        _grantedThisWeek =
            (res['granted_this_week'] as num?)?.toInt() ??
            _grantedThisWeek + _amount;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is ApiException ? e.message : '$e');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _payout() async {
    final coins = _balance ?? 0;
    if (coins <= 0) return;
    widget.onBusy?.call(true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Пардохт кардед?')),
        content: Text(
          tr('Шумо ба {name} {sum} додед? {coins} coin аз ҳисоб кам мешавад.', {
            'name': widget.childName,
            'sum': somoniText(coins),
            'coins': coins,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Не')),
          ),
          FilledButton(
            key: const ValueKey('payout-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Ҳа, пардохт кардам')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final res = await widget.api.payoutCoins(widget.childId, coins);
      if (mounted) {
        setState(() => _balance = (res['coins'] as num?)?.toInt() ?? 0);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is ApiException ? e.message : '$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    final sent = _sent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Нишонаҳо ва мукофот').toUpperCase(),
          style: TextStyle(
            color: white.withValues(alpha: .8),
            letterSpacing: 1.4,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.badges.isEmpty
              ? tr('Ҳафтаи оянда нишона мегирад!')
              : tr('{name} {n} нишона гирифт', {
                  'name': widget.childName,
                  'n': widget.badges.length,
                }),
          style: const TextStyle(
            color: white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in widget.badges) BadgeChip(badge: b, light: true),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(22),
          ),
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: reducedMotion(context) ? 0 : 320),
            child: sent != null ? _thanks(sent) : _picker(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              color: Color(0xFFFFE0E0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if ((_balance ?? 0) > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const CoinIcon(size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('Дар ҳисоб: {coins} coin = {sum}', {
                    'coins': _balance,
                    'sum': somoniText(_balance!),
                  }),
                  style: const TextStyle(
                    color: white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('coins-payout'),
                style: TextButton.styleFrom(foregroundColor: white),
                onPressed: _payout,
                child: Text(tr('Пардохт кардам')),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _picker() {
    const white = Colors.white;
    if (_left == 0) {
      return Row(
        key: const ValueKey('reward-done'),
        children: [
          const ShiningCoin(size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr('Дар ин ҳафта мукофот аллакай дода шуд'),
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      key: const ValueKey('reward-picker'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Чанд coin медиҳед?'),
          style: const TextStyle(
            color: white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr('1 coin = {rate} сомонӣ · NIGOH пешниҳод мекунад: {n}', {
            'rate': coinSomoni,
            'n': widget.suggested.clamp(1, 5),
          }),
          style: TextStyle(color: white.withValues(alpha: .85), fontSize: 12.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Expanded(
                child: GestureDetector(
                  key: ValueKey('coin-$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: i > _left || _sending
                      ? null
                      : () {
                          widget.onBusy?.call(true);
                          setState(() => _amount = i);
                        },
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    opacity: i > _left ? .3 : (i <= _amount ? 1 : .45),
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 180),
                      scale: i == _amount ? 1.15 : 1,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Center(child: CoinIcon(size: 38)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('coins-send'),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF8A5A00),
            minimumSize: const Size.fromHeight(50),
          ),
          onPressed: _sending ? null : _send,
          icon: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.card_giftcard_rounded),
          label: Text(
            tr('{n} coin диҳед = {sum}', {
              'n': _amount,
              'sum': somoniText(_amount),
            }),
          ),
        ),
      ],
    );
  }

  Widget _thanks(int sent) => Row(
    key: const ValueKey('reward-sent'),
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: .2, end: 1),
        duration: Duration(milliseconds: reducedMotion(context) ? 0 : 700),
        curve: Curves.elasticOut,
        builder: (_, v, c) => Transform.scale(scale: v, child: c),
        child: const ShiningCoin(size: 48),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Text(
          tr('+{n} coin ({sum}) ба {name} рафт!', {
            'n': sent,
            'sum': somoniText(sent),
            'name': widget.childName,
          }),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
            height: 1.3,
          ),
        ),
      ),
    ],
  );
}
