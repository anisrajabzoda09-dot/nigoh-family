// Файл: экотрафик ва ҳисоботи трафики интернет — чанд МБ дар кадом барнома рафт
// (интернети мобилӣ ва Wi-Fi) ва лимити рӯзонаи МБ барои ҳар барнома.

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';

const _mobileColor = Color(0xFF4A5BE0);
const _wifiColor = Color(0xFF19B88A);

/// Байтро ба матни кӯтоҳ табдил медиҳад: «850 КБ», «12.4 МБ», «1.2 ГБ».
String formatBytes(int bytes) {
  if (bytes < 1024 * 1024) {
    return tr('{n} КБ', {'n': (bytes / 1024).ceil()});
  }
  final mb = bytes / 1048576;
  if (mb < 1024) {
    return tr('{n} МБ', {
      'n': mb < 10 ? mb.toStringAsFixed(1) : mb.round().toString(),
    });
  }
  return tr('{n} ГБ', {'n': (mb / 1024).toStringAsFixed(2)});
}

/// Лимитҳои тайёри экотрафик (МБ дар рӯз); 0 — бе лимит.
const ecoLimitChoices = <int>[0, 50, 100, 200, 500, 1000, 2000];

String _limitLabel(int mb) => mb == 0
    ? tr('Бе лимит')
    : mb >= 1000
    ? tr('{n} ГБ', {'n': (mb / 1000).toStringAsFixed(mb % 1000 == 0 ? 0 : 1)})
    : tr('{n} МБ', {'n': mb});

/// Корти хурд дар экрани барномаҳо: трафики имрӯз ва гузариш ба ҳисоботи пурра.
class TrafficTile extends StatelessWidget {
  const TrafficTile({super.key, required this.child, required this.onTap});
  final FamilyChild child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mobile = child.apps.fold<int>(0, (s, a) => s + a.dataMobileBytesToday);
    final wifi = child.apps.fold<int>(0, (s, a) => s + a.dataWifiBytesToday);
    final limited = child.apps.where((a) => a.dailyDataLimitMb > 0).length;
    return Card(
      key: const ValueKey('traffic-tile'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_mobileColor, Color(0xFF38A5FF)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.data_usage_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Трафик ва экотрафик'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mobile + wifi == 0
                          ? tr('Имрӯз ҳанӯз маълумот нест')
                          : tr('Имрӯз {total}: мобилӣ {m}, Wi-Fi {w}', {
                              'total': formatBytes(mobile + wifi),
                              'm': formatBytes(mobile),
                              'w': formatBytes(wifi),
                            }),
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
                    ),
                    if (limited > 0)
                      Text(
                        tr('Лимити МБ: {n} барнома', {'n': limited}),
                        style: const TextStyle(
                          color: _mobileColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Экрани пурраи ҳисоботи трафик.
class TrafficReportScreen extends StatefulWidget {
  const TrafficReportScreen({
    super.key,
    required this.api,
    required this.child,
    required this.onLimit,
  });

  final NigohApi api;
  final FamilyChild child;

  /// Лимити МБ-ро барои барнома иваз мекунад (дар FamilyController).
  final Future<void> Function(String packageName, int mb) onLimit;

  @override
  State<TrafficReportScreen> createState() => _TrafficReportScreenState();
}

class _TrafficReportScreenState extends State<TrafficReportScreen> {
  late Future<Map<String, dynamic>> _future = widget.api.dataUsage(widget.child.id);
  bool _todayOnly = true;
  final Map<String, int> _limits = {};

  Future<void> _reload() async {
    setState(() => _future = widget.api.dataUsage(widget.child.id));
    await _future;
  }

  Future<void> _pickLimit(String package, String name, int current) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => EcoLimitPicker(appName: name, current: current),
    );
    if (picked == null || picked == current || !mounted) return;
    setState(() => _limits[package] = picked);
    try {
      await widget.onLimit(package, picked);
      if (mounted) {
        showMessage(
          context,
          picked == 0
              ? tr('Лимити интернет барои {app} бардошта шуд', {'app': name})
              : tr('{app}: {mb} дар як рӯз', {'app': name, 'mb': _limitLabel(picked)}),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _limits.remove(package));
      showMessage(context, e, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Трафики {name}', {'name': widget.child.name})),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return StateMessage(
              icon: Icons.cloud_off_rounded,
              title: tr('Маълумот гирифта нашуд'),
              text: '${snap.error}',
              actionLabel: tr('Аз нав кӯшиш'),
              onAction: _reload,
              error: true,
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!;
          final days = [
            for (final d in (data['days'] as List? ?? const []))
              if (d is Map)
                (
                  date: DateTime.tryParse('${d['date']}') ?? DateTime.now(),
                  mobile: (d['mobile_bytes'] as num?)?.toInt() ?? 0,
                  wifi: (d['wifi_bytes'] as num?)?.toInt() ?? 0,
                ),
          ];
          final apps = [
            for (final a in (data['apps'] as List? ?? const []))
              if (a is Map) Map<String, dynamic>.from(a),
          ];
          int mob(Map a) => ((_todayOnly ? a['today_mobile_bytes'] : a['mobile_bytes']) as num? ?? 0).toInt();
          int wif(Map a) => ((_todayOnly ? a['today_wifi_bytes'] : a['wifi_bytes']) as num? ?? 0).toInt();
          final shown = apps.where((a) => mob(a) + wif(a) > 0).toList()
            ..sort((a, b) => (mob(b) + wif(b)).compareTo(mob(a) + wif(a)));
          final today = days.isEmpty ? null : days.last;
          final week = days.fold<int>(0, (s, d) => s + d.mobile + d.wifi);
          final top = shown.isEmpty ? 1 : mob(shown.first) + wif(shown.first);
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                _HeroCard(
                  today: (today?.mobile ?? 0) + (today?.wifi ?? 0),
                  mobile: today?.mobile ?? 0,
                  wifi: today?.wifi ?? 0,
                  week: week,
                ),
                const SizedBox(height: 14),
                if (days.isNotEmpty) _WeekChart(days: days),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Кадом барнома чанд МБ'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(visualDensity: VisualDensity.compact),
                      segments: [
                        ButtonSegment(value: true, label: Text(tr('Имрӯз'))),
                        ButtonSegment(value: false, label: Text(tr('7 рӯз'))),
                      ],
                      selected: {_todayOnly},
                      onSelectionChanged: (v) => setState(() => _todayOnly = v.first),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tr('Ба барнома зер кунед, то лимити рӯзонаи интернет (экотрафик) гузоред.'),
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: StateMessage(
                      icon: Icons.data_usage_rounded,
                      title: tr('Ҳанӯз трафик сабт нашудааст'),
                      text: tr(
                        'Маълумот ҳар 10 дақиқа аз телефони фарзанд меояд. Иҷозати «Вақти истифода» бояд фаъол бошад.',
                      ),
                    ),
                  ),
                for (final a in shown)
                  _AppTrafficRow(
                    name: '${a['app_name'] ?? a['package_name']}',
                    iconBase64: a['app_icon']?.toString() ?? '',
                    mobile: mob(a),
                    wifi: wif(a),
                    share: (mob(a) + wif(a)) / math.max(1, top),
                    limitMb: _limits['${a['package_name']}'] ??
                        (a['daily_data_limit_mb'] as num?)?.toInt() ?? 0,
                    todayBytes: ((a['today_mobile_bytes'] as num? ?? 0) +
                            (a['today_wifi_bytes'] as num? ?? 0))
                        .toInt(),
                    onTap: () => _pickLimit(
                      '${a['package_name']}',
                      '${a['app_name'] ?? a['package_name']}',
                      _limits['${a['package_name']}'] ??
                          (a['daily_data_limit_mb'] as num?)?.toInt() ?? 0,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.today,
    required this.mobile,
    required this.wifi,
    required this.week,
  });

  final int today;
  final int mobile;
  final int wifi;
  final int week;

  @override
  Widget build(BuildContext context) {
    final share = today == 0 ? 0.0 : mobile / today;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A49C9), Color(0xFF4A5BE0), Color(0xFF38A5FF)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _mobileColor.withValues(alpha: .3),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Интернети имрӯз'),
            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            formatBytes(today),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: math.max(1, (share * 1000).round()),
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Expanded(
                    flex: math.max(1, ((1 - share) * 1000).round()),
                    child: const ColoredBox(color: Color(0xFF7EF0C8)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _Legend(color: Colors.white, text: tr('Мобилӣ {n}', {'n': formatBytes(mobile)})),
              _Legend(color: const Color(0xFF7EF0C8), text: tr('Wi-Fi {n}', {'n': formatBytes(wifi)})),
              _Legend(
                color: Colors.white54,
                text: tr('7 рӯз: {n}', {'n': formatBytes(week)}),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(
        text,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    ],
  );
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days});
  final List<({DateTime date, int mobile, int wifi})> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final peak = days.fold<int>(1, (m, d) => math.max(m, d.mobile + d.wifi));
    final names = [tr('Дш'), tr('Сш'), tr('Чш'), tr('Пш'), tr('Ҷм'), tr('Шб'), tr('Яш')];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('7 рӯзи охир'), style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final d in days)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: math.max(.03, (d.mobile + d.wifi) / peak),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(7),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          flex: math.max(1, d.mobile),
                                          child: const ColoredBox(
                                            color: _mobileColor,
                                            child: SizedBox.expand(),
                                          ),
                                        ),
                                        if (d.wifi > 0)
                                          Expanded(
                                            flex: d.wifi,
                                            child: const ColoredBox(
                                              color: _wifiColor,
                                              child: SizedBox.expand(),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              names[d.date.weekday - 1],
                              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Dot(color: _mobileColor, text: tr('Мобилӣ')),
                const SizedBox(width: 14),
                _Dot(color: _wifiColor, text: 'Wi-Fi'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ],
  );
}

class _AppTrafficRow extends StatelessWidget {
  const _AppTrafficRow({
    required this.name,
    required this.iconBase64,
    required this.mobile,
    required this.wifi,
    required this.share,
    required this.limitMb,
    required this.todayBytes,
    required this.onTap,
  });

  final String name;
  final String iconBase64;
  final int mobile;
  final int wifi;
  final double share;
  final int limitMb;
  final int todayBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final over = limitMb > 0 && todayBytes >= limitMb * 1048576;
    Widget icon = CircleAvatar(
      radius: 20,
      backgroundColor: _mobileColor.withValues(alpha: .12),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: const TextStyle(color: _mobileColor, fontWeight: FontWeight.w800),
      ),
    );
    if (iconBase64.isNotEmpty) {
      try {
        icon = ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Image.memory(base64Decode(iconBase64), width: 40, height: 40, gaplessPlayback: true),
        );
      } catch (_) {}
    }
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        formatBytes(mobile + wifi),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: SizedBox(
                      height: 7,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final w = box.maxWidth * share.clamp(.02, 1.0);
                          final total = math.max(1, mobile + wifi);
                          return Stack(
                            children: [
                              Container(color: scheme.surfaceContainerHighest),
                              Row(
                                children: [
                                  Container(width: w * mobile / total, color: _mobileColor),
                                  Container(width: w * wifi / total, color: _wifiColor),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Мобилӣ {m} · Wi-Fi {w}', {
                            'm': formatBytes(mobile),
                            'w': formatBytes(wifi),
                          }),
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: (over ? NigohDesign.coral : _mobileColor).withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          over
                              ? tr('Лимит тамом')
                              : limitMb > 0
                              ? tr('{n}/рӯз', {'n': _limitLabel(limitMb)})
                              : tr('Лимит гузоштан'),
                          style: TextStyle(
                            color: over ? NigohDesign.coral : _mobileColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Интихоби лимити рӯзонаи интернет барои як барнома.
class EcoLimitPicker extends StatelessWidget {
  const EcoLimitPicker({super.key, required this.appName, required this.current});
  final String appName;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Экотрафик: {app}', {'app': appName}),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Чанд МБ интернет (мобилӣ + Wi-Fi) ин барнома дар як рӯз истифода карда метавонад. Вақте тамом шавад, барнома то пагоҳ маҳкам мешавад.',
              ),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mb in ecoLimitChoices)
                  ChoiceChip(
                    key: ValueKey('eco-$mb'),
                    label: Text(_limitLabel(mb)),
                    selected: mb == current,
                    showCheckmark: false,
                    selectedColor: _mobileColor,
                    labelStyle: TextStyle(
                      color: mb == current ? Colors.white : scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => Navigator.pop(context, mb),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Бахши «Экотрафик» дар маълумоти барнома: МБ-и имрӯз ва лимити рӯзона.
class EcoTrafficSection extends StatefulWidget {
  const EcoTrafficSection({super.key, required this.app, required this.onLimit});
  final ChildApp app;
  final Future<void> Function(int mb) onLimit;

  @override
  State<EcoTrafficSection> createState() => _EcoTrafficSectionState();
}

class _EcoTrafficSectionState extends State<EcoTrafficSection> {
  late int _limit = widget.app.dailyDataLimitMb;
  bool _busy = false;

  Future<void> _set(int mb) async {
    if (_busy || mb == _limit) return;
    final previous = _limit;
    setState(() {
      _limit = mb;
      _busy = true;
    });
    try {
      await widget.onLimit(mb);
    } catch (e) {
      if (!mounted) return;
      setState(() => _limit = previous);
      showMessage(context, e, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final app = widget.app;
    final used = app.dataBytesToday;
    final limitBytes = _limit * 1048576;
    final progress = limitBytes == 0 ? 0.0 : (used / limitBytes).clamp(0.0, 1.0);
    final over = limitBytes > 0 && used >= limitBytes;
    return Container(
      key: const ValueKey('eco-traffic'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _mobileColor.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _mobileColor.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco_rounded, color: _wifiColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('Экотрафик'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              if (_busy)
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _limit == 0
                ? tr('Имрӯз: {used} · бе лимит', {'used': formatBytes(used)})
                : tr('Имрӯз: {used} аз {limit}', {
                    'used': formatBytes(used),
                    'limit': _limitLabel(_limit),
                  }),
            style: TextStyle(
              color: over ? NigohDesign.coral : scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            tr('Мобилӣ {m} · Wi-Fi {w}', {
              'm': formatBytes(app.dataMobileBytesToday),
              'w': formatBytes(app.dataWifiBytesToday),
            }),
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
          if (_limit > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: over ? NigohDesign.coral : _mobileColor,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            tr('Дар як рӯз чанд МБ иҷозат аст:'),
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final mb in ecoLimitChoices)
                ChoiceChip(
                  key: ValueKey('eco-limit-$mb'),
                  label: Text(_limitLabel(mb)),
                  selected: mb == _limit,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  selectedColor: _mobileColor,
                  labelStyle: TextStyle(
                    color: mb == _limit ? Colors.white : scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  onSelected: _busy ? null : (_) => _set(mb),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
