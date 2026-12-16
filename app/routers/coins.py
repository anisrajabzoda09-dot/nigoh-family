"""Файл: coin-ҳои фарзанд. Волид пас аз дидани «Ҳафтаи фарзанд» 1–5 coin медиҳад (1 coin = 5 сомонӣ);
фарзанд дар телефонаш тавозун, баробари сомонӣ ва нишонаҳои ҳафтаро мебинад. Вақте волид пулро
дод, «Пардохт кардам» тавозунро кам мекунад."""

from datetime import date, datetime, timedelta, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, Field
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core import events as family_events
from app.core import insights
from app.core.i18n import request_lang
from app.core.mobile_auth import require_mobile_user
from app.db.session import get_db
from app.models.coin import COIN_SOMONI, MAX_COINS_PER_WEEK, CoinEntry
from app.models.child import Child
from app.routers.mobile_family import _child, _parent_only

router = APIRouter(prefix="/api/mobile/v2/children/{child_id}", tags=["Mobile coins"])


class CoinGrant(BaseModel):
    amount: int = Field(ge=1, le=MAX_COINS_PER_WEEK)
    note: Optional[str] = Field(default=None, max_length=120)


class CoinPayout(BaseModel):
    coins: int = Field(ge=1, le=10_000)


def week_start(today: Optional[date] = None) -> str:
    today = today or datetime.now(insights.DUSHANBE).date()
    return (today - timedelta(days=today.weekday())).isoformat()


def balance(db: Session, child: Child) -> int:
    return int(db.query(func.coalesce(func.sum(CoinEntry.amount), 0)).filter(CoinEntry.child_id == child.id).scalar() or 0)


def granted_this_week(db: Session, child: Child) -> int:
    return int(db.query(func.coalesce(func.sum(CoinEntry.amount), 0)).filter(
        CoinEntry.child_id == child.id, CoinEntry.kind == "grant", CoinEntry.week_start == week_start(),
    ).scalar() or 0)


def _summary(db: Session, child: Child, with_badges: bool, lang: str) -> dict:
    coins = balance(db, child)
    history = db.query(CoinEntry).filter(CoinEntry.child_id == child.id).order_by(CoinEntry.id.desc()).limit(20).all()
    out = {
        "status": "success",
        "coins": coins,
        "somoni": coins * COIN_SOMONI,
        "rate": COIN_SOMONI,
        "max_per_week": MAX_COINS_PER_WEEK,
        "granted_this_week": granted_this_week(db, child),
        "history": [entry.to_dict() for entry in history],
    }
    if with_badges:
        week = insights.build_week(db, child, lang)
        out["badges"] = week["badges"]
        out["suggested_coins"] = week["suggested_coins"]
    return out


@router.get("/coins")
def get_coins(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Тавозуни coin (барои волид ва худи фарзанд) бо нишонаҳои ҳафтаи ҷорӣ."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    return _summary(db, child, with_badges=True, lang=request_lang(request.headers))


@router.post("/coins")
def grant_coins(child_id: int, payload: CoinGrant, request: Request, db: Session = Depends(get_db)):
    """Волид мукофот медиҳад: дар як ҳафта ҳамагӣ на зиёда аз 5 coin."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    already = granted_this_week(db, child)
    if already + payload.amount > MAX_COINS_PER_WEEK:
        raise HTTPException(status_code=409, detail=f"Дар ин ҳафта ҳамагӣ {MAX_COINS_PER_WEEK} coin додан мумкин аст "
                                                    f"(аллакай {already} дода шуд)")
    note = " ".join((payload.note or "").split())[:120] or None
    db.add(CoinEntry(child_id=child.id, amount=payload.amount, kind="grant", note=note,
                     week_start=week_start(), created_by=user["id"]))
    somoni = payload.amount * COIN_SOMONI
    family_events.emit(db, child, "child", "coins", f"Офарин! +{payload.amount} coin",
                       f"{payload.amount} coin = {somoni} сомонӣ" + (f" · {note}" if note else ""),
                       {"amount": payload.amount, "somoni": somoni})
    db.commit()
    return _summary(db, child, with_badges=False, lang=request_lang(request.headers))


@router.post("/coins/payout")
def payout_coins(child_id: int, payload: CoinPayout, request: Request, db: Session = Depends(get_db)):
    """Волид пулро ба фарзанд дод — ҳамин қадар coin аз тавозун кам мешавад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    have = balance(db, child)
    if payload.coins > have:
        raise HTTPException(status_code=409, detail=f"Дар ҳисоб ҳамагӣ {have} coin ҳаст")
    db.add(CoinEntry(child_id=child.id, amount=-payload.coins, kind="payout", created_by=user["id"],
                     note=f"{payload.coins * COIN_SOMONI} сомонӣ"))
    family_events.emit(db, child, "child", "coins_paid", "Пули coin-ҳо дода шуд",
                       f"{payload.coins} coin = {payload.coins * COIN_SOMONI} сомонӣ",
                       {"coins": payload.coins, "somoni": payload.coins * COIN_SOMONI})
    db.commit()
    return _summary(db, child, with_badges=False, lang=request_lang(request.headers))
