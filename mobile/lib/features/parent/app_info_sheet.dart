// Файл: равзанаи «Маълумот дар бораи барнома» барои волидайн —
// насб, истифодаи имрӯз/дирӯз/ҳафта, вақти охирин ва сайтҳои кушодашуда.

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/app_categories.dart';
import '../../core/models.dart';
import '../../l10n/l10n.dart';
import 'traffic_report.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';
import 'family_controller.dart';

/// Маълумоти пурраи як барнома, ки аз `GET /apps/{package}/info` меояд.
class AppInfoData {
  const AppInfoData({
    required this.installedAt,
    required this.firstSeenAt,
    required this.lastUsedAt,
    required this.today,
    required this.yesterday,
    required this.total,
    required this.average,
    required this.activeDays,
    required this.days,
    required this.isBrowser,
    required this.sites,
    required this.sitesToday,
    required this.isInstalled,
    this.videos = const [],
    this.historyDays = 3,
  });

  /// Видеоҳо ва рилсҳои тамошокарда (танҳо барои YouTube), навтарин аввал.
  final List<VideoView> videos;
  final int historyDays;

  final DateTime? installedAt;
  final DateTime? firstSeenAt;
  final DateTime? lastUsedAt;
  final int today;
  final int yesterday;
  final int total;
  final int average;
  final int activeDays;
  final List<(DateTime, int)> days;
  final bool isBrowser;
  final List<SiteVisit> sites;
  final int sitesToday;
  final bool isInstalled;

  factory AppInfoData.fromJson(Map<String, dynamic> j) {
    final app = (j['app'] as Map?)?.cast<String, dynamic>() ?? const {};
    final usage = (j['usage'] as Map?)?.cast<String, dynamic>() ?? const {};
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    return AppInfoData(
      installedAt: parseServerTime(app['installed_at']),
      firstSeenAt: parseServerTime(app['first_seen_at']),
      lastUsedAt: parseServerTime(usage['last_used_at']),
      today: n(usage['today']),
      yesterday: n(usage['yesterday']),
      total: n(usage['total']),
      average: n(usage['average']),
      activeDays: n(usage['active_days']),
      days: [
        for (final d in (usage['days'] as List?) ?? const [])
          if (d is Map && DateTime.tryParse('${d['date']}') != null)
            (DateTime.parse('${d['date']}'), n(d['minutes'])),
      ],
      isBrowser: j['is_browser'] == true,
      sites: [
        for (final s in (j['sites'] as List?) ?? const [])
          if (s is Map) SiteVisit.fromJson(s.cast<String, dynamic>()),
      ],
      sitesToday: n(j['sites_today']),
      isInstalled: app['is_installed'] != false,
      videos: [
        for (final v in (j['videos'] as List?) ?? const [])
          if (v is Map) VideoView.fromJson(v.cast<String, dynamic>()),
      ],
      historyDays: n(j['history_days']) == 0 ? 3 : n(j['history_days']),
    );
  }
}

/// Як видео ё рилси YouTube, ки фарзанд тамошо кардааст.
class VideoView {
  const VideoView(this.title, this.isShort, this.viewedAt);
  final String title;
  final bool isShort;
  final DateTime? viewedAt;

  factory VideoView.fromJson(Map<String, dynamic> j) => VideoView(
    j['title']?.toString() ?? '',
    j['kind'] == 'short',
    parseServerTime(j['viewed_at']),
  );
}

/// Як сайт (домен), ки фарзанд дар браузер кушодааст.
class SiteVisit {
  const SiteVisit(this.domain, this.visits, this.lastVisitAt);
  final String domain;
  final int visits;
  final DateTime? lastVisitAt;

  factory SiteVisit.fromJson(Map<String, dynamic> j) => SiteVisit(
    j['domain']?.toString() ?? '',
    (j['visits'] as num?)?.toInt() ?? 0,
    parseServerTime(j['last_visit_at']),
  );
}

/// Равзанаро барои [app]-и фарзанд кушода, маълумотро аз сервер мегирад.
Future<void> showAppInfoSheet(
  BuildContext context, {
  required NigohApi api,
  required int childId,
  required ChildApp app,
  Future<void> Function(int mb)? onDataLimit,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: .86,
    minChildSize: .5,
    maxChildSize: .96,
    builder: (_, scroll) => AppInfoSheet(
      api: api,
      childId: childId,
      app: app,
      scrollController: scroll,
      onDataLimit: onDataLimit,
    ),
  ),
);

/// Мундариҷаи равзанаи маълумоти барнома.
class AppInfoSheet extends StatefulWidget {
  const AppInfoSheet({
    super.key,
    required this.api,
    required this.childId,
    required this.app,
    this.scrollController,
    this.onDataLimit,
  });

  /// Экотрафик: лимити рӯзонаи МБ-ро иваз мекунад (null — бахш нишон дода намешавад).
  final Future<void> Function(int mb)? onDataLimit;

  final NigohApi api;
  final int childId;
  final ChildApp app;
  final ScrollController? scrollController;

  @override
  State<AppInfoSheet> createState() => _AppInfoSheetState();
}

class _AppInfoSheetState extends State<AppInfoSheet> {
  late Future<AppInfoData> _future = _load();

  Future<AppInfoData> _load() async => AppInfoData.fromJson(
    await widget.api.appInfo(widget.childId, widget.app.packageName),
  );

  void _retry() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return FutureBuilder<AppInfoData>(
      future: _future,
      builder: (context, snap) {
        final children = <Widget>[_Header(app: app)];
        if (snap.hasError) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 32),
              child: StateMessage(
                icon: Icons.cloud_off_rounded,
                title: tr('Маълумот гирифта нашуд'),
                text: '${snap.error}',
                actionLabel: tr('Аз нав кӯшиш'),
                onAction: _retry,
                error: true,
              ),
            ),
          );
        } else if (!snap.hasData) {
          children.add(
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        } else {
          children.addAll(_body(context, snap.data!));
        }
        return ListView(
          key: const ValueKey('app-info-sheet'),
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: children,
        );
      },
    );
  }

  List<Widget> _body(BuildContext context, AppInfoData info) {
    final app = widget.app;
    final schedule = app.schedule;
    return [
      const SizedBox(height: 18),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.9,
        children: [
          _StatTile(
            key: const ValueKey('info-today'),
            label: tr('Имрӯз'),
            value: formatMinutes(info.today),
            icon: Icons.today_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          _StatTile(
            key: const ValueKey('info-yesterday'),
            label: tr('Дирӯз'),
            value: formatMinutes(info.yesterday),
            icon: Icons.history_rounded,
            color: NigohDesign.violet,
          ),
          _StatTile(
            label: tr('7 рӯз ҷамъ'),
            value: formatMinutes(info.total),
            icon: Icons.stacked_bar_chart_rounded,
            color: Theme.of(context).colorScheme.secondary,
          ),
          _StatTile(
            label: tr('Миёна дар рӯз'),
            value: formatMinutes(info.average),
            icon: Icons.av_timer_rounded,
            color: NigohDesign.amber,
          ),
        ],
      ),
      if (info.days.isNotEmpty) ...[
        const SizedBox(height: 18),
        _SectionTitle(tr('Вақти истифода дар 7 рӯз')),
        const SizedBox(height: 10),
        _WeekBars(days: info.days, limit: app.effectiveLimitMinutes),
      ],
      if (widget.onDataLimit != null) ...[
        const SizedBox(height: 18),
        EcoTrafficSection(app: app, onLimit: widget.onDataLimit!),
      ],
      const SizedBox(height: 18),
      _SectionTitle(tr('Маълумот')),
      const SizedBox(height: 6),
      _InfoRow(
        key: const ValueKey('info-installed'),
        icon: Icons.download_done_rounded,
        label: tr('Насб шудааст'),
        value: _date(info.installedAt) ?? tr('Маълум нест'),
      ),
      _InfoRow(
        icon: Icons.visibility_rounded,
        label: tr('NIGOH бори аввал дид'),
        value: _date(info.firstSeenAt) ?? '—',
      ),
      _InfoRow(
        icon: Icons.schedule_rounded,
        label: tr('Охирин истифода'),
        value: info.lastUsedAt == null
            ? tr('Истифода нашудааст')
            : timeAgo(info.lastUsedAt),
      ),
      _InfoRow(
        icon: Icons.calendar_month_rounded,
        label: tr('Рӯзҳои фаъол'),
        value: tr('{n} аз 7', {'n': info.activeDays}),
      ),
      _InfoRow(
        icon: Icons.timer_outlined,
        label: tr('Лимити рӯзона'),
        value: app.dailyLimitMinutes > 0
            ? formatMinutes(app.effectiveLimitMinutes)
            : tr('Бе лимит'),
      ),
      if (schedule.enabled)
        _InfoRow(
          icon: Icons.menu_book_rounded,
          label: tr('Вақти дарс'),
          value: '${schedule.start}–${schedule.end}',
        ),
      _InfoRow(
        icon: Icons.category_rounded,
        label: tr('Гурӯҳ'),
        value: categoryOf(app).label,
      ),
      if (!info.isInstalled)
        _InfoRow(
          icon: Icons.delete_outline_rounded,
          label: tr('Ҳолат'),
          value: tr('Аз телефон нест карда шудааст'),
        ),
      if (info.videos.isNotEmpty ||
          app.packageName == 'com.google.android.youtube') ...[
        const SizedBox(height: 18),
        _SectionTitle(
          tr('Видеоҳои тамошокарда'),
          trailing: tr('{n} рӯзи охир', {'n': info.historyDays}),
        ),
        const SizedBox(height: 8),
        if (info.videos.isEmpty)
          _EmptyHint(
            icon: Icons.smart_display_rounded,
            text: tr(
              'Ҳанӯз видео сабт нашудааст. Номи видеоҳо ва рилсҳо пас аз навсозии телефони фарзанд пайдо мешаванд.',
            ),
          )
        else
          for (final video in info.videos) _VideoRow(video: video),
      ],
      if (info.isBrowser) ...[
        const SizedBox(height: 18),
        _SectionTitle(
          tr('Сайтҳои кушодашуда'),
          trailing: tr('{n} рӯзи охир', {'n': info.historyDays}),
        ),
        const SizedBox(height: 8),
        if (info.sites.isEmpty)
          _EmptySites()
        else
          for (final site in info.sites) _SiteRow(site: site),
      ],
    ];
  }

  static String? _date(DateTime? t) {
    if (t == null) return null;
    final l = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.day)}.${two(l.month)}.${l.year}, ${two(l.hour)}:${two(l.minute)}';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.app});
  final ChildApp app;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        NigohAppIcon(
          icon: app.iconBase64,
          seed: app.packageName,
          size: 58,
          locked: app.blocked,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                app.packageName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Pill(
                    app.blocked ? tr('Баста') : tr('Кушода'),
                    color: app.blocked ? scheme.error : scheme.primary,
                    icon: app.blocked
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded,
                  ),
                  if (app.alwaysAllowed)
                    Pill(
                      tr('Ҳамеша иҷозат'),
                      color: scheme.secondary,
                      icon: Icons.verified_user_rounded,
                    ),
                  if (app.isNew) Pill(tr('Нав'), color: NigohDesign.amber),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
    ],
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Сутунҳои вақти истифода дар 7 рӯз; рӯзи имрӯз ва рӯзҳои аз лимит гузашта ҷудо ранг мешаванд.
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.days, required this.limit});
  final List<(DateTime, int)> days;
  final int limit;

  static const _weekday = ['Дш', 'Сш', 'Чш', 'Пш', 'Ҷм', 'Шб', 'Яш'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final peak = days.fold<int>(limit, (m, d) => d.$2 > m ? d.$2 : m);
    final top = peak <= 0 ? 1 : peak;
    final shown = days.length > 7 ? days.sublist(days.length - 7) : days;
    return Container(
      height: 150,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < shown.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      shown[i].$2 == 0 ? '' : '${shown[i].$2}',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Flexible(
                      child: FractionallySizedBox(
                        heightFactor: (shown[i].$2 / top).clamp(.03, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: _barColors(
                                scheme,
                                shown[i].$2,
                                today: i == shown.length - 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(_weekday[shown[i].$1.weekday - 1]),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: i == shown.length - 1
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: i == shown.length - 1
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Color> _barColors(
    ColorScheme scheme,
    int minutes, {
    required bool today,
  }) {
    if (limit > 0 && minutes >= limit) {
      return [scheme.error.withValues(alpha: .7), scheme.error];
    }
    final base = today ? scheme.primary : scheme.primary.withValues(alpha: .55);
    return [base.withValues(alpha: .55), base];
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 19, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteRow extends StatelessWidget {
  const _SiteRow({required this.site});
  final SiteVisit site;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = NigohDesign.accentFor(site.domain);
    final letter = site.domain.isEmpty ? '?' : site.domain[0].toUpperCase();
    return Container(
      key: ValueKey('site-${site.domain}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: accent.withValues(alpha: .18),
            child: Text(
              letter,
              style: TextStyle(color: accent, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  site.domain,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  tr('Охирин бор: {time}', {'time': timeAgo(site.lastVisitAt)}),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Pill(tr('{n} бор', {'n': site.visits}), color: scheme.primary),
        ],
      ),
    );
  }
}

class _EmptySites extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.travel_explore_rounded, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(
                'Ҳанӯз сайт сабт нашудааст. Сайтҳо вақте пайдо мешаванд, ки дар телефони фарзанд NIGOH 3 ва «Accessibility» фаъол бошад.',
              ),
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoRow extends StatelessWidget {
  const _VideoRow({required this.video});
  final VideoView video;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = video.isShort ? NigohDesign.pink : scheme.error;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              video.isShort
                  ? Icons.slow_motion_video_rounded
                  : Icons.play_arrow_rounded,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  timeAgo(video.viewedAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(video.isShort ? 'Shorts' : tr('Видео'), color: color),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
