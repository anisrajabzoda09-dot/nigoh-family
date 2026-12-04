"""Файл: отзивҳо аз дохили барнома. Отзиви нав то тасдиқи админ дар сайт нашр намешавад."""

from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, Field, field_validator
from sqlalchemy.orm import Session

from app.core.mobile_auth import require_mobile_user
from app.core.security import check_rate_limit, get_current_user
from app.db.session import get_db
from app.models.review import Review
from app.models.user import User

router = APIRouter(tags=["App reviews"])

LIKED_KEYS = ("map", "apps", "chat", "tasks", "ai", "safety", "design")


class AppReview(BaseModel):
    """Отзиви корбар: баҳо (1–5), матн ва он чизе, ки маъқул аст."""

    rating: int = Field(ge=1, le=5)
    comment: str = Field(default="", max_length=600)
    liked: list[str] = Field(default_factory=list, max_length=7)
    name: Optional[str] = Field(default=None, max_length=60)

    @field_validator("comment", "name")
    @classmethod
    def squeeze(cls, value):
        return " ".join(value.split()) if isinstance(value, str) else value

    @field_validator("liked")
    @classmethod
    def known(cls, value: list[str]) -> list[str]:
        return [key for key in dict.fromkeys(value) if key in LIKED_KEYS]


class PublishDecision(BaseModel):
    published: bool


@router.post("/api/mobile/review")
def submit_review(payload: AppReview, request: Request, db: Session = Depends(get_db)):
    """Отзиви барномаро сабт мекунад; аз як корбар — як отзив (навро иваз мекунад)."""

    check_rate_limit(request, "app-review", max_requests=5, window_seconds=600)
    user = require_mobile_user(request, db)
    if payload.rating >= 4 and len(payload.comment) < 3 and not payload.liked:
        raise HTTPException(status_code=422, detail="Лутфан чанд калима нависед")
    account = db.query(User).filter(User.id == user["id"]).first()
    name = payload.name or (account.full_name if account and account.full_name else None) or "NIGOH"
    role = "Волид · Android" if user.get("role") == "parent" else "Фарзанд · Android"
    review = db.query(Review).filter(Review.source == "app", Review.user_id == user["id"]).first()
    if review is None:
        review = Review(source="app", user_id=user["id"])
        db.add(review)
    review.author_name = name[:60]
    review.role_title = role
    review.rating = payload.rating
    review.comment = payload.comment or "—"
    review.liked = ",".join(payload.liked) or None
    review.date = date.today().isoformat()
    review.is_published = 0
    db.commit()
    return {"status": "success", "review": review.to_dict()}


def _admin(request: Request) -> None:
    user = get_current_user(request)
    if not user or user.get("role") != "admin":
        raise HTTPException(status_code=403, detail="Admin only")


@router.get("/api/admin/reviews")
def admin_reviews(request: Request, db: Session = Depends(get_db), source: Optional[str] = None):
    """Рӯйхати отзивҳо барои админ (бо филтри манбаъ)."""

    _admin(request)
    query = db.query(Review)
    if source in ("site", "app"):
        query = query.filter(Review.source == source)
    return {"reviews": [r.to_dict() for r in query.order_by(Review.id.desc()).limit(200).all()]}


@router.post("/api/admin/reviews/{review_id}/publish")
def publish_review(review_id: int, payload: PublishDecision, request: Request, db: Session = Depends(get_db)):
    """Админ отзивро дар сайт нашр мекунад ё пинҳон мекунад."""

    _admin(request)
    review = db.query(Review).filter(Review.id == review_id).first()
    if review is None:
        raise HTTPException(status_code=404, detail="Отзив ёфт нашуд")
    review.is_published = 1 if payload.published else 0
    db.commit()
    return {"status": "success", "review": review.to_dict()}
