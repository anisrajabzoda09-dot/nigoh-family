"""Checks for in-app reviews: validation, one review per user, moderation before the site shows it."""

import os as _os
import sys as _sys

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from unittest.mock import patch

from fastapi import HTTPException
from pydantic import ValidationError
from starlette.requests import Request
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401
from app.core.mobile_auth import issue_token
from app.db.base import Base
from app.models.review import Review
from app.models.user import User
from app.routers import app_reviews
from app.routers.app_reviews import AppReview, PublishDecision, admin_reviews, publish_review, submit_review

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)


def request(token: str, role: str, ip: str) -> Request:
    return Request({
        "type": "http", "method": "POST", "scheme": "http", "path": "/api/mobile/review", "raw_path": b"/x",
        "query_string": b"", "client": (ip, 1), "server": ("test", 80),
        "headers": [(b"authorization", f"Bearer {token}".encode()), (b"x-nigoh-role", role.encode())],
    })


def main() -> None:
    db = Session()
    parent = User(email="review-parent@test.tj", full_name="Фарида Р.", role="parent")
    db.add(parent)
    db.commit()
    req = request(issue_token(db, parent), "parent", "10.0.0.1")

    # Validation: rating 1..5, unknown "liked" keys are dropped, whitespace squeezed.
    try:
        AppReview(rating=6)
        raise AssertionError("rating 6 accepted")
    except ValidationError:
        pass
    clean = AppReview(rating=5, comment="  Хеле   хуб  ", liked=["map", "map", "hack", "chat"])
    assert clean.comment == "Хеле хуб" and clean.liked == ["map", "chat"], clean

    # A 5-star review with no words and nothing liked is refused (no empty praise).
    try:
        submit_review(AppReview(rating=5), req, db)
        raise AssertionError("empty 5-star review accepted")
    except HTTPException as exc:
        assert exc.status_code == 422

    first = submit_review(AppReview(rating=5, comment="Харита хеле қулай", liked=["map"]), req, db)["review"]
    assert first["source"] == "app" and first["is_published"] is False, first
    assert first["author_name"] == "Фарида Р." and first["role_title"].startswith("Волид"), first
    assert first["liked"] == ["map"], first

    # Same user again: the review is replaced, not duplicated, and goes back to moderation.
    second = submit_review(AppReview(rating=3, comment="Батарея зуд тамом мешавад"), req, db)["review"]
    assert second["id"] == first["id"], (first, second)
    assert db.query(Review).filter(Review.source == "app").count() == 1
    assert second["rating"] == 3 and second["is_published"] is False

    # Low ratings may be sent without text (feedback still counts).
    assert submit_review(AppReview(rating=2), req, db)["review"]["comment"] == "—"

    # Admin-only moderation endpoints.
    with patch.object(app_reviews, "get_current_user", return_value={"id": 1, "role": "parent"}):
        try:
            admin_reviews(req, db)
            raise AssertionError("non-admin listed reviews")
        except HTTPException as exc:
            assert exc.status_code == 403
    with patch.object(app_reviews, "get_current_user", return_value={"id": 1, "role": "admin"}):
        listed = admin_reviews(req, db, source="app")["reviews"]
        assert len(listed) == 1 and listed[0]["id"] == first["id"]
        published = publish_review(first["id"], PublishDecision(published=True), req, db)["review"]
        assert published["is_published"] is True
        try:
            publish_review(9999, PublishDecision(published=True), req, db)
            raise AssertionError("missing review published")
        except HTTPException as exc:
            assert exc.status_code == 404

    # The public site query shows only published reviews.
    db.add(Review(author_name="Spam", role_title="x", rating=5, comment="spam", date="2026-12-04",
                  source="app", is_published=0))
    db.commit()
    shown = [r.author_name for r in db.query(Review).filter(Review.is_published == 1).all()]
    assert "Spam" not in shown and "Фарида Р." in shown, shown

    print("ALL APP REVIEW CHECKS PASSED")


if __name__ == "__main__":
    main()
