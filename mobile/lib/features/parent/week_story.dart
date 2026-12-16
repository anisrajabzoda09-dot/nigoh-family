// Файл: «Ҳафтаи фарзанд» — ҳикояҳои аниматсионии 7 рӯз (мисли Stories): вақти экран бо муқоисаи
// ҳафтаи пешина, барномаҳои асосӣ, беҳтарин рӯз, роҳҳо ва ҷойҳо, оила ва хулосаи гарми NIGOH AI.
// Пахш дар тарафи рост — навбатӣ, чап — қаблӣ, нигоҳ доштан — таваққуф.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../l10n/l10n.dart';
import '../../ui/coins.dart';
import '../../ui/widgets.dart';
import 'week_reward.dart';

/// Маълумоти «Ҳафта» аз сервер.
class WeekData {
  WeekData(Map<String, dynamic> json, this.note)
    : name = '${(json['child'] as Map?)?['name'] ?? ''}',
      days = [
        for (final d in (json['days'] as List? ?? const []))
          DateTime.parse('$d'),
      ],
      minutes = [
        for (final m in (json['minutes'] as List? ?? const []))
          (m as num).toInt(),
      ],
      total = (json['total_minutes'] as num?)?.toInt() ?? 0,
      avg = (json['avg_minutes'] as num?)?.toInt() ?? 0,
      change = (json['change_percent'] as num?)?.toInt(),
      topApps = [
        for (final a in (json['top_apps'] as List? ?? const []))
          if (a is Map) ('${a['name']}', (a['minutes'] as num?)?.toInt() ?? 0),
      ],
      best = _day(json['best_day']),
      busiest = _day(json['busiest_day']),
      km = (json['km'] as num?)?.toDouble() ?? 0,
      places = [for (final p in (json['places'] as List? ?? const [])) '$p'],
      messages = (json['messages'] as num?)?.toInt() ?? 0,
      newApps = (json['new_apps'] as num?)?.toInt() ?? 0,
      dataMb = (json['data_mb'] as num?)?.toInt() ?? 0,
      badges = WeekBadge.list(json['badges']),
      suggestedCoins = (json['suggested_coins'] as num?)?.toInt() ?? 0;

  static (DateTime, int)? _day(Object? raw) => raw is Map
      ? (
          DateTime.parse('${raw['date']}'),
          (raw['minutes'] as num?)?.toInt() ?? 0,
        )
      : null;

  final String name;
  final List<DateTime> days;
  final List<int> minutes;
  final int total;
  final int avg;
  final int? change;
  final List<(String, int)> topApps;
  final (DateTime, int)? best;
  final (DateTime, int)? busiest;
  final double km;
  final List<String> places;
  final int messages;
  final int newApps;
  final int dataMb;
  final String note;

  /// Нишонаҳои ҳафта ва шумораи coin, ки NIGOH пешниҳод мекунад.
  final List<WeekBadge> badges;
  final int suggestedCoins;
}

String _fmt(int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  return h > 0 ? '$h ${tr('с')} $m ${tr('д')}' : '$m ${tr('дақ')}';
}

String _weekday(DateTime d) => tr(
  const [
    'Душанбе',
    'Сешанбе',
    'Чоршанбе',
    'Панҷшанбе',
    'Ҷумъа',
    'Шанбе',
    'Якшанбе',
  ][d.weekday - 1],
);

String _short(DateTime d) =>
    tr(const ['Дш', 'Сш', 'Чш', 'Пш', 'Ҷм', 'Шб', 'Яш'][d.weekday - 1]);

/// Экрани пурраи ҳикояҳо.
class WeekStoryScreen extends StatefulWidget {
  const WeekStoryScreen({
    super.key,
    required this.api,
    required this.childId,
    required this.childName,
    this.onAsk,
    this.storyDuration = const Duration(seconds: 7),
  });

  final NigohApi api;
  final int childId;
  final String childName;

  /// Саволи тайёр барои NIGOH AI (аз саҳифаи охир).
  final ValueChanged<String>? onAsk;
  final Duration storyDuration;

  static Future<void> open(
    BuildContext context, {
    required NigohApi api,
    required int childId,
    required String childName,
    ValueChanged<String>? onAsk,
  }) => Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      transitionDuration: Duration(
        milliseconds: reducedMotion(context) ? 0 : 280,
      ),
      pageBuilder: (_, _, _) => WeekStoryScreen(
        api: api,
        childId: childId,
        childName: childName,
        onAsk: onAsk,
      ),
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: .96, end: 1.0).animate(a),
          child: child,
        ),
      ),
    ),
  );

  @override
  State<WeekStoryScreen> createState() => _WeekStoryScreenState();
}

class _WeekStoryScreenState extends State<WeekStoryScreen>
    with SingleTickerProviderStateMixin {
  WeekData? _data;
  String? _error;
  int _page = 0;
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: widget.storyDuration)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _next();
        });

  static const _pages = 8;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final res = await widget.api.aiWeek(widget.childId);
      final week = Map<String, dynamic>.from(res['week'] as Map);
      if (!mounted) return;
      setState(() => _data = WeekData(week, '${res['note'] ?? ''}'));
      _restart();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is ApiException ? e.message : '$e');
      }
    }
  }

  void _restart() {
    if (reducedMotion(context)) {
      _progress.value = 0;
      return;
    }
    _progress.forward(from: 0);
  }

  void _next() {
    if (_page >= _pages - 1) {
      _progress.stop();
      return;
    }
    setState(() => _page++);
    _restart();
  }

  void _prev() {
    if (_page == 0) {
      _restart();
      return;
    }
    setState(() => _page--);
    _restart();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final gradient = _gradients[_page % _gradients.length];
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
        child: SafeArea(
          child: data == null
              ? _loading()
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final w = MediaQuery.sizeOf(context).width;
                    d.localPosition.dx < w * .33 ? _prev() : _next();
                  },
                  onLongPressStart: (_) => _progress.stop(),
                  onLongPressEnd: (_) {
                    if (!reducedMotion(context)) _progress.forward();
                  },
                  child: Column(
                    children: [
                      _bars(),
                      _header(),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: Duration(
                            milliseconds: reducedMotion(context) ? 0 : 380,
                          ),
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(.06, 0),
                                end: Offset.zero,
                              ).animate(a),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey('story-$_page'),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                12,
                                24,
                                24,
                              ),
                              // Саҳифа андозаи табиии худро мегирад; дар экрани паст
                              // каме хурд мешавад, вале ҳеҷ гоҳ аз экран берун намебарояд.
                              child: LayoutBuilder(
                                builder: (context, box) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: SizedBox(
                                      width: box.maxWidth,
                                      child: _story(data),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  static const _gradients = [
    [Color(0xFF2B3BB8), Color(0xFF7C5CFF)],
    [Color(0xFF0F766E), Color(0xFF19B88A)],
    [Color(0xFF7C2D92), Color(0xFFEC4899)],
    [Color(0xFFB45309), Color(0xFFFFB020)],
    [Color(0xFF0B5CAD), Color(0xFF38A5FF)],
    [Color(0xFF9D174D), Color(0xFFEF5350)],
    [Color(0xFF92400E), Color(0xFFF5B400)],
    [Color(0xFF312E81), Color(0xFFEC4899)],
  ];

  Widget _loading() => Column(
    children: [
      Align(
        alignment: Alignment.topRight,
        child: IconButton(
          tooltip: tr('Пӯшидан'),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded, color: Colors.white),
        ),
      ),
      Expanded(
        child: Center(
          child: _error == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      tr('Ҳафтаи {name} омода мешавад…', {
                        'name': widget.childName,
                      }),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                        onPressed: _load,
                        child: Text(tr('Аз нав кӯшиш')),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    ],
  );

  Widget _bars() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
    child: Row(
      children: [
        for (var i = 0; i < _pages; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (_, _) => LinearProgressIndicator(
                    minHeight: 3,
                    value: i < _page
                        ? 1
                        : (i == _page
                              ? (reducedMotion(context) ? 1 : _progress.value)
                              : 0),
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: .3),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 4, 0),
    child: Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: Colors.white.withValues(alpha: .25),
          child: Text(
            widget.childName.isEmpty ? '?' : widget.childName.characters.first,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            tr('Ҳафтаи {name}', {'name': widget.childName}),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('week-close'),
          tooltip: tr('Пӯшидан'),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded, color: Colors.white),
        ),
      ],
    ),
  );

  Widget _story(WeekData d) => switch (_page) {
    0 => _intro(d),
    1 => _screen(d),
    2 => _apps(d),
    3 => _bestDay(d),
    4 => _moves(d),
    5 => _family(d),
    6 => WeekReward(
      api: widget.api,
      childId: widget.childId,
      childName: d.name,
      badges: d.badges,
      suggested: d.suggestedCoins,
      // Ҳангоми додани мукофот ҳикоя худ ба худ нагузарад.
      onBusy: (_) => _progress.stop(),
    ),
    _ => _ai(d),
  };

  // ---------- Саҳифаҳо ----------

  Widget _title(String kicker, String title) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        kicker.toUpperCase(),
        style: TextStyle(
          color: Colors.white.withValues(alpha: .8),
          letterSpacing: 1.4,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 30,
          fontWeight: FontWeight.w900,
          height: 1.12,
        ),
      ),
    ],
  );

  Widget _intro(WeekData d) {
    final from = d.days.isEmpty ? null : d.days.first;
    final to = d.days.isEmpty ? null : d.days.last;
    String dm(DateTime x) => '${x.day}.${x.month.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Pop(child: Text('✨', style: TextStyle(fontSize: 64))),
        const SizedBox(height: 18),
        _title(
          from == null ? '' : '${dm(from)} – ${dm(to!)}',
          tr('Ҳафтаи {name} дар як дақиқа', {'name': d.name}),
        ),
        const SizedBox(height: 14),
        Text(
          tr(
            'Вақти экран, барномаҳо, роҳҳо ва хулосаи NIGOH AI. Барои гузаштан пахш кунед.',
          ),
          style: TextStyle(
            color: Colors.white.withValues(alpha: .9),
            fontSize: 16,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _screen(WeekData d) {
    final max = d.minutes.isEmpty ? 1 : math.max(1, d.minutes.reduce(math.max));
    final change = d.change;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(tr('Вақти экран'), tr('Дар ҳафта')),
        const SizedBox(height: 12),
        _Count(value: d.total, builder: (v) => _fmt(v), size: 46),
        const SizedBox(height: 6),
        Text(
          tr('Ба ҳисоби миёна {avg} дар рӯз', {'avg': _fmt(d.avg)}),
          style: TextStyle(
            color: Colors.white.withValues(alpha: .9),
            fontSize: 15,
          ),
        ),
        if (change != null) ...[
          const SizedBox(height: 12),
          _Pill(
            icon: change <= 0
                ? Icons.trending_down_rounded
                : Icons.trending_up_rounded,
            text: change <= 0
                ? tr('{pct}% камтар аз ҳафтаи гузашта', {'pct': change.abs()})
                : tr('{pct}% зиёдтар аз ҳафтаи гузашта', {'pct': change}),
          ),
        ],
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            const chart = 170.0;
            const bar = chart - 34;
            return Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: chart,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < d.minutes.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: d.minutes[i] / max),
                                duration: Duration(
                                  milliseconds: reducedMotion(context)
                                      ? 0
                                      : 700 + i * 90,
                                ),
                                curve: Curves.easeOutBack,
                                builder: (_, v, _) => Container(
                                  height: math.max(4, bar * v.clamp(0.0, 1.0)),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(
                                      alpha:
                                          d.best != null &&
                                              d.days[i] == d.best!.$1
                                          ? 1
                                          : .55,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _short(d.days[i]),
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _apps(WeekData d) {
    const medals = ['🥇', '🥈', '🥉'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          tr('Барномаҳо'),
          tr('Барномаҳои дӯстдоштаи {name}', {'name': d.name}),
        ),
        const SizedBox(height: 24),
        if (d.topApps.isEmpty)
          Text(
            tr('Ҳанӯз маълумот нест.'),
            style: const TextStyle(color: Colors.white, fontSize: 16),
          )
        else
          for (var i = 0; i < d.topApps.length; i++)
            _Delayed(
              index: i,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: i == 0 ? .26 : .16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(medals[i], style: const TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        d.topApps[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      _fmt(d.topApps[i].$2),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _bestDay(WeekData d) {
    final best = d.best;
    final busiest = d.busiest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Pop(child: Text('🏆', style: TextStyle(fontSize: 64))),
        const SizedBox(height: 16),
        _title(
          tr('Беҳтарин рӯз'),
          best == null ? tr('Ҳанӯз маълумот нест.') : _weekday(best.$1),
        ),
        if (best != null) ...[
          const SizedBox(height: 10),
          Text(
            tr(
              'Ҳамагӣ {time} бо телефон — {name} бештар бо оила ва дарс буд.',
              {'time': _fmt(best.$2), 'name': d.name},
            ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: .92),
              fontSize: 16.5,
              height: 1.4,
            ),
          ),
        ],
        if (busiest != null && best != null && busiest.$1 != best.$1) ...[
          const SizedBox(height: 22),
          _Pill(
            icon: Icons.bolt_rounded,
            text: tr('Пурбортарин рӯз: {day} — {time}', {
              'day': _weekday(busiest.$1),
              'time': _fmt(busiest.$2),
            }),
          ),
        ],
      ],
    );
  }

  Widget _moves(WeekData d) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(tr('Роҳҳо'), tr('{name} дар ҳаракат', {'name': d.name})),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _Count(
            value: (d.km * 10).round(),
            builder: (v) => (v / 10).toStringAsFixed(1),
            size: 56,
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              tr('км'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      Text(
        tr('дар 7 рӯз'),
        style: TextStyle(
          color: Colors.white.withValues(alpha: .85),
          fontSize: 15,
        ),
      ),
      const SizedBox(height: 22),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, p) in d.places.indexed)
            _Delayed(
              index: i,
              child: _Pill(icon: Icons.place_rounded, text: p),
            ),
          if (d.places.isEmpty)
            _Pill(
              icon: Icons.location_off_rounded,
              text: tr('Ҷойҳо ҳанӯз сабт нашудаанд'),
            ),
        ],
      ),
    ],
  );

  Widget _family(WeekData d) {
    Widget tile(String emoji, int value, String label, int i) => _Delayed(
      index: i,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 14),
            _Count(value: value, builder: (v) => '$v', size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(tr('Оила'), tr('Дар тамос будед')),
        const SizedBox(height: 22),
        tile('💬', d.messages, tr('паём дар чат'), 0),
        const SizedBox(height: 12),
        tile('📲', d.newApps, tr('барномаи нав'), 1),
        const SizedBox(height: 12),
        tile('🌐', d.dataMb, tr('МБ интернет'), 2),
      ],
    );
  }

  Widget _ai(WeekData d) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Pop(
        child: Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 58),
      ),
      const SizedBox(height: 16),
      _title('NIGOH AI', tr('Хулосаи ҳафта')),
      const SizedBox(height: 14),
      Container(
        key: const ValueKey('week-ai-note'),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          d.note,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            height: 1.45,
          ),
        ),
      ),
      const SizedBox(height: 22),
      if (widget.onAsk != null)
        FilledButton.icon(
          key: const ValueKey('week-ask-ai'),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF312E81),
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: () {
            Navigator.pop(context);
            widget.onAsk!(
              tr('Ҳафтаи {name} чӣ гуна гузашт ва ҳафтаи оянда чӣ кор кунем?', {
                'name': d.name,
              }),
            );
          },
          icon: const Icon(Icons.auto_awesome_rounded),
          label: Text(tr('Бо NIGOH AI муҳокима кунед')),
        ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Navigator.pop(context),
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(44),
        ),
        child: Text(tr('Тамом')),
      ),
    ],
  );
}

/// Рақам, ки аз 0 то қимат «медавад».
class _Count extends StatelessWidget {
  const _Count({required this.value, required this.builder, this.size = 40});

  final int value;
  final String Function(int) builder;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: Duration(milliseconds: reducedMotion(context) ? 0 : 1100),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text(
      builder(v.round()),
      style: TextStyle(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w900,
        height: 1.05,
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .2),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Пайдоиши пайдарпай (бо таъхири index).
class _Delayed extends StatefulWidget {
  const _Delayed({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  bool _shown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: 120 + widget.index * 140), () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown || reducedMotion(context);
    return AnimatedSlide(
      offset: shown ? Offset.zero : const Offset(0, .25),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: const Duration(milliseconds: 320),
        child: widget.child,
      ),
    );
  }
}

/// Эмодзӣ ё нишона, ки бо «ҷаҳиш» пайдо мешавад.
class _Pop extends StatelessWidget {
  const _Pop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .3, end: 1),
    duration: Duration(milliseconds: reducedMotion(context) ? 0 : 650),
    curve: Curves.elasticOut,
    builder: (_, v, c) =>
        Transform.scale(scale: v, alignment: Alignment.centerLeft, child: c),
    child: child,
  );
}
