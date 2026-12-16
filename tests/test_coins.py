"""Checks for child coins (1 coin = 5 somoni), weekly limit, payouts and weekly badges."""

import os as _os
import sys as _sys
from datetime import date, datetime, timedelta, timezone

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from fastapi import HTTPException
from pydantic import ValidationError
from starlette.requests import Request
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core import insights
from app.core.mobile_auth import issue_token
from app.db.base import Base
from app.models.app_usage import AppUsageDaily
from app.models.child import Child
from app.models.coin import CoinEntry
from app.models.family_extras import FamilyEvent
from app.models.user import User
from app.routers.coins import CoinGrant, CoinPayout, get_coins, grant_coins, payout_coins

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)


def req(token: str, role: str) -> Request:
    return Request({
        "type": "http", "method": "POST", "scheme": "http", "path": "/x", "raw_path": b"/x",
        "query_string": b"", "client": ("127.0.0.1", 1), "server": ("test", 80),
        "headers": [(b"authorization", f"Bearer {token}".encode()), (b"x-nigoh-role", role.encode())],
    })


def expect(status: int, fn, *args):
    try:
        fn(*args)
    except HTTPException as exc:
        assert exc.status_code == status, (exc.status_code, exc.detail)
        return exc
    raise AssertionError(f"expected {status}")


def main() -> None:
    db = Session()
    parent = User(email="coin-parent@test.tj", full_name="Parent", role="parent")
    other = User(email="coin-other@test.tj", full_name="Other", role="parent")
    kid = User(email="coin-kid@test.tj", full_name="Kid", role="child")
    db.add_all([parent, other, kid])
    db.commit()
    child = Child(parent_id=parent.id, user_id=kid.id, name="Алиҷон", age=10, pairing_code="616161", is_paired=1)
    db.add(child)
    db.commit()
    p, o, k = (req(issue_token(db, u), r) for u, r in ((parent, "parent"), (other, "parent"), (kid, "child")))

    try:
        CoinGrant(amount=6)
        raise AssertionError("6 coins accepted")
    except ValidationError:
        pass

    res = grant_coins(child.id, CoinGrant(amount=3, note="  Ҳафтаи   олӣ "), p, db)
    assert res["coins"] == 3 and res["somoni"] == 15 and res["rate"] == 5, res
    assert res["granted_this_week"] == 3
    assert res["history"][0]["note"] == "Ҳафтаи олӣ"
    event = db.query(FamilyEvent).filter(FamilyEvent.kind == "coins").one()
    assert event.target_role == "child" and "15 сомонӣ" in event.body, event.body

    # Дар як ҳафта ҳамагӣ 5.
    grant_coins(child.id, CoinGrant(amount=2), p, db)
    expect(409, grant_coins, child.id, CoinGrant(amount=1), p, db)

    # Фарзанд тавозунро мебинад, вале coin дода наметавонад.
    mine = get_coins(child.id, k, db)
    assert mine["coins"] == 5 and mine["somoni"] == 25, mine
    assert "badges" in mine and "suggested_coins" in mine
    expect(403, grant_coins, child.id, CoinGrant(amount=1), k, db)
    # Волиди бегона фарзандро намебинад.
    expect(404, get_coins, child.id, o, db)

    # Пардохт: аз тавозун зиёд намешавад.
    expect(409, payout_coins, child.id, CoinPayout(coins=6), p, db)
    paid = payout_coins(child.id, CoinPayout(coins=4), p, db)
    assert paid["coins"] == 1 and paid["somoni"] == 5, paid
    assert paid["history"][0]["kind"] == "payout" and paid["history"][0]["amount"] == -4
    assert db.query(FamilyEvent).filter(FamilyEvent.kind == "coins_paid").count() == 1

    # Ҳафтаи гузашта ба ҳадди ҳафтаи нав дохил намешавад.
    for e in db.query(CoinEntry).filter(CoinEntry.kind == "grant").all():
        e.week_start = (date.today() - timedelta(days=14)).isoformat()
    db.commit()
    assert grant_coins(child.id, CoinGrant(amount=5), p, db)["coins"] == 6

    # Нишонаҳо.
    week = {"total_minutes": 300, "night_days": 0, "change_percent": -20, "best_day": {"minutes": 40},
            "km": 12.0, "messages": 20, "new_apps": 0}
    assert insights.badges_for(week) == ["early_sleep", "less_screen", "calm_day", "explorer", "in_touch", "steady"]
    assert insights.badges_for(dict(week, night_days=2, change_percent=5, km=1, messages=1, new_apps=3,
                                    best_day={"minutes": 200})) == []
    assert insights.badges_for(dict(week, total_minutes=0)) == []

    # Истифода дар шаб ба нишона таъсир мекунад (23:30-и Душанбе = 18:30 UTC).
    now = datetime(2026, 12, 14, 13, 0, tzinfo=timezone.utc)
    db.add(AppUsageDaily(child_id=child.id, package_name="a.b", usage_date=date(2026, 12, 12), minutes=30,
                         last_used_at=datetime(2026, 12, 11, 18, 30)))
    db.commit()
    built = insights.build_week(db, child, "tg", now=now)
    assert built["night_days"] == 1 and "early_sleep" not in built["badges"], built
    assert 1 <= built["suggested_coins"] <= 5
    print("ALL COIN CHECKS PASSED")


if __name__ == "__main__":
    main()
