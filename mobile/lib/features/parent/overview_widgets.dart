// Файл: блокҳои саҳифаи асосии волид дар услуби NIGOH 3.1 — корти торики
// «вақти экран», доираҳои амалҳои зуд ва рӯйхати «фаъолияти имрӯз».

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/theme.dart';
import 'family_controller.dart';

/// Корти асосии торик: вақти экрани имрӯзаи ҳамаи фарзандон ва тақсимоти он.
class FamilyHeroCard extends StatelessWidget {
  const FamilyHeroCard({
    super.key,
    required this.children,
    this.actions = const [],
  });
  final List<FamilyChild> children;

  /// Амалҳои зуд, ки дар поёни корт ҳамчун доираҳои шишагин нишон дода мешаванд.
  final List<QuickCircle> actions;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paired = children.where((c) => c.paired).toList();
    final total = paired.fold<int>(0, (s, c) => s + c.usageMinutesToday);
    final blocked = paired.fold<int>(0, (s, c) => s + c.blockedCount);
    final online = paired.where((c) => !isOfflineChild(c)).length;
    return Container(
      key: const ValueKey('family-hero'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF2A3466), NigohPalette.dusk]
              : const [Color(0xFF16204A), Color(0xFF0B1230)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1230).withValues(alpha: dark ? .5 : .25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Вақти экрани имрӯз'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .72),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMinutes(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _GlassChip(
                    icon: Icons.circle,
                    text: tr('{n} онлайн', {'n': online}),
                    color: NigohDesign.mint,
                  ),
                  const SizedBox(height: 6),
                  _GlassChip(
                    icon: Icons.lock_rounded,
                    text: tr('{n} баста', {'n': blocked}),
                    color: const Color(0xFFFF8A94),
                  ),
                ],
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                for (final action in actions)
                  Expanded(
                    child: InkWell(
                      key: action.key,
                      borderRadius: BorderRadius.circular(14),
                      onTap: action.onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: .12),
                              ),
                              child: Icon(
                                action.icon,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              action.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .85),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Як амали зуд: доираи ранга бо нишона ва номи кӯтоҳ дар зер.
class QuickCircle {
  const QuickCircle({
    required this.icon,
    required this.label,
    required this.onTap,
    this.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Key? key;
}

/// Рӯйхати «Фаъолияти имрӯз»: барномаҳое, ки фарзандон имрӯз бештар истифода карданд.
class TodayActivityList extends StatelessWidget {
  const TodayActivityList({
    super.key,
    required this.children,
    required this.onOpenApps,
  });
  final List<FamilyChild> children;
  final ValueChanged<FamilyChild> onOpenApps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <(FamilyChild, ChildApp)>[
      for (final child in children)
        for (final app in child.apps)
          if (app.usageMinutesToday > 0) (child, app),
    ]..sort((a, b) => b.$2.usageMinutesToday.compareTo(a.$2.usageMinutesToday));
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      key: const ValueKey('today-activity'),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: softShadow(context),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final (child, app) in rows.take(5))
            InkWell(
              onTap: () => onOpenApps(child),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    NigohAppIcon(
                      icon: app.iconBase64,
                      seed: app.packageName,
                      size: 40,
                      locked: app.blocked,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            child.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMinutes(app.usageMinutesToday),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color:
                            app.dailyLimitMinutes > 0 &&
                                app.usageMinutesToday >=
                                    app.effectiveLimitMinutes
                            ? scheme.error
                            : scheme.onSurface,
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
}

/// Сояи мулоими кортҳо (дар торик — ҳеҷ).
List<BoxShadow> softShadow(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const []
    : [
        BoxShadow(
          color: const Color(0xFF1B2559).withValues(alpha: .07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
