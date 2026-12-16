"""Файл: NIGOH AI — мушоҳидаҳои фаъол ва «Ҳафтаи фарзанд».

Мушоҳидаҳо (insights) аз маълумоти воқеӣ бе LLM ҳисоб мешаванд, бинобар ин ҳамеша зуд ва дақиқ
кор мекунанд; ҳар кадом саволи тайёр (`ask`) дорад, ки волид бо як пахш ба NIGOH AI медиҳад.
«Ҳафтаи фарзанд» — омори 7 рӯз барои ҳикояҳои аниматсионӣ дар барнома.
"""

from __future__ import annotations

from collections import defaultdict
from datetime import date, datetime, timedelta, timezone
from typing import Optional
from zoneinfo import ZoneInfo

from sqlalchemy.orm import Session

from app.core import day_trail
from app.core import events as family_events
from app.models.app_rule import AppRule
from app.models.app_usage import AppDataDaily, AppUsageDaily
from app.models.chat import ChatMessage
from app.models.child import Child
from app.models.extension_request import AppExtensionRequest
from app.models.family_extras import LocationPoint, SafePlace

DUSHANBE = ZoneInfo("Asia/Dushanbe")

T = {
    "screen_up": {
        "tg": ("Вақти экран зиёд шуд", "Имрӯз {now} — {pct}% зиёдтар аз миёнаи ҳафта ({avg}).", "Чаро имрӯз вақти экрани {name} зиёд шуд ва чӣ кор кунам?"),
        "ru": ("Экранное время выросло", "Сегодня {now} — на {pct}% больше среднего за неделю ({avg}).", "Почему сегодня у {name} больше экранного времени и что делать?"),
        "en": ("Screen time is up", "Today {now} — {pct}% above the weekly average ({avg}).", "Why is {name}'s screen time higher today and what should I do?"),
    },
    "screen_down": {
        "tg": ("Офарин — вақти экран кам шуд", "Имрӯз {now} — {pct}% камтар аз миёнаи ҳафта ({avg}).", "Чӣ тавр {name}-ро барои вақти экрани кам ташвиқ кунам?"),
        "ru": ("Молодец — экранного времени меньше", "Сегодня {now} — на {pct}% меньше среднего за неделю ({avg}).", "Как похвалить {name} за меньшее экранное время?"),
        "en": ("Nice — screen time is down", "Today {now} — {pct}% below the weekly average ({avg}).", "How can I encourage {name} for using the phone less?"),
    },
    "new_apps": {
        "tg": ("Барномаи нав насб шуд", "{apps}", "Барномаи {app} чист ва барои {name} бехатар аст?"),
        "ru": ("Установлено новое приложение", "{apps}", "Что за приложение {app} и безопасно ли оно для {name}?"),
        "en": ("New app installed", "{apps}", "What is {app} and is it safe for {name}?"),
    },
    "night": {
        "tg": ("Истифода дар шаб", "{app} соати {time} истифода шуд.", "{name} шаб телефон истифода мебарад — чӣ кор кунам?"),
        "ru": ("Использование ночью", "{app} использовалось в {time}.", "{name} пользуется телефоном ночью — что делать?"),
        "en": ("Late-night use", "{app} was used at {time}.", "{name} uses the phone late at night — what should I do?"),
    },
    "battery": {
        "tg": ("Батарея кам аст", "Батареяи телефони {name}: {pct}%.", "Батареяи {name} кам аст — чӣ кор кунам, то алоқа қатъ нашавад?"),
        "ru": ("Батарея садится", "Батарея телефона {name}: {pct}%.", "У {name} садится батарея — как не потерять связь?"),
        "en": ("Battery is low", "{name}'s phone battery: {pct}%.", "{name}'s battery is low — how do I stay in touch?"),
    },
    "offline": {
        "tg": ("Телефон дер боз офлайн аст", "Охирин бор {ago} пеш дида шуд.", "Чаро телефони {name} офлайн аст?"),
        "ru": ("Телефон давно офлайн", "Последний раз был в сети {ago} назад.", "Почему телефон {name} офлайн?"),
        "en": ("Phone has been offline", "Last seen {ago} ago.", "Why is {name}'s phone offline?"),
    },
    "protection": {
        "tg": ("Ҳимоя пурра нест", "{n} иҷозат дар телефони фарзанд намерасад.", "Чаро ҳимоя дар телефони {name} пурра фаъол нест?"),
        "ru": ("Защита неполная", "На телефоне ребёнка не хватает разрешений: {n}.", "Почему защита на телефоне {name} не полностью включена?"),
        "en": ("Protection is incomplete", "{n} permission(s) missing on the child's phone.", "Why isn't protection fully on for {name}?"),
    },
    "requests": {
        "tg": ("Дархости вақт интизор аст", "{name} {n} дархост фиристод.", "Ба дархости вақти {name} чӣ ҷавоб диҳам?"),
        "ru": ("Ждёт запрос времени", "{name} отправил(а) запросов: {n}.", "Как ответить на запрос времени от {name}?"),
        "en": ("Time request waiting", "{name} sent {n} request(s).", "How should I answer {name}'s time request?"),
    },
    "route": {
        "tg": ("Роҳи имрӯз", "{km} км, {places} ҷой.", "Имрӯз {name} дар куҷоҳо буд?"),
        "ru": ("Маршрут сегодня", "{km} км, мест: {places}.", "Где сегодня был(а) {name}?"),
        "en": ("Today's route", "{km} km, {places} place(s).", "Where has {name} been today?"),
    },
}
UNITS = {"tg": ("с", "д"), "ru": ("ч", "м"), "en": ("h", "m")}


def fmt_minutes(minutes: int, lang: str) -> str:
    h, m = divmod(max(0, int(minutes)), 60)
    uh, um = UNITS.get(lang, UNITS["tg"])
    return f"{h} {uh} {m} {um}" if h else f"{m} {um}"


def _ago(delta: timedelta, lang: str) -> str:
    return fmt_minutes(int(delta.total_seconds() // 60), lang)


def _text(kind: str, lang: str, **values) -> tuple[str, str, str]:
    title, body, ask = T[kind].get(lang, T[kind]["tg"])
    return title, body.format(**values), ask.format(**values)


def _aware_utc(value: Optional[datetime]) -> Optional[datetime]:
    if value is None:
        return None
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


def daily_minutes(db: Session, child_id: int, start: date, end: date) -> dict[date, int]:
    rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child_id, AppUsageDaily.usage_date >= start, AppUsageDaily.usage_date <= end,
    ).all()
    out: dict[date, int] = defaultdict(int)
    for row in rows:
        out[row.usage_date] += row.minutes or 0
    return out


def build_insights(db: Session, child: Child, facts: dict, lang: str, now: Optional[datetime] = None) -> list[dict]:
    """Мушоҳидаҳои муҳимтарин (то 6), аз муҳимтарин ба оддӣ."""

    now = now or datetime.now(timezone.utc)
    today = now.astimezone(DUSHANBE).date()
    name = child.name
    out: list[dict] = []

    def add(kind: str, level: str, icon: str, **values) -> None:
        title, body, ask = _text(kind, lang, name=name, **values)
        out.append({"kind": kind, "level": level, "icon": icon, "title": title, "body": body, "ask": ask})

    # 1. Батарея ва офлайн — муҳимтарин барои бехатарӣ.
    battery = facts.get("battery_level")
    last = family_events.last_contact(child)
    online_recent = bool(last and now - _aware_utc(last) <= timedelta(minutes=30))
    if isinstance(battery, int) and 0 < battery <= 20 and online_recent:
        add("battery", "warn", "battery", pct=battery)
    if last and now - _aware_utc(last) >= timedelta(hours=3):
        add("offline", "warn", "offline", ago=_ago(now - _aware_utc(last), lang))

    # 2. Дархостҳои интизорӣ.
    pending = db.query(AppExtensionRequest).filter(
        AppExtensionRequest.child_id == child.id, AppExtensionRequest.status == "pending",
    ).count()
    if pending:
        add("requests", "action", "request", n=pending)

    # 3. Вақти экран дар муқоиса бо 7 рӯзи пешина (агар ақаллан 3 рӯз маълумот бошад).
    per_day = daily_minutes(db, child.id, today - timedelta(days=7), today)
    history = [v for d, v in per_day.items() if d < today and v > 0]
    now_min = per_day.get(today, 0)
    if len(history) >= 3:
        avg = sum(history) / len(history)
        hour = now.astimezone(DUSHANBE).hour
        # Субҳ муқоиса бемаъно аст — пас аз соати 14 «зиёд шуд»-ро нишон медиҳем.
        if hour >= 14 and now_min >= avg * 1.3 and now_min - avg >= 30:
            add("screen_up", "warn", "screen_up", now=fmt_minutes(now_min, lang), avg=fmt_minutes(round(avg), lang),
                pct=round((now_min / avg - 1) * 100))
        elif hour >= 20 and 0 < now_min <= avg * 0.7 and avg - now_min >= 20:
            add("screen_down", "good", "screen_down", now=fmt_minutes(now_min, lang), avg=fmt_minutes(round(avg), lang),
                pct=round((1 - now_min / avg) * 100))

    # 4. Барномаҳои нав дар 24 соати охир.
    since = (now - timedelta(hours=24)).astimezone(timezone.utc).replace(tzinfo=None)
    new_apps = db.query(AppRule).filter(
        AppRule.child_id == child.id, AppRule.is_installed == 1, AppRule.installed_at >= since,
    ).order_by(AppRule.installed_at.desc()).limit(5).all()
    if new_apps:
        names = ", ".join(a.app_name for a in new_apps[:3]) + ("…" if len(new_apps) > 3 else "")
        add("new_apps", "info", "new_app", apps=names, app=new_apps[0].app_name)

    # 5. Истифода дар шаб (23:00–05:00) дар ду рӯзи охир.
    rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id, AppUsageDaily.usage_date >= today - timedelta(days=1),
        AppUsageDaily.last_used_at.isnot(None),
    ).all()
    app_names = dict(db.query(AppRule.package_name, AppRule.app_name).filter(AppRule.child_id == child.id).all())
    late = None
    for row in rows:
        used = _aware_utc(row.last_used_at).astimezone(DUSHANBE)
        if (used.hour >= 23 or used.hour < 5) and now - used <= timedelta(hours=30) and (row.minutes or 0) > 0:
            if late is None or used > late[0]:
                late = (used, app_names.get(row.package_name, row.package_name))
    if late:
        add("night", "warn", "night", app=late[1], time=late[0].strftime("%H:%M"))

    # 6. Ҳимоя.
    missing = facts.get("protection_missing") or []
    if missing:
        add("protection", "warn", "shield", n=len(missing))

    # 7. Роҳи имрӯз — маълумоти хушоянд, агар фарзанд ҳаракат карда бошад.
    start, end = day_trail.day_bounds_utc(today)
    points = db.query(LocationPoint).filter(
        LocationPoint.child_id == child.id, LocationPoint.created_at >= start, LocationPoint.created_at < end,
    ).order_by(LocationPoint.created_at.asc()).limit(5000).all()
    if points:
        places = db.query(SafePlace).filter(SafePlace.child_id == child.id).all()
        trail = day_trail.build(points, places, today)
        if trail["distance_m"] >= 300:
            add("route", "info", "route", km=round(trail["distance_m"] / 1000, 1), places=len(trail["stops"]))

    order = {"warn": 0, "action": 1, "good": 2, "info": 3}
    out.sort(key=lambda item: order.get(item["level"], 9))
    return out[:6]


def build_week(db: Session, child: Child, lang: str, now: Optional[datetime] = None) -> dict:
    """Омори 7 рӯзи охир барои «Ҳафтаи фарзанд» (бо муқоиса бо ҳафтаи пешина)."""

    now = now or datetime.now(timezone.utc)
    today = now.astimezone(DUSHANBE).date()
    start = today - timedelta(days=6)
    prev_start = start - timedelta(days=7)
    per_day = daily_minutes(db, child.id, prev_start, today)
    days = [start + timedelta(days=i) for i in range(7)]
    minutes = [per_day.get(d, 0) for d in days]
    total = sum(minutes)
    prev_total = sum(per_day.get(prev_start + timedelta(days=i), 0) for i in range(7))

    rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id, AppUsageDaily.usage_date >= start, AppUsageDaily.usage_date <= today,
    ).all()
    app_names = dict(db.query(AppRule.package_name, AppRule.app_name).filter(AppRule.child_id == child.id).all())
    by_app: dict[str, int] = defaultdict(int)
    for row in rows:
        by_app[row.package_name] += row.minutes or 0
    top = sorted(by_app.items(), key=lambda kv: kv[1], reverse=True)[:3]

    used_days = [(d, m) for d, m in zip(days, minutes) if m > 0]
    best = min(used_days, key=lambda dm: dm[1]) if used_days else None
    busiest = max(used_days, key=lambda dm: dm[1]) if used_days else None

    # Роҳ: километр ва ҷойҳои гуногун дар 7 рӯз.
    places = db.query(SafePlace).filter(SafePlace.child_id == child.id).all()
    km = 0.0
    visited: set[str] = set()
    for d in days:
        s, e = day_trail.day_bounds_utc(d)
        pts = db.query(LocationPoint).filter(
            LocationPoint.child_id == child.id, LocationPoint.created_at >= s, LocationPoint.created_at < e,
        ).order_by(LocationPoint.created_at.asc()).limit(5000).all()
        if not pts:
            continue
        trail = day_trail.build(pts, places, d)
        km += trail["distance_m"] / 1000
        for stop in trail["stops"]:
            label = stop.get("place_name") or stop.get("address")
            if label:
                visited.add(label)

    week_start_utc = datetime.combine(start, datetime.min.time(), DUSHANBE).astimezone(timezone.utc).replace(tzinfo=None)
    messages = db.query(ChatMessage).filter(
        ChatMessage.child_id == child.id, ChatMessage.created_at >= week_start_utc,
    ).count()
    new_apps = db.query(AppRule).filter(
        AppRule.child_id == child.id, AppRule.is_installed == 1, AppRule.installed_at >= week_start_utc,
    ).count()
    data_bytes = sum(
        (r.mobile_bytes or 0) + (r.wifi_bytes or 0)
        for r in db.query(AppDataDaily).filter(
            AppDataDaily.child_id == child.id, AppDataDaily.usage_date >= start, AppDataDaily.usage_date <= today,
        ).all()
    )
    change = None if prev_total == 0 else round((total / prev_total - 1) * 100)
    # Рӯзҳое, ки телефон шаб (23:00–05:00) истифода шуд.
    night_days = set()
    for row in rows:
        if row.last_used_at is None or not (row.minutes or 0):
            continue
        used = _aware_utc(row.last_used_at).astimezone(DUSHANBE)
        if used.hour >= 23 or used.hour < 5:
            night_days.add(row.usage_date)
    week = {
        "child": {"id": child.id, "name": child.name},
        "from": start.isoformat(),
        "to": today.isoformat(),
        "days": [d.isoformat() for d in days],
        "minutes": minutes,
        "total_minutes": total,
        "avg_minutes": round(total / 7),
        "prev_total_minutes": prev_total,
        "change_percent": change,
        "top_apps": [{"package": p, "name": app_names.get(p, p), "minutes": m} for p, m in top if m > 0],
        "best_day": {"date": best[0].isoformat(), "minutes": best[1]} if best else None,
        "busiest_day": {"date": busiest[0].isoformat(), "minutes": busiest[1]} if busiest else None,
        "km": round(km, 1),
        "places": sorted(visited)[:8],
        "messages": messages,
        "new_apps": new_apps,
        "data_mb": round(data_bytes / 1_048_576),
        "night_days": len(night_days),
    }
    week["badges"] = badges_for(week)
    week["suggested_coins"] = max(1, min(5, len(week["badges"]))) if total > 0 else 0
    return week


# Нишонаҳои ҳафта: ҳар кадом — дастоварди хурди фарзанд (матн дар барнома тарҷума мешавад).
BADGES = ("early_sleep", "less_screen", "calm_day", "explorer", "in_touch", "steady")


def badges_for(week: dict) -> list[str]:
    """Нишонаҳое, ки фарзанд дар ин ҳафта гирифт (бе LLM, аз рақамҳои воқеӣ)."""

    if week["total_minutes"] <= 0:
        return []
    out = []
    if week.get("night_days", 0) == 0:
        out.append("early_sleep")
    if week["change_percent"] is not None and week["change_percent"] <= -10:
        out.append("less_screen")
    if week["best_day"] and week["best_day"]["minutes"] <= 60:
        out.append("calm_day")
    if week["km"] >= 10:
        out.append("explorer")
    if week["messages"] >= 15:
        out.append("in_touch")
    if week["new_apps"] == 0:
        out.append("steady")
    return out


NOTE = {
    "tg": {
        "down": "Ҳафтаи олӣ! Вақти экрани {name} {pct}% кам шуд. Онро барои ин ситоиш кунед — ташвиқ аз манъ кардан беҳтар кор мекунад.",
        "up": "Вақти экран {pct}% зиёд шуд. Як «соати бе телефон»-и оилавӣ пеш аз хоб кӯшиш кунед — бо ҳам китоб, сайр ё бозии рӯимизӣ.",
        "flat": "Ҳафтаи ором буд. Бо {name} дар бораи барномаи дӯстдоштааш гап занед — шавқу завқи ӯро беҳтар мефаҳмед.",
        "empty": "Ҳанӯз маълумоти ҳафта кам аст. Пас аз чанд рӯзи истифода ин ҷо хулосаи пурра пайдо мешавад.",
    },
    "ru": {
        "down": "Отличная неделя! Экранное время {name} снизилось на {pct}%. Похвалите за это — поддержка работает лучше запретов.",
        "up": "Экранное время выросло на {pct}%. Попробуйте семейный «час без телефона» перед сном — книга, прогулка или настольная игра.",
        "flat": "Спокойная неделя. Поговорите с {name} о любимом приложении — так вы лучше поймёте его интересы.",
        "empty": "Данных за неделю пока мало. Через несколько дней здесь появится полный итог.",
    },
    "en": {
        "down": "Great week! {name}'s screen time dropped {pct}%. Praise it — encouragement works better than bans.",
        "up": "Screen time went up {pct}%. Try a family 'phone-free hour' before bed — a book, a walk or a board game.",
        "flat": "A calm week. Ask {name} about their favourite app — you'll understand their interests better.",
        "empty": "Not much data this week yet. After a few days of use a full summary will appear here.",
    },
}


def week_note(week: dict, lang: str) -> str:
    """Хулосаи гарми бе-LLM (агар AI дастнорас бошад, ҳамин нишон дода мешавад)."""

    texts = NOTE.get(lang, NOTE["tg"])
    name = week["child"]["name"]
    if week["total_minutes"] == 0:
        return texts["empty"]
    change = week["change_percent"]
    if change is not None and change <= -10:
        return texts["down"].format(name=name, pct=abs(change))
    if change is not None and change >= 15:
        return texts["up"].format(name=name, pct=change)
    return texts["flat"].format(name=name)
