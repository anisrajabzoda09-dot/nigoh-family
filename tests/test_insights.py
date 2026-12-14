"""Checks for NIGOH AI insights and the «Week of the child» story data."""

import os as _os
import sys as _sys
from datetime import date, datetime, timedelta, timezone

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core import insights
from app.db.base import Base
from app.models.app_rule import AppRule
from app.models.app_usage import AppUsageDaily
from app.models.chat import ChatMessage
from app.models.child import Child
from app.models.extension_request import AppExtensionRequest
from app.models.family_extras import LocationPoint
from app.models.user import User

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)

# 18:00 дар Душанбе (UTC+5) — пас аз 14:00, «вақти экран зиёд шуд» нишон дода мешавад.
NOW = datetime(2026, 12, 14, 13, 0, tzinfo=timezone.utc)
TODAY = date(2026, 12, 14)


def kinds(items):
    return [i["kind"] for i in items]


def main() -> None:
    db = Session()
    parent = User(email="ins-parent@test.tj", full_name="Parent", role="parent")
    db.add(parent)
    db.commit()
    child = Child(parent_id=parent.id, name="Алиҷон", age=10, pairing_code="515151", is_paired=1,
                  battery_level=15, seen_at=(NOW - timedelta(minutes=5)).replace(tzinfo=None))
    db.add(child)
    db.commit()

    # Таърих: 6 рӯзи пешина 60 дақиқа, имрӯз 120 (100% зиёд).
    db.add(AppRule(child_id=child.id, package_name="com.google.android.youtube", app_name="YouTube", is_installed=1))
    db.add(AppRule(child_id=child.id, package_name="com.roblox.client", app_name="Roblox", is_installed=1,
                   installed_at=(NOW - timedelta(hours=3)).replace(tzinfo=None)))
    for i in range(1, 7):
        db.add(AppUsageDaily(child_id=child.id, package_name="com.google.android.youtube",
                             usage_date=TODAY - timedelta(days=i), minutes=60))
    # Шаб: соати 23:40-и Душанбе = 18:40 UTC-и дирӯз.
    db.add(AppUsageDaily(child_id=child.id, package_name="com.google.android.youtube", usage_date=TODAY, minutes=90,
                         last_used_at=datetime(2026, 12, 13, 18, 40)))
    db.add(AppUsageDaily(child_id=child.id, package_name="com.roblox.client", usage_date=TODAY, minutes=30))
    db.add(AppExtensionRequest(child_id=child.id, package_name="com.roblox.client", requested_minutes=15))
    # Роҳ: якчанд нуқта ~1 км дар Душанбе.
    for k in range(12):
        db.add(LocationPoint(child_id=child.id, latitude=38.5598 + k * 0.0008, longitude=68.7870,
                             created_at=(NOW - timedelta(hours=4) + timedelta(minutes=10 * k)).replace(tzinfo=None)))
    db.add(ChatMessage(child_id=child.id, sender_role="parent", sender_name="P", content="Салом",
                       created_at=(NOW - timedelta(days=1)).replace(tzinfo=None)))
    db.commit()

    facts = {"battery_level": 15, "protection_missing": ["usage"]}
    items = insights.build_insights(db, child, facts, "tg", now=NOW)
    k = kinds(items)
    assert "battery" in k and "screen_up" in k and "new_apps" in k and "night" in k, k
    assert "requests" in k and "protection" in k, k
    assert len(items) <= 6
    # Огоҳиҳо (warn) пеш аз маълумоти оддӣ.
    levels = [i["level"] for i in items]
    assert levels == sorted(levels, key=lambda l: {"warn": 0, "action": 1, "good": 2, "info": 3}[l]), levels
    up = next(i for i in items if i["kind"] == "screen_up")
    assert "100%" in up["body"] and "Алиҷон" in up["ask"], up
    night = next(i for i in items if i["kind"] == "night")
    assert "23:40" in night["body"] and "YouTube" in night["body"], night
    assert "Roblox" in next(i for i in items if i["kind"] == "new_apps")["body"]

    ru = insights.build_insights(db, child, facts, "ru", now=NOW)
    assert any("Батарея" in i["title"] for i in ru), ru
    en = insights.build_insights(db, child, {}, "en", now=NOW)
    assert all(i["ask"] for i in en)

    # Субҳ (09:00) «зиёд шуд» нишон дода намешавад.
    morning = insights.build_insights(db, child, {}, "tg", now=datetime(2026, 12, 14, 4, 0, tzinfo=timezone.utc))
    assert "screen_up" not in kinds(morning)

    # Офлайн 5 соат.
    child.seen_at = (NOW - timedelta(hours=5)).replace(tzinfo=None)
    db.commit()
    off = insights.build_insights(db, child, {"battery_level": 15}, "tg", now=NOW)
    assert "offline" in kinds(off) and "battery" not in kinds(off), kinds(off)

    week = insights.build_week(db, child, "tg", now=NOW)
    assert week["minutes"][-1] == 120 and week["total_minutes"] == 6 * 60 + 120, week
    assert week["top_apps"][0]["name"] == "YouTube", week["top_apps"]
    assert week["best_day"]["minutes"] == 60 and week["busiest_day"]["minutes"] == 120
    assert week["messages"] == 1 and week["new_apps"] == 1, week
    assert week["km"] > 0.5, week["km"]
    assert week["change_percent"] is None  # ҳафтаи пешина маълумот надорад
    note = insights.week_note(week, "tg")
    assert "Алиҷон" in note, note
    assert insights.week_note(dict(week, change_percent=-30), "en").startswith("Great week")
    assert "15" not in insights.week_note(dict(week, total_minutes=0), "ru")
    assert insights.fmt_minutes(135, "tg") == "2 с 15 д" and insights.fmt_minutes(5, "en") == "5 m"

    print("ALL INSIGHTS CHECKS PASSED")


if __name__ == "__main__":
    main()
