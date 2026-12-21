"""Checks for chat photos/voice (family-only access) and the app-lock «forgot» → parent reset flow."""

import base64
import os as _os
import sys as _sys
import tempfile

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
from app.models.chat import ChatMessage
from app.models.child import Child
from app.models.family_extras import FamilyEvent
from app.models.user import User
from app.routers import chat_media
from app.routers.chat_media import MediaUpload, app_lock_forgot, app_lock_reset, app_lock_state, get_media, upload_media
from app.schemas.mobile import MobileChatRequest

engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
Base.metadata.create_all(engine)
Session = sessionmaker(bind=engine)

JPEG = b"\xff\xd8\xff\xe0" + b"x" * 500
M4A = b"\x00\x00\x00\x18ftypM4A " + b"a" * 800


def req(token: str, role: str) -> Request:
    return Request({"type": "http", "method": "POST", "scheme": "http", "path": "/x", "raw_path": b"/x",
                    "query_string": b"", "client": ("127.0.0.1", 1), "server": ("test", 80),
                    "headers": [(b"authorization", f"Bearer {token}".encode()), (b"x-nigoh-role", role.encode())]})


def expect(status, fn, *args):
    try:
        fn(*args)
    except HTTPException as exc:
        assert exc.status_code == status, (exc.status_code, exc.detail)
        return
    raise AssertionError(f"expected {status}")


def main() -> None:
    chat_media.MEDIA_ROOT = tempfile.mkdtemp()
    db = Session()
    parent = User(email="m-p@test.tj", full_name="Фарида", role="parent")
    other = User(email="m-o@test.tj", full_name="Other", role="parent")
    kid = User(email="m-k@test.tj", full_name="Kid", role="child")
    db.add_all([parent, other, kid]); db.commit()
    child = Child(parent_id=parent.id, user_id=kid.id, name="Алиҷон", age=10, pairing_code="717171", is_paired=1)
    db.add(child); db.commit()
    p, o, k = (req(issue_token(db, u), r) for u, r in ((parent, "parent"), (other, "parent"), (kid, "child")))

    img = upload_media(child.id, MediaUpload(kind="image", data_base64=base64.b64encode(JPEG).decode()), p, db)["message"]
    assert img["message_type"] == "image" and img["content"].startswith("media:") and img["content"].endswith(".jpg")
    voice = upload_media(child.id, MediaUpload(kind="voice", duration_sec=7, data_base64=base64.b64encode(M4A).decode()), k, db)["message"]
    assert voice["message_type"] == "voice" and voice["duration_sec"] == 7 and voice["sender_role"] == "child"
    ev = db.query(FamilyEvent).filter(FamilyEvent.kind == "message").all()
    assert any("📷" in e.body and e.target_role == "child" for e in ev) and any("🎤" in e.body and e.target_role == "parent" for e in ev)

    name = img["content"][6:]
    assert get_media(child.id, name, k, db).path.endswith(name)          # фарзанд мебинад
    expect(404, get_media, child.id, name, o, db)                         # волиди бегона — не
    expect(404, get_media, child.id, "../../etc/passwd", p, db)
    expect(422, upload_media, child.id, MediaUpload(kind="image", data_base64=base64.b64encode(b"GIF89a" + b"x" * 40).decode()), p, db)
    expect(422, upload_media, child.id, MediaUpload(kind="voice", data_base64=base64.b64encode(b"x" * 40).decode()), p, db)
    expect(413, upload_media, child.id, MediaUpload(kind="image", data_base64=base64.b64encode(b"\xff\xd8\xff" + b"x" * 1_600_000).decode()), p, db)

    assert MobileChatRequest(content="🐱", message_type="sticker").message_type == "sticker"

    # Қулф: фарзанд фаромӯш кард → волид бекор мекунад → телефони фарзанд вақтро мебинад.
    assert app_lock_state(child.id, k, db)["reset_at"] is None
    app_lock_forgot(child.id, k, db)
    assert db.query(FamilyEvent).filter(FamilyEvent.kind == "app_lock_forgot", FamilyEvent.target_role == "parent").count() == 1
    expect(403, app_lock_forgot, child.id, p, db)
    expect(403, app_lock_reset, child.id, k, db)
    expect(404, app_lock_reset, child.id, o, db)
    app_lock_reset(child.id, p, db)
    assert app_lock_state(child.id, k, db)["reset_at"].endswith("Z")

    chat_media.purge_media(child.id)
    assert not _os.path.exists(chat_media.media_dir(child.id))
    print("ALL CHAT MEDIA / APP LOCK CHECKS PASSED")


if __name__ == "__main__":
    main()
