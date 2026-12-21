"""Файл: акс ва паёми овозӣ дар чати оила, ва «рамзи барномаро фаромӯш кардам».

Медиа берун аз `static` нигоҳ дошта мешавад (`app/data/chat_media/<child_id>/`) ва танҳо ба волид ва
фарзанди ҳамон оила дода мешавад. Паём дар чат ҳамчун `message_type = image | voice` бо
`content = "media:<ном>"` сабт мешавад.
"""

import base64
import binascii
import os
import re
import shutil
import uuid
from datetime import datetime, timezone
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.core import events as family_events
from app.core.config import settings
from app.core.mobile_auth import require_mobile_user
from app.core.security import check_rate_limit
from app.crud.crud_chat import send_message
from app.db.session import get_db
from app.routers.mobile_family import _child, _child_only, _parent_only

router = APIRouter(prefix="/api/mobile/v2/children/{child_id}", tags=["Mobile chat media"])

MEDIA_ROOT = os.path.join(settings.BASE_DIR, "data", "chat_media")
MAX_IMAGE = 1_500_000
MAX_VOICE = 2_000_000
_NAME = re.compile(r"^[0-9a-f]{32}\.(jpg|png|m4a)$")


def media_dir(child_id: int) -> str:
    return os.path.join(MEDIA_ROOT, str(int(child_id)))


def purge_media(child_id: int) -> None:
    """Ҳангоми хориҷ кардани фарзанд ҳамаи акс ва овозҳои чат нест мешаванд."""
    shutil.rmtree(media_dir(child_id), ignore_errors=True)


class MediaUpload(BaseModel):
    kind: Literal["image", "voice"]
    data_base64: str = Field(min_length=10, max_length=2_800_000)
    duration_sec: int = Field(default=0, ge=0, le=300)


def _decode(kind: str, raw: str) -> tuple[bytes, str]:
    if "," in raw[:80]:
        raw = raw.split(",", 1)[1]
    try:
        data = base64.b64decode(raw, validate=True)
    except (binascii.Error, ValueError):
        raise HTTPException(status_code=422, detail="Файл нодуруст аст")
    if kind == "image":
        if len(data) > MAX_IMAGE:
            raise HTTPException(status_code=413, detail="Сурат хеле калон аст")
        if data.startswith(b"\xff\xd8\xff"):
            return data, "jpg"
        if data.startswith(b"\x89PNG\r\n\x1a\n"):
            return data, "png"
        raise HTTPException(status_code=422, detail="Танҳо сурати JPEG ё PNG")
    if len(data) > MAX_VOICE:
        raise HTTPException(status_code=413, detail="Паёми овозӣ хеле дароз аст")
    # AAC дар контейнери MP4/M4A: «ftyp» дар байти 4.
    if len(data) < 12 or data[4:8] != b"ftyp":
        raise HTTPException(status_code=422, detail="Формати овоз нодуруст аст")
    return data, "m4a"


@router.post("/chat/media")
def upload_media(child_id: int, payload: MediaUpload, request: Request, db: Session = Depends(get_db)):
    """Акс ё паёми овозиро сабт карда, ҳамчун паёми чат мефиристад."""

    check_rate_limit(request, "chat-media", max_requests=60, window_seconds=600)
    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    data, ext = _decode(payload.kind, payload.data_base64)
    os.makedirs(media_dir(child.id), exist_ok=True)
    name = f"{uuid.uuid4().hex}.{ext}"
    with open(os.path.join(media_dir(child.id), name), "wb") as handle:
        handle.write(data)
    role = "parent" if user.get("role") == "parent" else "child"
    message = send_message(db=db, child_id=child.id, sender_role=role,
                           sender_name=user.get("full_name") or role, content=f"media:{name}",
                           message_type=payload.kind, duration_sec=payload.duration_sec)
    sender = user.get("full_name") or ("Волидайн" if role == "parent" else child.name)
    body = "📷 Сурат" if payload.kind == "image" else f"🎤 Паёми овозӣ ({payload.duration_sec} с)"
    family_events.emit(db, child, "child" if role == "parent" else "parent", "message", sender, body,
                       {"sender": sender, "media": payload.kind})
    db.commit()
    return {"status": "success", "message": message}


@router.get("/chat/media/{name}")
def get_media(child_id: int, name: str, request: Request, db: Session = Depends(get_db)):
    """Файли акс ё овоз — танҳо барои ҳамин оила."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    if not _NAME.match(name):
        raise HTTPException(status_code=404, detail="Файл ёфт нашуд")
    path = os.path.join(media_dir(child.id), name)
    if not os.path.isfile(path):
        raise HTTPException(status_code=404, detail="Файл ёфт нашуд")
    media = {"jpg": "image/jpeg", "png": "image/png", "m4a": "audio/mp4"}[name.rsplit(".", 1)[1]]
    return FileResponse(path, media_type=media, headers={"Cache-Control": "private, max-age=86400"})


# ---------- Қулфи барнома: «рамзро фаромӯш кардам» ----------

@router.post("/app-lock/forgot")
def app_lock_forgot(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Фарзанд рамзи қулфи NIGOH-ро фаромӯш кард — ба волидайн хабар меравад."""

    check_rate_limit(request, "app-lock-forgot", max_requests=5, window_seconds=600)
    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    family_events.emit(db, child, "parent", "app_lock_forgot", f"{child.name} рамзи NIGOH-ро фаромӯш кард",
                       "Дар корти фарзанд «Рамзи барномаро бекор кардан»-ро пахш кунед.", {})
    db.commit()
    return {"status": "success"}


@router.post("/app-lock/reset")
def app_lock_reset(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Волид рамзи қулфи барномаро дар телефони фарзанд бекор мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    child.app_lock_reset_at = datetime.now(timezone.utc).replace(tzinfo=None)
    family_events.emit(db, child, "child", "app_lock_reset", "Рамзи NIGOH бекор шуд",
                       "Барномаро кушоед ва рамзи нав гузоред.", {})
    db.commit()
    return {"status": "success", "reset_at": child.app_lock_reset_at.isoformat()}


@router.get("/app-lock")
def app_lock_state(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Вақти охирини бекор кардани рамз (телефони фарзанд онро бо вақти гузоштани рамз муқоиса мекунад)."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    reset = getattr(child, "app_lock_reset_at", None)
    return {"status": "success", "reset_at": reset.isoformat() + "Z" if reset else None}
