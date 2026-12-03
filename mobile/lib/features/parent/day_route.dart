// Файл: «Роҳи рӯз» — дар харита тамоми роҳи фарзанд дар як рӯз бо хати кабуд
// ва ҷойҳое, ки ӯ дар онҳо истод (бо вақти омадан, рафтан ва давомнокӣ).

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart' show parseServerTime;

/// Ранги хати роҳ — ҳамон кабуди демои сайт (#4A5BE0).
const routeBlue = Color(0xFF4A5BE0);
const _routeLight = Color(0xFF9AA8FF);

/// Як ҷое, ки фарзанд камаш 5 дақиқа дар он монд.
class DayStop {
  const DayStop({
    required this.point,
    required this.arrivedAt,
    required this.leftAt,
    required this.minutes,
    this.placeName,
    this.address,
    this.ongoing = false,
  });

  final LatLng point;
  final DateTime? arrivedAt;
  final DateTime? leftAt;
  final int minutes;
  final String? placeName;
  final String? address;
  final bool ongoing;

  /// Номи ҷой: ҷойи бехатар, суроға ё «Ҷойи N».
  String title(int index) =>
      (placeName?.trim().isNotEmpty ?? false)
          ? placeName!.trim()
          : (address?.trim().isNotEmpty ?? false)
          ? address!.trim()
          : tr('Ҷойи {n}', {'n': index + 1});

  static DayStop? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final lat = (raw['latitude'] as num?)?.toDouble();
    final lng = (raw['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return DayStop(
      point: LatLng(lat, lng),
      arrivedAt: parseServerTime(raw['arrived_at']),
      leftAt: parseServerTime(raw['left_at']),
      minutes: (raw['minutes'] as num?)?.toInt() ?? 0,
      placeName: raw['place_name']?.toString(),
      address: raw['address']?.toString(),
      ongoing: raw['ongoing'] == true,
    );
  }
}

/// Роҳи як рӯз: хат, ҷойҳо ва омор.
class DayTrail {
  const DayTrail({
    required this.day,
    required this.points,
    required this.stops,
    required this.distanceMeters,
    required this.movingMinutes,
    this.firstAt,
    this.lastAt,
  });

  final DateTime day;
  final List<LatLng> points;
  final List<DayStop> stops;
  final int distanceMeters;
  final int movingMinutes;
  final DateTime? firstAt;
  final DateTime? lastAt;

  bool get isEmpty => points.isEmpty && stops.isEmpty;

  factory DayTrail.fromJson(DateTime day, Map<String, dynamic> j) => DayTrail(
    day: day,
    points: [
      for (final p in (j['points'] as List? ?? const []))
        if (p is Map && p['latitude'] is num && p['longitude'] is num)
          LatLng(
            (p['latitude'] as num).toDouble(),
            (p['longitude'] as num).toDouble(),
          ),
    ],
    stops: [
      for (final s in (j['stops'] as List? ?? const []))
        ?DayStop.fromJson(s),
    ],
    distanceMeters: (j['distance_m'] as num?)?.toInt() ?? 0,
    movingMinutes: (j['moving_minutes'] as num?)?.toInt() ?? 0,
    firstAt: parseServerTime(j['first_at']),
    lastAt: parseServerTime(j['last_at']),
  );

  /// Ҳамаи нуқтаҳо барои ба экран ҷо кардани харита.
  List<LatLng> get bounds => [...points, for (final s in stops) s.point];
}

/// Вақт бо соат ва дақиқаи маҳаллӣ.
String hhmm(DateTime? t) {
  if (t == null) return '—';
  final l = t.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

/// Давомнокӣ: «45 дақ» ё «2 с 10 дақ».
String durationText(int minutes) {
  if (minutes < 60) return tr('{m} дақ', {'m': minutes});
  final h = minutes ~/ 60, m = minutes % 60;
  return m == 0
      ? tr('{h} соат', {'h': h})
      : tr('{h} с {m} дақ', {'h': h, 'm': m});
}

/// Масофа: «850 м» ё «3.4 км».
String distanceText(int meters) => meters < 1000
    ? tr('{n} м', {'n': meters})
    : tr('{n} км', {'n': (meters / 1000).toStringAsFixed(1)});

/// Номи рӯз барои тугмаҳо: Имрӯз, Дирӯз, ё «Дш 1.12».
String dayLabel(DateTime day) {
  final today = DateUtils.dateOnly(DateTime.now());
  final d = DateUtils.dateOnly(day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return tr('Имрӯз');
  if (diff == 1) return tr('Дирӯз');
  final names = [
    tr('Дш'),
    tr('Сш'),
    tr('Чш'),
    tr('Пш'),
    tr('Ҷм'),
    tr('Шб'),
    tr('Яш'),
  ];
  return '${names[d.weekday - 1]} ${d.day}.${d.month.toString().padLeft(2, '0')}';
}

/// Қабатҳои харита: хати кабуди роҳ (бо ҳошияи сафед, мисли демо) ва нишонаҳои ҷойҳо.
List<Widget> dayRouteLayers(
  DayTrail trail, {
  int? selectedStop,
  ValueChanged<int>? onStopTap,
}) {
  return [
    if (trail.points.length >= 2)
      PolylineLayer(
        polylines: [
          Polyline(
            points: trail.points,
            strokeWidth: 7,
            borderStrokeWidth: 3,
            borderColor: Colors.white.withValues(alpha: .95),
            gradientColors: const [_routeLight, routeBlue, routeBlue],
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
          ),
        ],
      ),
    MarkerLayer(
      markers: [
        if (trail.points.isNotEmpty)
          Marker(
            point: trail.points.first,
            width: 24,
            height: 24,
            child: const _EndDot(color: NigohDesign.mint, icon: Icons.flag_rounded),
          ),
        for (var i = 0; i < trail.stops.length; i++)
          Marker(
            point: trail.stops[i].point,
            width: selectedStop == i ? 40 : 32,
            height: selectedStop == i ? 40 : 32,
            child: GestureDetector(
              onTap: onStopTap == null ? null : () => onStopTap(i),
              child: _StopPin(index: i, selected: selectedStop == i),
            ),
          ),
      ],
    ),
  ];
}

class _EndDot extends StatelessWidget {
  const _EndDot({required this.color, required this.icon});
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
    ),
    child: Icon(icon, size: 12, color: Colors.white),
  );
}

class _StopPin extends StatelessWidget {
  const _StopPin({required this.index, required this.selected});
  final int index;
  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    decoration: BoxDecoration(
      color: selected ? routeBlue : Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: routeBlue, width: 3),
      boxShadow: [
        BoxShadow(
          blurRadius: selected ? 14 : 6,
          color: routeBlue.withValues(alpha: selected ? .45 : .25),
        ),
      ],
    ),
    alignment: Alignment.center,
    child: Text(
      '${index + 1}',
      style: TextStyle(
        color: selected ? Colors.white : routeBlue,
        fontWeight: FontWeight.w900,
        fontSize: selected ? 15 : 13,
      ),
    ),
  );
}

/// Корти поёни харита дар реҷаи «Роҳи рӯз»: интихоби рӯз, омор ва тугмаи рӯйхати ҷойҳо.
class DayRouteCard extends StatelessWidget {
  const DayRouteCard({
    super.key,
    required this.day,
    required this.trail,
    required this.loading,
    required this.onDay,
    required this.onList,
    this.error,
  });

  final DateTime day;
  final DayTrail? trail;
  final bool loading;
  final String? error;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final t = trail;
    return Material(
      key: const ValueKey('day-route-card'),
      color: scheme.surface,
      elevation: 3,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 34,
              child: ListView.separated(
                key: const ValueKey('day-route-days'),
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final d = today.subtract(Duration(days: i));
                  final on = DateUtils.isSameDay(d, day);
                  return ChoiceChip(
                    label: Text(dayLabel(d)),
                    selected: on,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selectedColor: routeBlue,
                    labelStyle: TextStyle(
                      color: on ? Colors.white : scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                    onSelected: loading ? null : (_) => onDay(d),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                ),
              )
            else if (error != null)
              Text(error!, style: TextStyle(color: scheme.error))
            else if (t == null || t.isEmpty)
              Row(
                children: [
                  Icon(Icons.route_outlined, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Дар ин рӯз ҳаракат сабт нашудааст.'),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  _Stat(
                    icon: Icons.straighten_rounded,
                    value: distanceText(t.distanceMeters),
                    label: tr('масофа'),
                  ),
                  _Stat(
                    icon: Icons.place_rounded,
                    value: '${t.stops.length}',
                    label: tr('ҷой'),
                  ),
                  _Stat(
                    icon: Icons.directions_walk_rounded,
                    value: durationText(t.movingMinutes),
                    label: tr('дар роҳ'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.tonalIcon(
                    key: const ValueKey('day-route-list'),
                    onPressed: onList,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.format_list_numbered_rounded, size: 18),
                    label: Text(tr('Ҷойҳо')),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 18, color: routeBlue),
          const SizedBox(width: 5),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Рӯйхати ҷойҳои рӯз мисли хати вақт: омадан → рафтан, давомнокӣ ва роҳ байни онҳо.
class DayStopsSheet extends StatelessWidget {
  const DayStopsSheet({
    super.key,
    required this.trail,
    required this.childName,
    required this.onSelect,
  });

  final DayTrail trail;
  final String childName;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stops = trail.stops;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .62,
      maxChildSize: .92,
      minChildSize: .35,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            tr('Роҳи {name} · {day}', {
              'name': childName,
              'day': dayLabel(trail.day),
            }),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            tr('{first} – {last} · {km} · {n} ҷой', {
              'first': hhmm(trail.firstAt),
              'last': hhmm(trail.lastAt),
              'km': distanceText(trail.distanceMeters),
              'n': stops.length,
            }),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          if (stops.isEmpty)
            Text(
              tr('Фарзанд дар ягон ҷо зиёда аз 5 дақиқа наистод — танҳо хати роҳ ҳаст.'),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          for (var i = 0; i < stops.length; i++)
            _TimelineRow(
              index: i,
              stop: stops[i],
              last: i == stops.length - 1,
              onTap: () => onSelect(i),
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.index,
    required this.stop,
    required this.last,
    required this.onTap,
  });

  final int index;
  final DayStop stop;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final when = stop.ongoing
        ? tr('аз {from} то ҳол', {'from': hhmm(stop.arrivedAt)})
        : '${hhmm(stop.arrivedAt)} – ${hhmm(stop.leftAt)}';
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: _StopPin(index: index, selected: stop.ongoing),
                  ),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 4,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: routeBlue.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18, top: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stop.title(index),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          when,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: routeBlue.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            durationText(stop.minutes),
                            style: const TextStyle(
                              color: routeBlue,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (stop.placeName != null)
                          const Icon(
                            Icons.shield_rounded,
                            size: 16,
                            color: NigohDesign.mint,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
