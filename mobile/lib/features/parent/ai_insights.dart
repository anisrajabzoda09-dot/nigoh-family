// Файл: NIGOH AI-и фаъол — кортҳои «AI мушоҳида кард» (батарея, вақти экран, барномаи нав,
// истифода дар шаб ва ғ.) бо тугмаи «Аз AI пурсед» ва корти «Ҳафтаи фарзанд».

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';

/// Як мушоҳидаи NIGOH AI.
class AiInsight {
  const AiInsight({
    required this.kind,
    required this.level,
    required this.icon,
    required this.title,
    required this.body,
    required this.ask,
  });

  factory AiInsight.fromJson(Map<String, dynamic> json) => AiInsight(
    kind: '${json['kind'] ?? ''}',
    level: '${json['level'] ?? 'info'}',
    icon: '${json['icon'] ?? ''}',
    title: '${json['title'] ?? ''}',
    body: '${json['body'] ?? ''}',
    ask: '${json['ask'] ?? ''}',
  );

  final String kind;
  final String level;
  final String icon;
  final String title;
  final String body;
  final String ask;

  Color get color => switch (level) {
    'warn' => NigohDesign.coral,
    'action' => NigohDesign.amber,
    'good' => NigohDesign.mint,
    _ => NigohDesign.blue,
  };

  IconData get iconData => switch (icon) {
    'battery' => Icons.battery_alert_rounded,
    'offline' => Icons.signal_wifi_off_rounded,
    'request' => Icons.more_time_rounded,
    'screen_up' => Icons.trending_up_rounded,
    'screen_down' => Icons.emoji_events_rounded,
    'new_app' => Icons.new_releases_rounded,
    'night' => Icons.bedtime_rounded,
    'shield' => Icons.shield_moon_rounded,
    'route' => Icons.route_rounded,
    _ => Icons.auto_awesome_rounded,
  };
}

/// Панели «NIGOH AI мушоҳида кард»: корти «Ҳафта» ва мушоҳидаҳои имрӯз (уфуқӣ).
class AiInsightsPanel extends StatefulWidget {
  const AiInsightsPanel({
    super.key,
    required this.api,
    required this.childId,
    required this.childName,
    required this.onAsk,
    required this.onOpenWeek,
    this.compact = false,
  });

  final NigohApi api;
  final int childId;
  final String childName;
  final ValueChanged<String> onAsk;
  final VoidCallback onOpenWeek;

  /// Дар чати AI — бе сарлавҳаи калон.
  final bool compact;

  @override
  State<AiInsightsPanel> createState() => _AiInsightsPanelState();
}

class _AiInsightsPanelState extends State<AiInsightsPanel> {
  List<AiInsight> _items = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AiInsightsPanel old) {
    super.didUpdateWidget(old);
    if (old.childId != widget.childId) {
      setState(() {
        _items = const [];
        _loaded = false;
      });
      _load();
    }
  }

  Future<void> _load() async {
    final id = widget.childId;
    try {
      final data = await widget.api.aiInsights(id);
      final list = [
        for (final raw in (data['insights'] as List? ?? const []))
          if (raw is Map) AiInsight.fromJson(Map<String, dynamic>.from(raw)),
      ];
      if (mounted && id == widget.childId) {
        setState(() {
          _items = list;
          _loaded = true;
        });
      }
    } catch (_) {
      // Мушоҳидаҳо иловагӣ ҳастанд — бе интернет панел танҳо корти «Ҳафта»-ро нишон медиҳад.
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      key: const ValueKey('ai-insights'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: widget.compact ? 8 : 10),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: NigohDesign.violet,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('NIGOH AI мушоҳида кард'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: widget.compact ? 13.5 : 15.5,
                  ),
                ),
              ),
              if (!_loaded)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.outline,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 156,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _PressScale(
                child: _WeekCard(
                  name: widget.childName,
                  onTap: widget.onOpenWeek,
                ),
              ),
              for (final (i, item) in _items.indexed)
                FadeIn(
                  index: i,
                  child: _PressScale(
                    child: _InsightCard(
                      item: item,
                      onAsk: () => widget.onAsk(item.ask),
                    ),
                  ),
                ),
              if (_loaded && _items.isEmpty) const _AllGoodCard(),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('open-week-story'),
        onTap: onTap,
        child: Ink(
          width: 150,
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4357E0), Color(0xFF7C5CFF), Color(0xFFEC4899)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .22),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                tr('Ҳафтаи {name}', {'name': name}),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('Ҳикояи 7 рӯз'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .85),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.item, required this.onAsk});

  final AiInsight item;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = item.color;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Container(
        key: ValueKey('insight-${item.kind}'),
        width: 236,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            color.withValues(alpha: .07),
            scheme.surfaceContainerLow,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: .28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.iconData, size: 18, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                item.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12.8,
                  height: 1.3,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ValueKey('insight-ask-${item.kind}'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: NigohDesign.violet,
                ),
                onPressed: onAsk,
                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                label: Text(tr('Аз AI пурсед')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllGoodCard extends StatelessWidget {
  const _AllGoodCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          NigohDesign.mint.withValues(alpha: .08),
          scheme.surfaceContainerLow,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded, color: NigohDesign.mint),
          const Spacer(),
          Text(
            tr('Ҳамааш ором аст'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            tr('Имрӯз чизи ташвишовар нест.'),
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.8),
          ),
        ],
      ),
    );
  }
}

/// Корт ҳангоми ламс каме хурд мешавад — ҳисси тугмаи воқеӣ.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});

  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && !reducedMotion(context) ? .97 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}
