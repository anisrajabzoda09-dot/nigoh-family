// Файл: дархости нарми отзив. Барнома кам-кам ва дар вақти мувофиқ мепурсад — баъди коре, ки бомуваффақият
// анҷом шуд (иҷозат дода шуд, ҷой илова шуд, барнома маҳкам шуд). На зудтар аз 3 рӯз баъди насб,
// на зиёдтар аз ҳар 14 рӯз ва ҳамагӣ на бештар аз 3 бор. Отзив баъди санҷиш дар сайт нашр мешавад.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';

class ReviewPrompt {
  ReviewPrompt._();

  static const _first = 'nigoh.review.first';
  static const _wins = 'nigoh.review.wins';
  static const _last = 'nigoh.review.last';
  static const _asks = 'nigoh.review.asks';
  static const _done = 'nigoh.review.done';

  static const minDays = 3;
  static const minWins = 4;
  static const gapDays = 14;
  static const maxAsks = 3;

  /// Барои тестҳо: санаи «ҳозир».
  static DateTime Function() now = DateTime.now;

  /// Корбар кори муҳимеро бомуваффақият анҷом дод. Агар вақташ бошад, баъд аз лаҳзае отзив мепурсад.
  static Future<void> recordWin(BuildContext context) async {
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    final api = _api(context);
    if (navigator == null || api == null) return;
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    final today = now();
    final first = DateTime.tryParse(prefs.getString(_first) ?? '');
    if (first == null) await prefs.setString(_first, today.toIso8601String());
    final wins = (prefs.getInt(_wins) ?? 0) + 1;
    await prefs.setInt(_wins, wins);
    if (!_due(prefs, first ?? today, wins, today)) return;
    await prefs.setString(_last, today.toIso8601String());
    await prefs.setInt(_asks, (prefs.getInt(_asks) ?? 0) + 1);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!navigator.mounted) return;
    // Варақа кушода мешавад; кори корбар интизори пӯшидани он намемонад.
    unawaited(show(navigator.context, api: api));
  }

  static bool _due(SharedPreferences prefs, DateTime first, int wins, DateTime today) {
    if (prefs.getBool(_done) ?? false) return false;
    if ((prefs.getInt(_asks) ?? 0) >= maxAsks) return false;
    if (today.difference(first).inDays < minDays || wins < minWins) return false;
    final last = DateTime.tryParse(prefs.getString(_last) ?? '');
    return last == null || today.difference(last).inDays >= gapDays;
  }

  static NigohApi? _api(BuildContext context) {
    try {
      return SessionScope.read(context).api;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _never() async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_done, true);
    } catch (_) {}
  }

  /// Варақаи отзивро нишон медиҳад (аз Танзимот ҳам ҳар вақт).
  static Future<void> show(BuildContext context, {NigohApi? api}) async {
    final client = api ?? _api(context);
    if (client == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ReviewSheet(api: client, onNever: _never, onSent: _never),
    );
  }
}

/// Варақаи зебои отзив: ситораҳо, «чӣ маъқул аст» ва матни озод.
class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.api, this.onNever, this.onSent});

  final NigohApi api;
  final Future<void> Function()? onNever;
  final Future<void> Function()? onSent;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  int _rating = 0;
  final Set<String> _liked = {};
  final _comment = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String? _error;

  static List<(String, IconData, String)> get _likes => [
    ('map', Icons.map_rounded, tr('Харита')),
    ('apps', Icons.apps_rounded, tr('Маҳкам кардани барномаҳо')),
    ('chat', Icons.chat_bubble_rounded, tr('Чат ва занг')),
    ('ai', Icons.auto_awesome_rounded, tr('NIGOH AI')),
    ('safety', Icons.shield_rounded, tr('Ҳимоя ва SOS')),
    ('design', Icons.palette_rounded, tr('Зебоӣ ва осонӣ')),
  ];

  static List<String> get _labels => [
    tr('Бад'),
    tr('Миёна'),
    tr('Хуб'),
    tr('Хеле хуб'),
    tr('Аъло!'),
  ];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rating == 0) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.api.submitReview(
        rating: _rating,
        comment: _comment.text.trim(),
        liked: _rating >= 4 ? _liked.toList() : const [],
      );
      await widget.onSent?.call();
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: reducedMotion(context) ? 0 : 240),
          child: _sent ? _thanks(scheme) : _form(scheme),
        ),
      ),
    );
  }

  Widget _thanks(ColorScheme scheme) => Column(
    key: const ValueKey('review-thanks'),
    children: [
      const SizedBox(height: 8),
      Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(color: NigohDesign.mint.withValues(alpha: .14), shape: BoxShape.circle),
        child: const Icon(Icons.favorite_rounded, color: NigohDesign.mint, size: 42),
      ),
      const SizedBox(height: 16),
      Text(tr('Ташаккур!'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text(
        _rating >= 4
            ? tr('Фикри шумо ба мо хеле муҳим аст. Баъди санҷиш он дар сайти NIGOH нашр мешавад.')
            : tr('Мо фикри шуморо хондем ва барномаро беҳтар мекунем.'),
        textAlign: TextAlign.center,
        style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4, fontSize: 15),
      ),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Пӯшидан'))),
      ),
    ],
  );

  Widget _form(ColorScheme scheme) {
    final good = _rating >= 4;
    return Column(
      key: const ValueKey('review-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(colors: [Color(0xFF4357E0), Color(0xFF7C5CF0)]),
          ),
          child: Row(
            children: [
              const Icon(Icons.rate_review_rounded, color: Colors.white, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('NIGOH ба шумо маъқул аст?'),
                        style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(tr('Як дақиқа вақт гиред — фикри шумо ба оилаҳои дигар кӯмак мекунад.'),
                        style: TextStyle(color: Colors.white.withValues(alpha: .85), height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: ValueKey('review-star-$i'),
                tooltip: _labels[i - 1],
                iconSize: 40,
                onPressed: () => setState(() => _rating = i),
                icon: AnimatedScale(
                  scale: i <= _rating ? 1.12 : 1,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(
                    i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: i <= _rating ? const Color(0xFFFFB400) : scheme.outline,
                  ),
                ),
              ),
          ],
        ),
        Text(
          _rating == 0 ? tr('Ба барнома баҳо диҳед') : _labels[_rating - 1],
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
        ),
        if (_rating > 0) ...[
          const SizedBox(height: 16),
          if (good) ...[
            Text(tr('Чӣ бештар маъқул аст?'), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (key, icon, label) in _likes)
                  FilterChip(
                    key: ValueKey('review-like-$key'),
                    avatar: Icon(icon, size: 18),
                    label: Text(label),
                    selected: _liked.contains(key),
                    onSelected: (on) => setState(() => on ? _liked.add(key) : _liked.remove(key)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            key: const ValueKey('review-comment'),
            controller: _comment,
            maxLength: 600,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: good ? tr('Фикри худро нависед') : tr('Чӣ беҳтар кунем?'),
              hintText: good
                  ? tr('Масалан: бо харита ҳамеша медонам, ки писарам дар куҷост')
                  : tr('Масалан: чӣ кор накард ё чӣ намерасад'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              alignLabelWithHint: true,
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('review-send'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _rating == 0 || _sending ? null : _send,
          icon: _sending
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send_rounded),
          label: Text(tr('Фиристодан')),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextButton(
                key: const ValueKey('review-later'),
                onPressed: () => Navigator.pop(context),
                child: Text(tr('Баъдтар')),
              ),
            ),
            Expanded(
              child: TextButton(
                key: const ValueKey('review-never'),
                onPressed: () async {
                  await widget.onNever?.call();
                  if (mounted) Navigator.pop(context);
                },
                child: Text(tr('Дигар напурсед'), style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
