"""Файл: «Дар бораи барнома» — маълумоти кӯтоҳи муаллиф барои экрани барнома.

Телефон онро як бор мегирад ва дар худ нигоҳ медорад; агар сервер дастнорас бошад, матни дохилии
барнома нишон дода мешавад. Ҳамин тавр муаллиф метавонад матнро бе версияи нави APK ислоҳ кунад.
"""

from fastapi import APIRouter

from app.core.config import settings

router = APIRouter(tags=["About"])


@router.get("/api/mobile/about")
def about():
    return {
        "status": "success",
        "developer": {
            "name": settings.DEVELOPER_NAME,
            "city": settings.DEVELOPER_CITY,
            "since": settings.DEVELOPER_SINCE,
        },
        "app": {"version": settings.APP_VERSION, "code": settings.APP_VERSION_CODE},
    }
