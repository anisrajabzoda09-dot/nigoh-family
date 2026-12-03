"""Checks for the day route (blue line + visited places), eco-traffic, locate-now, instant online and NIGOH AI v2."""

import os as _os
import sys as _sys
from datetime import date, datetime, timedelta, timezone

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from starlette.requests import Request
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core import day_trail, gemini_ai
from app.core import events as family_events
from app.core.mobile_auth import issue_token
from app.core.security import rate_limiter
from app.db.base import Base
from app.models.app_rule import AppRule
from app.models.app_usage import AppDataDaily
from app.models.child import Child
from app.models.family_extras import FamilyEvent, LocationPoint, SafePlace
from app.models.user import User
from app.routers.mobile import mobile_snapshot_v2, update_mobile_app_rule_v2
from app.routers.mobile_family import (
    AiHelpRequest,
    AiTurn,
    DataUsageItem,
    DataUsageReport,
    ai_agent,
    data_usage_report,
    day_trail_view,
    report_data_usage,
    request_locate,
)
from app.schemas.mobile import AppControlUpdateRequest

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)
CHECKS = 0


def check(condition, label):
    global CHECKS
    assert condition, label
    CHECKS += 1


def request(token: str, role: str, path: str, lang: str = "tg") -> Request:
    return Request({
        "type": "http", "method": "POST", "scheme": "http", "path": path, "raw_path": path.encode(),
        "query_string": b"",
        "headers": [
            (b"authorization", f"Bearer {token}".encode()),
            (b"x-nigoh-role", role.encode()),
            (b"x-nigoh-lang", lang.encode()),
        ],
        "client": ("127.0.0.1", 1234), "server": ("test", 80),
    })


def test_trail_math() -> None:
    base = datetime(2026, 12, 3, 3, 0, tzinfo=timezone.utc)  # 08:00 Душанбе
    home = (38.5600, 68.7700)
    school = (38.5700, 68.7800)
    pts = []
    # 30 дақиқа дар хона
    for i in range(7):
        pts.append(day_trail.Point(home[0] + 0.00001 * i, home[1], base + timedelta(minutes=5 * i), 10))
    # роҳ ба мактаб (10 дақ)
    for i in range(1, 10):
        f = i / 10
        pts.append(day_trail.Point(home[0] + (school[0] - home[0]) * f, home[1] + (school[1] - home[1]) * f,
                                   base + timedelta(minutes=30 + i), 12))
    # ҷаҳиши GPS (ғайривоқеӣ) ва нуқтаи хеле нодуруст
    pts.append(day_trail.Point(40.0, 70.0, base + timedelta(minutes=40, seconds=10), 10))
    pts.append(day_trail.Point(38.565, 68.775, base + timedelta(minutes=40, seconds=20), 900))
    # 2 соат дар мактаб
    for i in range(25):
        pts.append(day_trail.Point(school[0], school[1] + 0.00001 * (i % 3), base + timedelta(minutes=41 + 5 * i), 8,
                                   address="Мактаби №1"))
    cleaned = day_trail.clean(pts)
    check(all(p.lat < 39 for p in cleaned), "GPS jump removed")
    check(all((p.accuracy or 0) <= 150 for p in cleaned), "inaccurate point removed")

    class Place:
        id, name, latitude, longitude, radius_meters = 7, "Мактаб", school[0], school[1], 120

    stops = day_trail.stops(cleaned, [Place()])
    check(len(stops) == 2, f"two stops expected, got {len(stops)}")
    check(stops[0]["minutes"] >= 29 and stops[0]["place_name"] is None, "home stop ~30 min")
    check(stops[1]["place_name"] == "Мактаб" and stops[1]["ongoing"], "school stop named and ongoing")
    check(stops[1]["address"] == "Мактаби №1", "stop keeps address")
    line = day_trail.simplify(cleaned)
    check(2 <= len(line) < len(cleaned), "line simplified")
    dist = sum(day_trail.haversine_m(a.lat, a.lng, b.lat, b.lng) for a, b in zip(cleaned, cleaned[1:]))
    check(1300 < dist < 1600, f"distance ~1.4 km, got {dist:.0f}")
    start, end = day_trail.day_bounds_utc(date(2026, 12, 3))
    check(start == datetime(2026, 12, 2, 19, 0) and end - start == timedelta(days=1), "Dushanbe day bounds")


def main() -> None:
    test_trail_math()
    db = Session()
    parent = User(email="trail-parent@test.tj", full_name="Фарида", role="parent")
    child_user = User(email="trail-child@test.tj", full_name="Алиҷон", role="child")
    db.add_all([parent, child_user])
    db.commit()
    child = Child(parent_id=parent.id, user_id=child_user.id, name="Алиҷон", age=10,
                  pairing_code="919191", is_paired=1, address="кӯчаи Бухоро", latitude=38.56, longitude=68.77,
                  battery_level=80, is_online=1, location_updated_at=datetime.now(timezone.utc))
    db.add(child)
    db.commit()
    db.add_all([
        AppRule(child_id=child.id, package_name="com.google.android.youtube", app_name="YouTube", is_installed=1),
        AppRule(child_id=child.id, package_name="org.telegram.messenger", app_name="Telegram", is_installed=1),
        SafePlace(child_id=child.id, name="Хона", latitude=38.56, longitude=68.77, radius_meters=100),
    ])
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    for i in range(8):
        db.add(LocationPoint(child_id=child.id, latitude=38.56, longitude=68.77 + 0.00001 * i,
                             accuracy=8, battery_level=80, address="кӯчаи Бухоро",
                             created_at=now - timedelta(minutes=40 - 5 * i)))
    db.commit()
    parent_token = issue_token(db, parent)
    child_token = issue_token(db, child_user)
    p_req = request(parent_token, "parent", f"/api/mobile/v2/children/{child.id}/x")
    c_req = request(child_token, "child", f"/api/mobile/v2/children/{child.id}/x")

    # --- Day route ---
    trail = day_trail_view(child.id, p_req, db, None)
    check(trail["raw_count"] == 8 and len(trail["points"]) >= 2, "today points returned")
    check(trail["stops"] and trail["stops"][0]["place_name"] == "Хона", "stop at home detected")
    try:
        day_trail_view(child.id, p_req, db, date.today() + timedelta(days=2))
        check(False, "future date rejected")
    except Exception as exc:  # HTTPException
        check(getattr(exc, "status_code", None) == 422, "future date rejected")
    try:
        day_trail_view(child.id, c_req, db, None)
        check(False, "child cannot read the day route")
    except Exception as exc:
        check(getattr(exc, "status_code", None) == 403, "child cannot read the day route")

    # --- Eco-traffic ---
    res = update_mobile_app_rule_v2(child.id, "com.google.android.youtube",
                                    AppControlUpdateRequest(daily_data_limit_mb=300), p_req, db)
    yt = next(a for a in res["child"]["apps"] if a["package_name"] == "com.google.android.youtube")
    check(yt["daily_data_limit_mb"] == 300, "data limit saved and returned to phones")
    report_data_usage(child.id, DataUsageReport(apps=[
        DataUsageItem(package_name="com.google.android.youtube", mobile_bytes=150 * 1_048_576, wifi_bytes=50 * 1_048_576),
        DataUsageItem(package_name="org.telegram.messenger", mobile_bytes=3 * 1_048_576, wifi_bytes=0),
    ]), c_req, db)
    # Ҳисоботи кӯҳнатар қимати калонро кам намекунад.
    report_data_usage(child.id, DataUsageReport(apps=[
        DataUsageItem(package_name="com.google.android.youtube", mobile_bytes=1, wifi_bytes=1),
    ]), c_req, db)
    row = db.query(AppDataDaily).filter(AppDataDaily.package_name == "com.google.android.youtube").one()
    check(row.mobile_bytes == 150 * 1_048_576, "counters never go backwards")
    report = data_usage_report(child.id, p_req, db, 7)
    check(report["apps"][0]["app_name"] == "YouTube", "report sorted by MB")
    check(report["apps"][0]["daily_data_limit_mb"] == 300, "report shows limit")
    check(report["days"][-1]["mobile_bytes"] == 153 * 1_048_576, "daily mobile total")
    snap = mobile_snapshot_v2(p_req, db)
    yt = next(a for a in snap["children"][0]["apps"] if a["package_name"] == "com.google.android.youtube")
    check(yt["data_mobile_bytes_today"] == 150 * 1_048_576, "snapshot carries today's MB")
    try:
        report_data_usage(child.id, DataUsageReport(apps=[]), p_req, db)
        check(False, "parent cannot post traffic")
    except Exception as exc:
        check(getattr(exc, "status_code", None) == 403, "parent cannot post traffic")

    # --- Locate now ---
    request_locate(child.id, p_req, db)
    ev = db.query(FamilyEvent).filter(FamilyEvent.kind == "locate").one()
    check(ev.target_role == "child", "locate event goes to the child phone")

    # --- Instant online ---
    child.seen_at = None
    child.is_online = 0
    child.location_updated_at = datetime.now(timezone.utc) - timedelta(hours=2)
    db.commit()
    check(family_events.mark_seen(child) is True and child.is_online == 1, "first contact marks online")
    check(family_events.mark_seen(child) is False, "repeated contact is throttled")
    last = family_events.last_contact(child)
    check(last is not None and datetime.now(timezone.utc) - last < timedelta(seconds=5), "last contact uses seen_at")
    db.commit()
    snap = mobile_snapshot_v2(p_req, db)
    check(snap["children"][0]["seen_at"], "snapshot exposes seen_at")

    # --- NIGOH AI v2 ---
    captured = {}

    def fake_chat(system, contents, search=True, temperature=0.4):
        captured["system"], captured["contents"], captured["search"] = system, contents, search
        return "Алиҷон ҳоло дар Хона аст.", [{"title": "x", "url": "https://example.com"}]

    original = gemini_ai.chat
    gemini_ai.chat = fake_chat
    try:
        res = ai_agent(child.id, AiHelpRequest(
            question="Имрӯз дар куҷо буд?",
            history=[AiTurn(role="model", text="Салом!"), AiTurn(role="user", text="Салом"),
                     AiTurn(role="model", text="Чӣ хизмат?")],
        ), p_req, db)
        check(res["answer"].startswith("Алиҷон"), "AI answer returned")
        check(res["sources"][0]["url"] == "https://example.com", "web sources returned")
        check(len(res["suggestions"]) >= 2, "follow-up suggestions")
        system = captured["system"]
        check("Хона" in system and "YouTube" in system, "live context (places, traffic) given to AI")
        check("38.56" not in system and "68.77" not in system, "exact coordinates never sent")
        check("Eco-traffic" in system and "Day route" in system, "app guide included")
        roles = [c["role"] for c in captured["contents"]]
        check(roles[0] == "user" and roles[-1] == "user", "history starts and ends with user")
        check(all(a != b for a, b in zip(roles, roles[1:])), "roles alternate")
        check("Имрӯз дар куҷо буд?" in captured["contents"][-1]["parts"][0]["text"], "question is last")
        check(captured["search"] is True, "web search enabled")

        def broken(*_a, **_k):
            raise gemini_ai.GeminiUnavailable("down")

        gemini_ai.chat = broken
        res = ai_agent(child.id, AiHelpRequest(question="Куҷост фарзанд?"), p_req, db)
        check("Алиҷон" in res["answer"], "offline fallback still answers status")
    finally:
        gemini_ai.chat = original
        rate_limiter._history.clear()
        db.close()
    print(f"ALL {CHECKS} DAY-TRAIL/DATA/AI CHECKS PASSED")


if __name__ == "__main__":
    main()
