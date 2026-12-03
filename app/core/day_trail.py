"""Файл: «Роҳи рӯз» — хати ҳаракати фарзанд дар як рӯз ва ҷойҳое, ки ӯ дар онҳо истод.

Аз нуқтаҳои GPS-и як рӯз (вақти Душанбе) хати тоза месозад: нуқтаҳои хеле нодуруст ва ҷаҳишҳои
ғайривоқеӣ партофта мешаванд, хат сабук карда мешавад ва ҷойҳое, ки фарзанд ≥ 5 дақиқа дар онҳо
монд, бо вақти омадан/рафтан ва номи ҷойи бехатар (агар бошад) ҷудо карда мешаванд.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from datetime import date, datetime, time, timedelta, timezone
from typing import Iterable, Optional
from zoneinfo import ZoneInfo

DUSHANBE = ZoneInfo("Asia/Dushanbe")

MAX_ACCURACY_M = 150.0       # нуқтаҳои аз ин нодурусттар ба хат дохил намешаванд
MAX_SPEED_MPS = 55.0         # ~200 км/соат: аз ин тезтар — ҷаҳиши GPS
STOP_RADIUS_M = 70.0         # дар ин доира будан «истодан» ҳисоб мешавад
STOP_MIN_SECONDS = 5 * 60    # камаш 5 дақиқа
SIMPLIFY_M = 6.0             # дақиқии сабуккунии хат


@dataclass
class Point:
    lat: float
    lng: float
    at: datetime            # UTC, бо tzinfo
    accuracy: Optional[float] = None
    battery: Optional[int] = None
    address: Optional[str] = None


def haversine_m(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """Масофаи байни ду нуқта бо метр."""

    r = 6_371_000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(min(1.0, math.sqrt(a)))


def day_bounds_utc(day: date) -> tuple[datetime, datetime]:
    """Оғоз ва охири рӯзи [day] бо вақти Душанбе, ба UTC (бе tzinfo, мисли база)."""

    start = datetime.combine(day, time.min, tzinfo=DUSHANBE).astimezone(timezone.utc)
    end = start + timedelta(days=1)
    return start.replace(tzinfo=None), end.replace(tzinfo=None)


def clean(points: Iterable[Point]) -> list[Point]:
    """Нуқтаҳои нодуруст ва ҷаҳишҳои ғайривоқеиро мепартояд."""

    out: list[Point] = []
    for p in sorted(points, key=lambda x: x.at):
        if p.accuracy is not None and p.accuracy > MAX_ACCURACY_M:
            continue
        if out:
            prev = out[-1]
            dt = (p.at - prev.at).total_seconds()
            dist = haversine_m(prev.lat, prev.lng, p.lat, p.lng)
            if dt <= 0:
                continue
            if dist / dt > MAX_SPEED_MPS:
                continue
        out.append(p)
    return out


def _perp_m(p: Point, a: Point, b: Point) -> float:
    """Масофаи нуқтаи [p] то порчаи [a]-[b] бо метр (тахминан, дар ҳамворӣ)."""

    k = 111_320.0
    cos = math.cos(math.radians(a.lat))
    ax, ay = a.lng * k * cos, a.lat * k
    bx, by = b.lng * k * cos, b.lat * k
    px, py = p.lng * k * cos, p.lat * k
    dx, dy = bx - ax, by - ay
    if dx == 0 and dy == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def simplify(points: list[Point], tolerance_m: float = SIMPLIFY_M) -> list[Point]:
    """Douglas–Peucker: шакли роҳ мемонад, нуқтаҳои зиёдатӣ мераванд."""

    if len(points) < 3:
        return list(points)
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        best, index = 0.0, -1
        for i in range(first + 1, last):
            d = _perp_m(points[i], points[first], points[last])
            if d > best:
                best, index = d, i
        if index >= 0 and best > tolerance_m:
            keep[index] = True
            stack.append((first, index))
            stack.append((index, last))
    return [p for p, k in zip(points, keep) if k]


def _place_for(lat: float, lng: float, places: list) -> Optional[object]:
    best, best_d = None, None
    for place in places:
        d = haversine_m(lat, lng, place.latitude, place.longitude)
        if d <= max(60.0, float(place.radius_meters or 0)) and (best_d is None or d < best_d):
            best, best_d = place, d
    return best


def stops(points: list[Point], places: list) -> list[dict]:
    """Ҷойҳое, ки фарзанд дар онҳо камаш 5 дақиқа истод."""

    result: list[dict] = []
    i = 0
    while i < len(points):
        lat_sum, lng_sum, n = points[i].lat, points[i].lng, 1
        j = i + 1
        while j < len(points):
            clat, clng = lat_sum / n, lng_sum / n
            if haversine_m(clat, clng, points[j].lat, points[j].lng) > STOP_RADIUS_M:
                break
            lat_sum += points[j].lat
            lng_sum += points[j].lng
            n += 1
            j += 1
        arrived, left = points[i].at, points[j - 1].at
        # Агар нуқтаи навбатӣ дуртар бошад, фарзанд то ҳамон вақт дар ин ҷо буд.
        if j < len(points):
            gap = (points[j].at - left).total_seconds()
            if gap <= 30 * 60:
                left = left + timedelta(seconds=gap / 2)
        seconds = (left - arrived).total_seconds()
        if seconds >= STOP_MIN_SECONDS:
            lat, lng = lat_sum / n, lng_sum / n
            place = _place_for(lat, lng, places)
            address = next((p.address for p in points[i:j] if p.address), None)
            result.append({
                "latitude": round(lat, 6),
                "longitude": round(lng, 6),
                "arrived_at": arrived.isoformat(),
                "left_at": left.isoformat(),
                "minutes": int(round(seconds / 60)),
                "place_id": getattr(place, "id", None),
                "place_name": getattr(place, "name", None),
                "address": address,
                "ongoing": j == len(points),
            })
            i = j
        else:
            i += 1
    # Ду истгоҳи пайдарпайи ҳамон ҷой (масалан баъди қатъи GPS) якҷоя мешаванд.
    merged: list[dict] = []
    for stop in result:
        if merged and haversine_m(merged[-1]["latitude"], merged[-1]["longitude"],
                                  stop["latitude"], stop["longitude"]) <= STOP_RADIUS_M:
            last = merged[-1]
            last["left_at"] = stop["left_at"]
            last["ongoing"] = stop["ongoing"]
            start = datetime.fromisoformat(last["arrived_at"])
            end = datetime.fromisoformat(stop["left_at"])
            last["minutes"] = int(round((end - start).total_seconds() / 60))
            last["address"] = last["address"] or stop["address"]
            continue
        merged.append(stop)
    return merged


def build(rows: Iterable, places: list, day: date) -> dict:
    """Аз сабтҳои LocationPoint-и як рӯз ҷавоби тайёри API месозад."""

    raw = []
    for row in rows:
        at = row.created_at
        if at is None:
            continue
        if at.tzinfo is None:
            at = at.replace(tzinfo=timezone.utc)
        raw.append(Point(row.latitude, row.longitude, at, row.accuracy, row.battery_level,
                         getattr(row, "address", None)))
    points = clean(raw)
    distance = sum(
        haversine_m(a.lat, a.lng, b.lat, b.lng) for a, b in zip(points, points[1:])
    )
    line = simplify(points)
    visited = stops(points, places)
    moving_minutes = 0
    if points:
        total = (points[-1].at - points[0].at).total_seconds() / 60
        still = sum(s["minutes"] for s in visited)
        moving_minutes = max(0, int(round(total - still)))
    return {
        "date": day.isoformat(),
        "points": [
            {"latitude": round(p.lat, 6), "longitude": round(p.lng, 6), "at": p.at.isoformat()}
            for p in line
        ],
        "stops": visited,
        "distance_m": int(round(distance)),
        "moving_minutes": moving_minutes,
        "first_at": points[0].at.isoformat() if points else None,
        "last_at": points[-1].at.isoformat() if points else None,
        "raw_count": len(raw),
    }
