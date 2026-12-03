// Файл: шиносоӣ бо NIGOH — 4 саҳифаи кӯтоҳ бо графикаи зинда.
// Харита воқеӣ аст (OpenStreetMap, Душанбе); хати кабуд — намунаи «Роҳи рӯз».

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../ui/map_tiles.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';
import 'dushanbe_route.dart';

const _routeBlue = Color(0xFF4A5BE0);

class ProductTourScreen extends StatefulWidget {
  const ProductTourScreen({
    super.key,
    required this.identity,
    required this.onDone,
    this.replay = false,
  });

  final String identity;
  final Future<void> Function() onDone;
  final bool replay;

  // v2: шиносоии нав — ҳамаи корбарон онро як бор мебинанд.
  static String _storageKey(String identity) =>
      'nigoh.product_tour.v2.${identity.trim().toLowerCase()}';

  static Future<bool> isDone(String identity) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_storageKey(identity)) ?? false;
  }

  static Future<void> markDone(String identity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_storageKey(identity), true);
  }

  static Future<void> open(BuildContext context, {required String identity}) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (routeContext) => ProductTourScreen(
          identity: identity,
          replay: true,
          onDone: () async => Navigator.of(routeContext).pop(),
        ),
      ),
    );
  }

  @override
  State<ProductTourScreen> createState() => _ProductTourScreenState();
}

/// Як саҳифаи шиносоӣ.
class _Slide {
  const _Slide({
    required this.title,
    required this.text,
    required this.chips,
    required this.colors,
    required this.visual,
  });

  final String title;
  final String text;
  final List<(IconData, String)> chips;
  final List<Color> colors;
  final Widget Function(Animation<double> loop, bool active) visual;
}

class _ProductTourScreenState extends State<ProductTourScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pages = PageController();
  late final AnimationController _loop;
  int _page = 0;
  bool _finishing = false;

  List<_Slide> get _slides => [
    _Slide(
      title: tr('Оилаатон — дар як нигоҳ'),
      text: tr(
        'Телефони фарзандро пайваст кунед: онлайн, батарея, вақти экран ва дархостҳо — ҳама дар як экран.',
      ),
      chips: [
        (Icons.wifi_tethering_rounded, tr('Онлайни фаврӣ')),
        (Icons.battery_charging_full_rounded, tr('Батарея')),
        (Icons.more_time_rounded, tr('Дархости вақт')),
      ],
      colors: const [Color(0xFF1C2563), Color(0xFF3A49C9)],
      visual: (loop, active) => _FamilyVisual(loop: loop),
    ),
    _Slide(
      title: tr('Ҳамеша медонед, ки куҷост'),
      text: tr(
        'Харитаи зинда ва «Роҳи рӯз»: тамоми роҳи фарзанд бо хати кабуд ва ҷойҳое, ки дар онҳо буд.',
      ),
      chips: [
        (Icons.route_rounded, tr('Роҳи рӯз')),
        (Icons.my_location_rounded, tr('Ҳозир пурс')),
        (Icons.shield_rounded, tr('Ҷойҳои бехатар')),
      ],
      colors: const [Color(0xFF0E2A4A), Color(0xFF4A5BE0)],
      visual: (loop, active) => _MapVisual(active: active),
    ),
    _Slide(
      title: tr('Вақти экран ва интернет — таҳти назорат'),
      text: tr(
        'Лимити вақт, бастани барнома, реҷаи хоб ва экотрафик: ба ҳар барнома чанд МБ дар рӯз.',
      ),
      chips: [
        (Icons.timer_outlined, tr('Лимити вақт')),
        (Icons.data_usage_rounded, tr('Экотрафик')),
        (Icons.bedtime_rounded, tr('Реҷаи хоб')),
      ],
      colors: const [Color(0xFF0B3B36), Color(0xFF19B88A)],
      visual: (loop, active) => _ControlVisual(loop: loop),
    ),
    _Slide(
      title: tr('NIGOH AI ва SOS — доим дар канор'),
      text: tr(
        'Бипурсед: «Имрӯз дар куҷоҳо буд?» — AI бо маълумоти воқеӣ ҷавоб медиҳад. Чат, занг ва SOS дар як ҷо.',
      ),
      chips: [
        (Icons.auto_awesome_rounded, tr('NIGOH AI')),
        (Icons.forum_rounded, tr('Чат ва занг')),
        (Icons.sos_rounded, 'SOS'),
      ],
      colors: const [Color(0xFF2A145C), Color(0xFF7C5CFF)],
      visual: (loop, active) => _AiVisual(loop: loop),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reducedMotion(context)) {
      _loop.stop();
      _loop.value = .6;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _loop.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      await ProductTourScreen.markDone(widget.identity);
      await widget.onDone();
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  void _next() {
    if (_page == _slides.length - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    final slide = slides[_page];
    final last = _page == slides.length - 1;
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: slide.colors,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    if (widget.replay)
                      IconButton(
                        tooltip: tr('Пӯшидан'),
                        onPressed: _finishing ? null : widget.onDone,
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      )
                    else
                      const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        key: const ValueKey('tour-progress'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < slides.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _page ? 26 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: i == _page ? 1 : .35),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${_page + 1}/${slides.length}',
                      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                    ),
                    if (!widget.replay && !last)
                      TextButton(
                        key: const ValueKey('tour-skip'),
                        onPressed: _finishing ? null : _finish,
                        child: Text(
                          tr('Гузаштан'),
                          style: const TextStyle(color: Colors.white),
                        ),
                      )
                    else
                      const SizedBox(width: 12),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  key: const ValueKey('product-tour-pages'),
                  controller: _pages,
                  itemCount: slides.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) => _SlideView(
                    slide: slides[index],
                    loop: _loop,
                    active: index == _page,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: Row(
                  children: [
                    if (_page > 0)
                      IconButton.filledTonal(
                        key: const ValueKey('tour-back'),
                        tooltip: tr('Қафо'),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: .16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _pages.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const SizedBox(width: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('tour-next'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: slide.colors.last,
                          minimumSize: const Size(0, 54),
                          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        onPressed: _finishing ? null : _next,
                        icon: _finishing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                        label: Text(last ? tr('Оғоз мекунем') : tr('Баъдӣ')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.loop, required this.active});
  final _Slide slide;
  final Animation<double> loop;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 700;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
            // Дар экрани паст расм хурд мешавад, вале ҳеҷ гоҳ берун намебарояд.
            child: LayoutBuilder(
              builder: (context, box) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: math.min(box.maxWidth, 380),
                    child: AnimatedScale(
                      scale: active ? 1 : .92,
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: slide.visual(loop, active),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? 12 : 20),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 23 : 27,
              fontWeight: FontWeight.w900,
              height: 1.15,
              letterSpacing: -.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slide.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .82),
              fontSize: compact ? 14 : 15.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (icon, label) in slide.chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Colors.white.withValues(alpha: .22)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: compact ? 6 : 12),
        ],
      ),
    );
  }
}

/// Шиша: корти нимшаффоф бо ҳошияи нарм.
class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.padding = const EdgeInsets.all(14), this.radius = 22});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .96),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .22),
          blurRadius: 30,
          offset: const Offset(0, 14),
        ),
      ],
    ),
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Color(0xFF141826)),
      child: child,
    ),
  );
}

// ---------- 1. Оила ----------

class _FamilyVisual extends StatelessWidget {
  const _FamilyVisual({required this.loop});
  final Animation<double> loop;

  @override
  Widget build(BuildContext context) {
    final kids = [
      ('А', tr('Алиҷон'), tr('Дар роҳ'), 88, const Color(0xFF1E88E5), const Color(0xFFEC4899)),
      ('М', tr('Мадина'), tr('Дар мактаб'), 54, const Color(0xFF8E24AA), NigohDesign.mint),
      ('С', tr('Сомон'), tr('Дар хона'), 100, const Color(0xFFEF6C00), NigohDesign.amber),
    ];
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = loop.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 2; i++)
              Container(
                width: 250 + 70.0 * i + 16 * math.sin((t + i * .5) * 2 * math.pi),
                height: 250 + 70.0 * i + 16 * math.sin((t + i * .5) * 2 * math.pi),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: .12 - i * .04), width: 1.5),
                ),
              ),
            _Glass(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(color: Color(0xFFE7EAFD), shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const Icon(Icons.family_restroom_rounded, size: 19, color: _routeBlue),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr('Оилаи ман'),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: NigohDesign.mint.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          tr('Ҳимоя фаъол'),
                          style: const TextStyle(color: Color(0xFF0E8A5F), fontWeight: FontWeight.w800, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < kids.length; i++)
                    Transform.translate(
                      offset: Offset(0, 4 * math.sin((t * 2 + i / 3) * 2 * math.pi)),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F5FB),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: kids[i].$5.withValues(alpha: .14),
                                  child: Text(
                                    kids[i].$1,
                                    style: TextStyle(color: kids[i].$5, fontWeight: FontWeight.w900),
                                  ),
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: NigohDesign.mint,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                kids[i].$2,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: kids[i].$6.withValues(alpha: .15),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                kids[i].$3,
                                style: TextStyle(
                                  color: Color.lerp(kids[i].$6, Colors.black, .35),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.battery_std_rounded, size: 16, color: kids[i].$4 > 60 ? NigohDesign.mint : NigohDesign.amber),
                            Text('${kids[i].$4}%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------- 2. Харитаи воқеӣ ва «Роҳи рӯз» ----------

class _MapVisual extends StatefulWidget {
  const _MapVisual({required this.active});
  final bool active;

  @override
  State<_MapVisual> createState() => _MapVisualState();
}

class _MapVisualState extends State<_MapVisual> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(covariant _MapVisual old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _start();
  }

  void _start() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (reducedMotion(context)) {
        _draw.value = 1;
      } else {
        _draw.repeat();
      }
    });
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = dushanbeDemoRoute;
    return AspectRatio(
      aspectRatio: .86,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFFEFEAE2)),
            FlutterMap(
              options: MapOptions(
                initialCameraFit: CameraFit.coordinates(
                  coordinates: route,
                  padding: const EdgeInsets.fromLTRB(36, 50, 36, 96),
                ),
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                osmTileLayer(),
                AnimatedBuilder(
                  animation: _draw,
                  builder: (context, _) {
                    final p = Curves.easeInOut.transform((_draw.value / .8).clamp(0.0, 1.0));
                    final n = math.max(2, (route.length * p).round());
                    final drawn = route.sublist(0, math.min(n, route.length));
                    final stops = [
                      for (var i = 0; i < dushanbeDemoStops.length; i++)
                        if (p >= i / (dushanbeDemoStops.length - 1) - .02) i,
                    ];
                    return Stack(
                      children: [
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: drawn,
                              strokeWidth: 7,
                              borderStrokeWidth: 3,
                              borderColor: Colors.white,
                              gradientColors: const [Color(0xFF9AA8FF), _routeBlue, _routeBlue],
                              strokeCap: StrokeCap.round,
                              strokeJoin: StrokeJoin.round,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            for (final i in stops)
                              Marker(
                                point: dushanbeDemoStops[i],
                                width: 30,
                                height: 30,
                                child: _StopDot(n: i + 1),
                              ),
                            Marker(
                              point: drawn.last,
                              width: 46,
                              height: 46,
                              child: _Walker(t: _draw.value),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: _Glass(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                radius: 18,
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: _routeBlue.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.route_rounded, color: _routeBlue, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('Роҳи рӯз · Имрӯз'),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                          ),
                          Text(
                            tr('4.7 км · 3 ҷой · Мактаби №1 07:52–13:10'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF6B7286), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                color: Colors.white.withValues(alpha: .8),
                child: const Text(
                  '© OpenStreetMap',
                  style: TextStyle(fontSize: 9, color: Color(0xFF444444)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StopDot extends StatelessWidget {
  const _StopDot({required this.n});
  final int n;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 420),
    curve: Curves.elasticOut,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: _routeBlue, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
      ),
      alignment: Alignment.center,
      child: Text(
        '$n',
        style: const TextStyle(color: _routeBlue, fontWeight: FontWeight.w900, fontSize: 13),
      ),
    ),
  );
}

class _Walker extends StatelessWidget {
  const _Walker({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    final wave = (t * 3) % 1;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 20 + 26 * wave,
          height: 20 + 26 * wave,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: NigohDesign.pink.withValues(alpha: .35 * (1 - wave)),
          ),
        ),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: NigohDesign.pink,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          alignment: Alignment.center,
          child: const Text(
            'А',
            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

// ---------- 3. Вақти экран ва экотрафик ----------

class _ControlVisual extends StatelessWidget {
  const _ControlVisual({required this.loop});
  final Animation<double> loop;

  @override
  Widget build(BuildContext context) {
    final apps = [
      ('YouTube', const Color(0xFFFF3D3D), .8, '48 / 60 ${tr('дақ')}'),
      ('Roblox', const Color(0xFFE8384F), .78, '35 / 45 ${tr('дақ')}'),
      ('Telegram', const Color(0xFF2AA8E0), .37, '22 ${tr('дақ')}'),
      ('TikTok', const Color(0xFF25292F), 0.0, tr('Баста')),
    ];
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(math.min(1.0, loop.value * 1.6));
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            _Glass(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (name, color, value, label) in apps)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: value == 0 ? Colors.grey.shade400 : color,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              name[0],
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                    ),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: value == 0 ? NigohDesign.coral : const Color(0xFF6B7286),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: value == 0 ? 1 : value * t,
                                    minHeight: 6,
                                    color: value == 0 ? NigohDesign.coral.withValues(alpha: .35) : _routeBlue,
                                    backgroundColor: const Color(0xFFE4E6F0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            value == 0 ? Icons.lock_rounded : Icons.lock_open_rounded,
                            size: 18,
                            color: value == 0 ? NigohDesign.coral : const Color(0xFFB0B5C3),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              right: -6,
              top: -34,
              child: Transform.rotate(
                angle: .06 * math.sin(loop.value * 2 * math.pi),
                child: _Glass(
                  radius: 20,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 46,
                        height: 46,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: .72 * t,
                              strokeWidth: 6,
                              color: const Color(0xFF19B88A),
                              backgroundColor: const Color(0xFFE4E6F0),
                            ),
                            const Icon(Icons.eco_rounded, size: 18, color: Color(0xFF19B88A)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('Экотрафик'),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                          Text(
                            '${(216 * t).round()} / 300 ${tr('МБ')}',
                            style: const TextStyle(color: Color(0xFF6B7286), fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------- 4. NIGOH AI ва SOS ----------

class _AiVisual extends StatelessWidget {
  const _AiVisual({required this.loop});
  final Animation<double> loop;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = loop.value;
        final showAnswer = t > .35;
        final typed = (t / .3).clamp(0.0, 1.0);
        final question = tr('Имрӯз Алиҷон дар куҷоҳо буд?');
        return _Glass(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF7C5CFF), Color(0xFFB49CFF)]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('NIGOH AI', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: NigohDesign.coral,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'SOS',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: const BoxDecoration(
                    color: Color(0xFF7C5CFF),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Text(
                    question.substring(0, (question.length * typed).round()),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AnimatedOpacity(
                opacity: showAnswer ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: AnimatedSlide(
                  offset: showAnswer ? Offset.zero : const Offset(0, .15),
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1EEFF),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(4),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Имрӯз 4.7 км роҳ рафт:'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(tr('• 07:52–13:10 — Мактаби №1')),
                        Text(tr('• аз 14:05 — маркази варзишӣ')),
                        const SizedBox(height: 4),
                        Text(
                          tr('Батарея 76%, онлайн аст.'),
                          style: const TextStyle(color: Color(0xFF0E8A5F), fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
