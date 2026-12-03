// Файл: «Ҳамаи функсияҳо» — NIGOH чӣ кор карда метавонад ва чӣ тавр кор мекунад,
// бо клипҳои кӯтоҳи экранҳои воқеии барнома (WebP-и аниматсионӣ дар assets/clips).

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart' show reducedMotion;

/// Як функсияи NIGOH: ном, шарҳ, қадамҳо ва клипи воқеӣ (агар бошад).
class NigohFeature {
  const NigohFeature({
    required this.id,
    required this.icon,
    required this.color,
    required this.title,
    required this.summary,
    required this.steps,
    this.clip,
    this.where,
    this.isNew = false,
  });

  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String summary;
  final List<String> steps;

  /// Роҳ ба клипи `assets/clips/*.webp`.
  final String? clip;

  /// Дар куҷои барнома ҷойгир аст.
  final String? where;
  final bool isNew;
}

/// Рӯйхати ҳамаи функсияҳо (матнҳо бо забони ҷорӣ).
List<NigohFeature> nigohFeatures() => [
  NigohFeature(
    id: 'ai',
    icon: Icons.auto_awesome_rounded,
    color: NigohDesign.violet,
    title: tr('NIGOH AI'),
    summary: tr(
      'Ёвари зеҳнӣ, ки ҳолати воқеии фарзандро медонад: ҷой, роҳи рӯз, вақти экран ва трафик.',
    ),
    steps: [
      tr('Тугмаи бунафши ✦-ро дар ҳар экран зер кунед.'),
      tr('Савол диҳед: «Имрӯз дар куҷоҳо буд?» ё «Кадом барнома бештар интернет харҷ кард?»'),
      tr('Фармон диҳед: «TikTok-ро банд кун» — NIGOH пеш аз иҷро тасдиқ мепурсад.'),
      tr('Барои саволҳои умумӣ AI дар интернет ҷустуҷӯ карда, манбаъҳоро нишон медиҳад.'),
    ],
    clip: 'assets/clips/ai.webp',
    where: tr('Тугмаи ✦ дар ҳамаи экранҳо'),
    isNew: true,
  ),
  NigohFeature(
    id: 'day_route',
    icon: Icons.route_rounded,
    color: const Color(0xFF4A5BE0),
    title: tr('Роҳи рӯз'),
    summary: tr(
      'Тамоми роҳи фарзанд дар як рӯз бо хати кабуд ва ҳамаи ҷойҳое, ки ӯ дар онҳо буд — бо вақт.',
    ),
    steps: [
      tr('Харитаро кушоед ва «Роҳи рӯз»-ро зер кунед.'),
      tr('Рӯзро интихоб кунед: имрӯз, дирӯз ё то 7 рӯз пеш.'),
      tr('«Ҷойҳо»-ро зер кунед: ҳар ҷой бо вақти омадан, рафтан ва давомнокӣ.'),
      tr('Ба ҷой зер кунед — харита ба он ҷо наздик мешавад.'),
    ],
    clip: 'assets/clips/day_route.webp',
    where: tr('Харита → Роҳи рӯз'),
    isNew: true,
  ),
  NigohFeature(
    id: 'locate',
    icon: Icons.my_location_rounded,
    color: NigohDesign.sky,
    title: tr('Ҳозир пурс'),
    summary: tr(
      'Аз телефони фарзанд ҳамин ҳозир ҷойи навро мепурсад. Агар GPS хомӯш бошад, ба фарзанд хоҳиш меравад, ки онро фаъол кунад.',
    ),
    steps: [
      tr('Дар харита тугмаи 🔄-ро дар корти фарзанд зер кунед.'),
      tr('Телефони фарзанд дар чанд сония ҷойи навро мефиристад.'),
      tr('Агар GPS хомӯш бошад, дар телефони фарзанд огоҳинома бо тугмаи «Фаъол кардан» пайдо мешавад.'),
      tr('Агар ҳозир дастрас набошад, «Роҳи рӯз» ҳамаи ҷойҳои рӯзро нишон медиҳад.'),
    ],
    where: tr('Харита → корти фарзанд'),
    isNew: true,
  ),
  NigohFeature(
    id: 'online',
    icon: Icons.wifi_tethering_rounded,
    color: NigohDesign.mint,
    title: tr('Онлайни фаврӣ'),
    summary: tr(
      'Ҳамин ки дар телефони фарзанд интернети мобилӣ ё Wi-Fi фаъол шавад, NIGOH дар ҳамон сония онлайн мешавад.',
    ),
    steps: [
      tr('Ҳеҷ чиз лозим нест — ин худкор кор мекунад.'),
      tr('Телефони фарзанд пайдо шудани интернетро мебинад ва фавран ба сервер пайваст мешавад.'),
      tr('Ҷой, батарея ва барномаҳо ҳамон дам нав мешаванд; нуқтаи сабз «онлайн»-ро нишон медиҳад.'),
    ],
    isNew: true,
  ),
  NigohFeature(
    id: 'traffic',
    icon: Icons.data_usage_rounded,
    color: const Color(0xFF38A5FF),
    title: tr('Трафик ва экотрафик'),
    summary: tr(
      'Мебинед, ки кадом барнома чанд МБ интернет харҷ кард (мобилӣ ва Wi-Fi), ва ба ҳар барнома лимити МБ дар як рӯз медиҳед.',
    ),
    steps: [
      tr('Барномаҳо → «Трафик ва экотрафик»-ро кушоед.'),
      tr('Имрӯз ё 7 рӯзро интихоб кунед — барномаҳо аз рӯи МБ тартиб дода шудаанд.'),
      tr('Ба барнома зер кунед ва лимит интихоб кунед: 50, 100, 200 МБ…'),
      tr('Вақте МБ тамом шавад, барнома то пагоҳ маҳкам мешавад ва фарзанд сабабашро мебинад.'),
    ],
    clip: 'assets/clips/traffic.webp',
    where: tr('Барномаҳо → Трафик; ё маълумоти барнома → Экотрафик'),
    isNew: true,
  ),
  NigohFeature(
    id: 'apps',
    icon: Icons.apps_rounded,
    color: NigohDesign.blue,
    title: tr('Барномаҳо ва вақти экран'),
    summary: tr(
      'Барномаро бандед, лимити рӯзона ва вақти дарс гузоред, вақти иловагӣ диҳед.',
    ),
    steps: [
      tr('Барномаҳоро кушоед — ҳамаи барномаҳои телефони фарзанд бо вақти имрӯз.'),
      tr('Барномаро банд кунед ё лимит гузоред (масалан 1 соат).'),
      tr('Ба барнома зер кунед: вақти 7 рӯз, сайтҳо, видеоҳо ва экотрафик.'),
    ],
    clip: 'assets/clips/apps.webp',
    where: tr('Поён → Барномаҳо'),
  ),
  NigohFeature(
    id: 'places',
    icon: Icons.shield_rounded,
    color: NigohDesign.mint,
    title: tr('Ҷойҳои бехатар ва роҳи бехатар'),
    summary: tr(
      'Хона, мактаб — вақте фарзанд меояд ё меравад, огоҳӣ мегиред. Масири бехатар дер расиданро нишон медиҳад.',
    ),
    steps: [
      tr('Дар харита нуқтаро дароз пахш кунед ё «Ҷойҳои бехатар»-ро кушоед.'),
      tr('Ном ва радиусро интихоб кунед.'),
      tr('Барои ҳар ҷой қоида гузоред: масалан дар мактаб бозиҳо баста.'),
    ],
    where: tr('Харита → Ҷойҳои бехатар'),
  ),
  NigohFeature(
    id: 'chat',
    icon: Icons.forum_rounded,
    color: NigohDesign.pink,
    title: tr('Чат, занг ва SOS'),
    summary: tr(
      'Паём ва занги овозӣ бе барномаҳои бегона. Тугмаи SOS дар телефони фарзанд фавран шуморо огоҳ мекунад.',
    ),
    steps: [
      tr('Чатро кушоед ва ба фарзанд нависед ё занг занед.'),
      tr('SOS ҳатто дар реҷаи бесадо бо садои баланд меояд.'),
    ],
    where: tr('Поён → Чат'),
  ),
  NigohFeature(
    id: 'routines',
    icon: Icons.bedtime_rounded,
    color: NigohDesign.violet,
    title: tr('Реҷаи хоб ва дарс'),
    summary: tr(
      'Дар вақти хоб ва дарс барномаҳои фароғатӣ худкор маҳкам мешаванд; занг ва паём кор мекунанд.',
    ),
    steps: [
      tr('Барномаҳо → «Реҷаҳо ва ҳисобот».'),
      tr('Вақти хоб ва рӯзҳои дарсро интихоб кунед.'),
    ],
    where: tr('Барномаҳо → Реҷаҳо'),
  ),
  NigohFeature(
    id: 'web',
    icon: Icons.travel_explore_rounded,
    color: NigohDesign.amber,
    title: tr('Филтри сайтҳо'),
    summary: tr(
      'Сайтҳои нобоб аз рӯи синну сол баста мешаванд; сайтҳои кушодашударо мебинед.',
    ),
    steps: [
      tr('Барномаҳо → «Филтри сайтҳо»-ро кушоед.'),
      tr('Сатҳро интихоб кунед ё сайти алоҳидаро банд кунед.'),
    ],
    where: tr('Барномаҳо → Филтри сайтҳо'),
  ),
  NigohFeature(
    id: 'requests',
    icon: Icons.more_time_rounded,
    color: NigohDesign.coral,
    title: tr('Дархости вақт'),
    summary: tr(
      'Фарзанд аз телефонаш вақти иловагӣ мепурсад; шумо бо як зер кардан иҷозат медиҳед ё рад мекунед.',
    ),
    steps: [
      tr('Дархост дар экрани «Оила» ва огоҳинома пайдо мешавад.'),
      tr('«Иҷозат»-ро зер кунед — вақт ҳамон дам илова мешавад.'),
    ],
    where: tr('Оила → Дархостҳо'),
  ),
];

/// Экрани «Ҳамаи функсияҳо».
class AllFeaturesScreen extends StatelessWidget {
  const AllFeaturesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final features = nigohFeatures();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(tr('Ҳамаи функсияҳо')),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Text(
                tr(
                  'NIGOH чӣ кор карда метавонад ва чӣ тавр кор мекунад. Ба функсия зер кунед — видеои кӯтоҳи экрани воқеиро мебинед.',
                ),
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList.separated(
              itemCount: features.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _FeatureCard(
                feature: features[i],
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FeatureDetailScreen(feature: features[i]),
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

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature, required this.onTap});
  final NigohFeature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final f = feature;
    return Material(
      key: ValueKey('feature-${f.id}'),
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Hero(
                tag: 'feature-icon-${f.id}',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [f.color, Color.lerp(f.color, Colors.white, .25)!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: f.color.withValues(alpha: .3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(f.icon, color: Colors.white, size: 26),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            f.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        if (f.isNew) ...[
                          const SizedBox(width: 6),
                          _Badge(text: tr('Нав'), color: f.color),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      f.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                f.clip != null
                    ? Icons.play_circle_fill_rounded
                    : Icons.chevron_right_rounded,
                color: f.clip != null ? f.color : scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w800,
        fontSize: 10.5,
      ),
    ),
  );
}

/// Саҳифаи як функсия: клипи воқеӣ, шарҳ ва қадамҳо.
class FeatureDetailScreen extends StatelessWidget {
  const FeatureDetailScreen({super.key, required this.feature});
  final NigohFeature feature;

  @override
  Widget build(BuildContext context) {
    final f = feature;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(f.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (f.clip != null)
            Center(child: _ClipPhone(asset: f.clip!, color: f.color))
          else
            _IconHero(feature: f),
          const SizedBox(height: 22),
          Text(
            f.summary,
            style: const TextStyle(fontSize: 16.5, height: 1.4, fontWeight: FontWeight.w600),
          ),
          if (f.where != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.place_outlined, size: 18, color: f.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    f.where!,
                    style: TextStyle(color: f.color, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(
            tr('Чӣ тавр кор мекунад'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < f.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: f.color.withValues(alpha: .14),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(color: f.color, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        f.steps[i],
                        style: TextStyle(height: 1.35, color: scheme.onSurface),
                      ),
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

/// Клипи воқеӣ дар чорчӯбаи телефон (WebP худ ба худ такрор мешавад).
class _ClipPhone extends StatelessWidget {
  const _ClipPhone({required this.asset, required this.color});
  final String asset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width * .62).clamp(200.0, 300.0);
    return Container(
      key: const ValueKey('feature-clip'),
      width: width,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFF14171F),
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .35),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AspectRatio(
          aspectRatio: 390 / 844,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                asset,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (context, _, _) => ColoredBox(
                  color: color.withValues(alpha: .15),
                  child: Icon(Icons.play_circle_outline_rounded, color: color, size: 48),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.fiber_manual_record_rounded, color: Color(0xFFFF4D5E), size: 10),
                      const SizedBox(width: 4),
                      Text(
                        tr('Экрани воқеӣ'),
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Барои функсияҳои бе клип: нишонаи калони ҳаракаткунанда.
class _IconHero extends StatefulWidget {
  const _IconHero({required this.feature});
  final NigohFeature feature;

  @override
  State<_IconHero> createState() => _IconHeroState();
}

class _IconHeroState extends State<_IconHero> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reducedMotion(context) && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.feature;
    return SizedBox(
      height: 200,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Opacity(
                opacity: (1 - ((_c.value + i / 3) % 1)).clamp(0.0, 1.0) * .5,
                child: Container(
                  width: 90 + 110 * ((_c.value + i / 3) % 1),
                  height: 90 + 110 * ((_c.value + i / 3) % 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: f.color, width: 2),
                  ),
                ),
              ),
            Hero(
              tag: 'feature-icon-${f.id}',
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [f.color, Color.lerp(f.color, Colors.white, .3)!],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: f.color.withValues(alpha: .4), blurRadius: 30),
                  ],
                ),
                child: Icon(f.icon, color: Colors.white, size: 46),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
