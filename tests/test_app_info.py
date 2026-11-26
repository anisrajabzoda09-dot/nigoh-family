"""Checks for the per-app info sheet: install time, yesterday's usage and browser sites."""

import os as _os
import sys as _sys
from datetime import date, datetime, timedelta, timezone

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from fastapi import HTTPException
from starlette.requests import Request
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core.mobile_auth import issue_token
from app.db.base import Base
from app.models.app_rule import AppRule
from app.models.app_usage import AppUsageDaily
from app.models.child import Child
from app.models.user import User
from app.routers.mobile_family import WebVisitBatch, _clean_domain, app_info, report_web_visits

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)


def request(token: str, role: str) -> Request:
    return Request({
        "type": "http", "method": "GET", "scheme": "http", "path": "/x", "raw_path": b"/x",
        "query_string": b"", "client": ("127.0.0.1", 1), "server": ("test", 80),
        "headers": [(b"authorization", f"Bearer {token}".encode()), (b"x-nigoh-role", role.encode())],
    })


def main() -> None:
    db = Session()
    parent = User(email="info-parent@test.tj", full_name="Parent", role="parent")
    kid = User(email="info-child@test.tj", full_name="Kid", role="child")
    db.add_all([parent, kid])
    db.commit()
    child = Child(parent_id=parent.id, user_id=kid.id, name="Kid", age=10, pairing_code="414141", is_paired=1)
    db.add(child)
    db.commit()
    installed = datetime(2026, 11, 1, 9, 30)
    today = date.today()
    db.add_all([
        AppRule(child_id=child.id, package_name="com.android.chrome", app_name="Chrome",
                is_installed=1, installed_at=installed, daily_limit_minutes=60),
        AppUsageDaily(child_id=child.id, package_name="com.android.chrome", usage_date=today, minutes=12),
        AppUsageDaily(child_id=child.id, package_name="com.android.chrome",
                      usage_date=today - timedelta(days=1), minutes=95,
                      last_used_at=datetime.now() - timedelta(days=1)),
    ])
    db.commit()
    parent_req = request(issue_token(db, parent), "parent")
    child_req = request(issue_token(db, kid), "child")

    assert _clean_domain("WWW.YouTube.com:443") == "youtube.com"
    assert _clean_domain("not a domain") is None
    assert _clean_domain("localhost") is None

    now = datetime.now(timezone.utc)
    batch = WebVisitBatch(visits=[
        {"package_name": "com.android.chrome", "domain": "www.youtube.com", "visits": 3, "last_visit_at": now},
        {"package_name": "com.android.chrome", "domain": "youtube.com", "visits": 2, "last_visit_at": now},
        {"package_name": "com.android.chrome", "domain": "wikipedia.org", "visits": 1,
         "last_visit_at": now - timedelta(minutes=5)},
        {"package_name": "com.android.chrome", "domain": "bad domain!", "visits": 1, "last_visit_at": now},
    ])
    saved = report_web_visits(child.id, batch, child_req, db)
    assert saved["saved"] == 3, saved

    try:
        report_web_visits(child.id, batch, parent_req, db)
        raise AssertionError("parent must not report visits")
    except HTTPException as exc:
        assert exc.status_code == 403

    info = app_info(child.id, "com.android.chrome", parent_req, db, days=7)
    assert info["app"]["installed_at"].startswith("2026-11-01T09:30"), info["app"]
    assert info["usage"]["today"] == 12 and info["usage"]["yesterday"] == 95, info["usage"]
    assert info["usage"]["total"] == 107 and len(info["usage"]["days"]) == 7
    assert info["usage"]["last_used_at"] is not None
    assert info["is_browser"] is True
    domains = {site["domain"]: site["visits"] for site in info["sites"]}
    assert domains == {"youtube.com": 5, "wikipedia.org": 1}, domains
    assert info["sites"][0]["domain"] == "youtube.com"  # newest first
    assert info["sites_today"] >= 1

    try:
        app_info(child.id, "com.missing", parent_req, db, days=7)
        raise AssertionError("missing app must 404")
    except HTTPException as exc:
        assert exc.status_code == 404
    try:
        app_info(child.id, "com.android.chrome", child_req, db, days=7)
        raise AssertionError("child must not read the parent info sheet")
    except HTTPException as exc:
        assert exc.status_code == 403
    print("ALL APP INFO CHECKS PASSED")


if __name__ == "__main__":
    main()
