"""Focused checks for Protection Center and safe Gemini previews."""

import json
import os as _os
import sys as _sys
from datetime import date, datetime, timezone

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from starlette.requests import Request
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core import events as family_events
from app.core import gemini_ai
from app.core.mobile_auth import issue_token
from app.core.security import rate_limiter
from app.db.base import Base
from app.models.app_rule import AppRule
from app.models.app_usage import AppUsageDaily
from app.models.child import Child
from app.models.family_extras import FamilyEvent
from app.models.user import User
from app.routers.mobile import mobile_snapshot_v2
from app.routers.mobile_family import (
    AiInstruction,
    AiHelpRequest,
    AiCategoriesApply,
    AiCategoryAction,
    ProtectionState,
    ai_weekly_summary,
    ai_agent,
    preview_ai_rules,
    preview_ai_categories,
    apply_ai_categories,
    report_protection,
)


engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)


def request(token: str, role: str, path: str, lang: str = "tg") -> Request:
    headers = [
        (b"authorization", f"Bearer {token}".encode()),
        (b"x-nigoh-role", role.encode()),
        (b"x-nigoh-lang", lang.encode()),
    ]
    return Request({
        "type": "http",
        "method": "POST",
        "scheme": "http",
        "path": path,
        "raw_path": path.encode(),
        "query_string": b"",
        "headers": headers,
        "client": ("127.0.0.1", 1234),
        "server": ("test", 80),
    })


def main() -> None:
    db = Session()
    parent = User(email="ai-parent@test.tj", full_name="Parent", role="parent")
    child_user = User(email="ai-child@test.tj", full_name="Child", role="child")
    db.add_all([parent, child_user])
    db.commit()
    db.refresh(parent)
    db.refresh(child_user)
    child = Child(
        parent_id=parent.id,
        user_id=child_user.id,
        name="Test child",
        age=11,
        pairing_code="818181",
        is_paired=1,
    )
    db.add(child)
    db.commit()
    db.refresh(child)
    db.add_all([
        AppRule(child_id=child.id, package_name="com.game.fun", app_name="Fun Game", is_installed=1),
        AppRule(child_id=child.id, package_name="com.android.dialer", app_name="Phone", is_installed=1),
        AppUsageDaily(
            child_id=child.id,
            package_name="com.game.fun",
            usage_date=date.today(),
            minutes=37,
        ),
    ])
    child.address = "Душанбе, Рӯдакӣ 10"
    child.latitude = 38.57
    child.longitude = 68.78
    child.battery_level = 10
    child.is_online = 1
    child.location_updated_at = datetime.now(timezone.utc)
    db.commit()
    parent_token = issue_token(db, parent)
    child_token = issue_token(db, child_user)
    child_id = child.id
    parent_request = request(parent_token, "parent", f"/api/mobile/v2/children/{child_id}/ai")
    child_request = request(child_token, "child", f"/api/mobile/v2/children/{child_id}/protection")

    family_events.on_battery(db, child, 10)
    family_events.on_battery(db, child, 9)
    db.commit()
    battery_events = db.query(FamilyEvent).filter(
        FamilyEvent.child_id == child_id,
        FamilyEvent.kind == "low_battery",
    ).all()
    assert len(battery_events) == 1
    assert json.loads(battery_events[0].data_json) == {"battery": 10, "threshold": 10}
    family_events.on_battery(db, child, 20)
    family_events.on_battery(db, child, 10)
    db.commit()
    assert db.query(FamilyEvent).filter(
        FamilyEvent.child_id == child_id,
        FamilyEvent.kind == "low_battery",
    ).count() == 2

    result = report_protection(
        child_id,
        ProtectionState(
            usage=True,
            overlay=False,
            accessibility=True,
            location=True,
            notifications=True,
            appVersion="2.24.0",
            versionCode=52,
        ),
        child_request,
        db,
    )
    assert result["protection"]["overlay"] is False
    snapshot = mobile_snapshot_v2(parent_request, db)
    payload = snapshot["children"][0]
    assert payload["protection"]["appVersion"] == "2.24.0"

    original = gemini_ai.generate_json
    try:
        gemini_ai.generate_json = lambda prompt, schema: (_ for _ in ()).throw(
            AssertionError("Live child status must not be sent to Gemini")
        )
        status_request = request(
            parent_token,
            "parent",
            f"/api/mobile/v2/children/{child_id}/ai/agent",
            lang="ru",
        )
        response = ai_agent(
            child_id,
            AiHelpRequest(question="Где ребёнок, какой заряд и состояние телефона?"),
            status_request,
            db,
        )
        assert "Состояние Test child" in response["answer"]
        assert "Душанбе, Рӯдакӣ 10" in response["answer"]
        assert "Батарея: 10%" in response["answer"]
        assert response["facts"]["screen_time_minutes_today"] == 37
        assert response["actions"] == []

        def fake_rules(prompt, schema):
            assert "Test child" not in prompt
            return {
                "summary": "Пешниҳод барои вақти бозӣ.",
                "actions": [
                    {"package_name": "com.game.fun", "is_blocked": True, "daily_limit_minutes": 45, "reason": "Меъёр"},
                    {"package_name": "com.android.dialer", "is_blocked": True, "reason": "Нодуруст"},
                    {"package_name": "not.installed", "is_blocked": True, "reason": "Нодуруст"},
                ],
            }

        gemini_ai.generate_json = fake_rules
        response = ai_agent(
            child_id,
            AiHelpRequest(question="Заблокируй Fun Game"),
            status_request,
            db,
        )
        assert response["requires_confirmation"] is True
        assert response["actions"][0]["package_name"] == "com.game.fun"
        assert response["actions"][0]["is_blocked"] is True

        response = preview_ai_rules(
            child_id,
            AiInstruction(instruction="Бозиро як соат мон"),
            parent_request,
            db,
        )
        proposal = response["proposal"]
        assert response["applied"] is False
        assert [item["package_name"] for item in proposal["actions"]] == [
            "com.game.fun", "com.android.dialer"
        ]
        assert proposal["actions"][1]["is_blocked"] is False
        assert db.query(AppRule).filter(AppRule.package_name == "com.game.fun").one().daily_limit_minutes == 60

        gemini_ai.generate_json = lambda prompt, schema: {
            "summary": "Истифода муътадил аст.", "tips": ["Танаффус кунед."]
        }
        response = ai_weekly_summary(child_id, parent_request, db)
        assert response["tips"] == ["Танаффус кунед."]

        gemini_ai.generate_json = lambda prompt, schema: {
            "categories": [
                {"package_name": "com.game.fun", "category": "games"},
                {"package_name": "not.installed", "category": "social"},
            ]
        }
        response = preview_ai_categories(child_id, parent_request, db)
        assert response == {
            "status": "success",
            "categories": [{"package_name": "com.game.fun", "category": "games"}],
            "applied": False,
        }
        assert db.query(AppRule).filter(AppRule.package_name == "com.game.fun").one().category is None
        response = apply_ai_categories(
            child_id,
            AiCategoriesApply(categories=[
                AiCategoryAction(package_name="com.game.fun", category="games")
            ]),
            parent_request,
            db,
        )
        assert response["updated"] == 1
        assert db.query(AppRule).filter(AppRule.package_name == "com.game.fun").one().category == "games"
    finally:
        gemini_ai.generate_json = original
        rate_limiter._history.clear()
        db.close()
    print("ALL AI/PROTECTION CHECKS PASSED")


if __name__ == "__main__":
    main()
