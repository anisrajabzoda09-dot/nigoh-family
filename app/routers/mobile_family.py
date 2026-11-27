"""Файл: history, дархости вақт, bonus, bedtime ва safe place-ҳои оила."""

import json
import re
from datetime import date, datetime, timedelta, timezone
from typing import List, Literal, Optional
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, HTTPException, Query, Request
from pydantic import BaseModel, Field, ValidationError, model_validator
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core import events as family_events
from app.core import gemini_ai, nigoh_ml, place_rules, web_filter
from app.core.i18n import request_lang
from app.core.mobile_auth import require_mobile_user
from app.core.security import check_rate_limit
from app.db.session import get_db
from app.models.app_rule import AppRule
from app.models.app_usage import AppUsageDaily
from app.models.chat import ChatMessage
from app.models.child import Child
from app.models.extension_request import AppExtensionRequest
from app.models.family_extras import LocationPoint, SafePlace, SafeRoute
from app.models.web_visit import MediaView, WebVisitDaily
from app.core import safe_routes

router = APIRouter(prefix="/api/mobile/v2/children/{child_id}", tags=["Mobile family"])

_TIME = r"^([01]\d|2[0-3]):[0-5]\d$"
_DUSHANBE = ZoneInfo("Asia/Dushanbe")
_LANGUAGE_NAMES = {"tg": "Tajik", "ru": "Russian", "en": "English"}
_STATUS_TERMS = (
    "куҷо", "кучо", "ҷой", "макон", "батар", "заряд", "охирин", "онлайн",
    "маълумот", "малумот", "ҳолат", "писар", "фарзанд", "вақти экран",
    "кадом барнома", "где", "послед", "информац", "состояни", "ребён", "ребен",
    "экран", "какие прилож", "where", "location", "battery", "last seen", "online",
    "child status", "screen time", "which apps",
)
_RULE_TERMS = (
    "банд кун", "маҳкам кун", "махкам кун", "кушо", "лимит гузор", "соат мон",
    "дақиқа мон", "заблокируй", "разблокируй", "ограничь", "поставь лимит",
    "закрой приложение", "block ", "unblock", "set limit", "limit to",
)


def _child(db: Session, user: dict, child_id: int) -> Child:
    """Маълумоти ёрирасони фарзанд-ро омода карда, ба caller бармегардонад."""

    query = db.query(Child).filter(Child.id == child_id)
    if user.get("role") == "parent":
        query = query.filter(Child.parent_id == user["id"])
    else:
        query = query.filter(Child.user_id == user["id"])
    child = query.first()
    if child is None:
        raise HTTPException(status_code=404, detail="Фарзанд барои ин ҳисоб ёфт нашуд")
    return child


def _parent_only(user: dict) -> None:
    """Маълумоти ёрирасони parent only-ро омода карда, ба caller бармегардонад."""

    if user.get("role") != "parent":
        raise HTTPException(status_code=403, detail="Танҳо волидайн ин амалро карда метавонад")


def _child_only(user: dict) -> None:
    """Маълумоти ёрирасони фарзанд only-ро омода карда, ба caller бармегардонад."""

    if user.get("role") != "child":
        raise HTTPException(status_code=403, detail="Танҳо телефони фарзанд ин амалро карда метавонад")


def _add_bonus(rule: AppRule, minutes: int) -> None:
    """Маълумоти ёрирасони add вақти иловагӣ-ро омода карда, ба caller бармегардонад."""

    today = date.today().isoformat()
    current = rule.bonus_minutes if rule.bonus_date == today else 0
    rule.bonus_minutes = min(720, (current or 0) + minutes)
    rule.bonus_date = today


class AiSchedule(BaseModel):
    """Ҷадвали пешниҳодшудаи AI, ки пеш аз намоиш дубора санҷида мешавад."""

    enabled: bool = True
    start: str = Field(pattern=_TIME)
    end: str = Field(pattern=_TIME)
    weekdays: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5], min_length=1, max_length=7)

    @model_validator(mode="after")
    def valid_days(self):
        if any(day < 1 or day > 7 for day in self.weekdays):
            raise ValueError("weekday must be 1..7")
        self.weekdays = sorted(set(self.weekdays))
        return self


class AiRuleAction(BaseModel):
    """Як тағйири пешниҳодшуда барои барномаи воқеан насбшуда."""

    package_name: str = Field(min_length=1, max_length=200)
    is_blocked: Optional[bool] = None
    daily_limit_minutes: Optional[int] = Field(default=None, ge=0, le=720)
    schedule: Optional[AiSchedule] = None
    reason: str = Field(default="", max_length=240)

    @model_validator(mode="after")
    def has_change(self):
        if self.is_blocked is None and self.daily_limit_minutes is None and self.schedule is None:
            raise ValueError("action must change at least one setting")
        return self


class AiRuleProposal(BaseModel):
    """Пешниҳоди сохтории AI; танҳо preview аст ва худкор татбиқ намешавад."""

    summary: str = Field(min_length=1, max_length=500)
    actions: list[AiRuleAction] = Field(default_factory=list, max_length=50)


class AiInstruction(BaseModel):
    instruction: str = Field(min_length=5, max_length=1000)


class AiHelpRequest(BaseModel):
    question: str = Field(min_length=3, max_length=800)


class AiCategoryAction(BaseModel):
    package_name: str = Field(min_length=1, max_length=200)
    category: Literal["games", "social", "education", "video", "other"]


class AiCategoriesApply(BaseModel):
    categories: list[AiCategoryAction] = Field(default_factory=list, max_length=100)


_AI_PROPOSAL_SCHEMA = {
    "type": "object",
    "properties": {
        "summary": {"type": "string"},
        "actions": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "package_name": {"type": "string"},
                    "is_blocked": {"type": "boolean"},
                    "daily_limit_minutes": {"type": "integer", "minimum": 0, "maximum": 720},
                    "schedule": {
                        "type": "object",
                        "properties": {
                            "enabled": {"type": "boolean"},
                            "start": {"type": "string"},
                            "end": {"type": "string"},
                            "weekdays": {"type": "array", "items": {"type": "integer"}},
                        },
                        "required": ["enabled", "start", "end", "weekdays"],
                    },
                    "reason": {"type": "string"},
                },
                "required": ["package_name", "reason"],
            },
        },
    },
    "required": ["summary", "actions"],
}


def _ai_call(prompt: str, schema: dict) -> dict:
    try:
        return gemini_ai.generate_json(prompt, schema)
    except gemini_ai.GeminiUnavailable as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc


def _reply_language(request: Request) -> tuple[str, str]:
    lang = request_lang(request.headers)
    return lang, _LANGUAGE_NAMES[lang]


def _rule_proposal(db: Session, child: Child, instruction: str, language: str) -> AiRuleProposal:
    """Фармони волидайнро ба preview-и санҷидашудаи қоида табдил медиҳад."""

    apps = db.query(AppRule).filter(AppRule.child_id == child.id, AppRule.is_installed == 1).all()
    if not apps:
        raise HTTPException(status_code=400, detail="Рӯйхати барномаҳо ҳоло холӣ аст")
    catalog = [
        {
            "package_name": app.package_name,
            "app_name": app.app_name,
            "category": app.category or "unknown",
            "blocked": bool(app.is_blocked),
            "limit_minutes": app.daily_limit_minutes or 0,
        }
        for app in apps
    ]
    prompt = (
        "You are NIGOH Family's parental-control rule planner. Return JSON only in the requested schema. "
        "Never add packages outside the catalog. Do not block dialer, phone, SMS, settings, system UI, "
        "or this parental-control app. Use 0 for no daily limit. "
        f"Write the summary and reasons in {language}. "
        f"Child age: {child.age}. Parent instruction: {instruction.strip()}\n"
        f"Installed app catalog: {json.dumps(catalog, ensure_ascii=False)}"
    )
    raw = _ai_call(prompt, _AI_PROPOSAL_SCHEMA)
    try:
        proposal = AiRuleProposal.model_validate(raw)
    except ValidationError as exc:
        raise HTTPException(status_code=502, detail="AI пешниҳоди нодуруст баргардонд") from exc
    by_package = {app.package_name: app for app in apps}
    protected_tokens = ("dialer", "telecom", "phone", "messaging", "settings", "systemui", "nigoh")
    safe_actions = []
    for action in proposal.actions:
        if action.package_name not in by_package:
            continue
        if action.is_blocked and any(token in action.package_name.lower() for token in protected_tokens):
            action.is_blocked = False
        safe_actions.append(action)
    proposal.actions = safe_actions
    return proposal


def _agent_facts(db: Session, child: Child) -> dict:
    """Маълумоти зиндаи кӯдакро бе фиристодан ба Gemini ҷамъ мекунад."""

    now = datetime.now(timezone.utc)
    updated_at = child.location_updated_at
    if updated_at is not None and updated_at.tzinfo is None:
        updated_at = updated_at.replace(tzinfo=timezone.utc)
    online = bool(child.is_online and updated_at and now - updated_at <= timedelta(minutes=15))
    apps = db.query(AppRule).filter(
        AppRule.child_id == child.id,
        AppRule.is_installed == 1,
    ).order_by(AppRule.app_name.asc()).all()
    usage_rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id,
        AppUsageDaily.usage_date == date.today(),
    ).all()
    usage_by_package = {row.package_name: max(0, row.minutes or 0) for row in usage_rows}
    names = {app.package_name: app.app_name for app in apps}
    top_apps = [
        {"name": names.get(package, "App"), "minutes": minutes}
        for package, minutes in sorted(usage_by_package.items(), key=lambda item: item[1], reverse=True)
        if minutes > 0
    ][:5]
    current_place = None
    if child.current_place_id:
        place = db.query(SafePlace).filter(
            SafePlace.id == child.current_place_id,
            SafePlace.child_id == child.id,
        ).first()
        current_place = place.name if place else None
    try:
        protection = json.loads(child.protection_json) if child.protection_json else {}
    except (TypeError, ValueError):
        protection = {}
    critical = ("usage", "overlay", "accessibility", "location", "notifications")
    history_rows = db.query(AppUsageDaily.usage_date, AppUsageDaily.minutes).filter(
        AppUsageDaily.child_id == child.id,
        AppUsageDaily.usage_date >= date.today() - timedelta(days=15),
    ).all()
    insight = nigoh_ml.usage_insight(nigoh_ml.family_daily_totals(history_rows), date.today())
    risky = nigoh_ml.risky_apps(
        [(app.package_name, app.app_name, usage_by_package.get(app.package_name, 0)) for app in apps],
        db,
    )
    return {
        "child_name": child.name,
        "device_name": child.device_name,
        "online": online,
        "battery_level": child.battery_level if updated_at else None,
        "last_seen_at": updated_at.isoformat() if updated_at else None,
        "location": {
            "address": child.address or None,
            "latitude": child.latitude,
            "longitude": child.longitude,
            "current_place": current_place,
        } if updated_at else None,
        "screen_time_minutes_today": sum(usage_by_package.values()),
        "top_apps_today": top_apps,
        "installed_apps": [app.app_name for app in apps],
        "blocked_apps": [app.app_name for app in apps if app.is_blocked],
        "protection_missing": [key for key in critical if not protection.get(key, False)],
        "ml": {**insight, "fun_apps": risky},
    }


_ML_LEVEL = {
    "unusual_high": ("хеле зиёдтар аз одат", "намного больше обычного", "much more than usual"),
    "above_usual": ("зиёдтар аз одат", "больше обычного", "more than usual"),
    "below_usual": ("камтар аз одат", "меньше обычного", "less than usual"),
    "normal": ("мисли одат", "как обычно", "as usual"),
}
_ML_CATEGORY = {
    "games": ("бозӣ", "игра", "game"),
    "video": ("видео", "видео", "video"),
    "social": ("шабака", "соцсеть", "social"),
}


def _ml_lines(facts: dict, lang: str) -> list[str]:
    """Хулосаи модели ML-и NIGOH-ро (дар худи сервер ҳисобшуда) ба сатрҳо табдил медиҳад."""

    ml = facts.get("ml") or {}
    if not ml:
        return []
    i = {"tg": 0, "ru": 1, "en": 2}.get(lang, 0)
    level = _ML_LEVEL.get(ml.get("level", "normal"), _ML_LEVEL["normal"])[i]
    typical, forecast, trend = ml.get("typical", 0), ml.get("forecast_today", 0), ml.get("trend_per_day", 0)
    fun = ", ".join(
        f"{item['name']} ({_ML_CATEGORY.get(item['category'], ('', '', ''))[i]}, {item['minutes']} min)"
        for item in ml.get("fun_apps", [])[:3]
    )
    arrow = "↑" if trend > 3 else ("↓" if trend < -3 else "→")
    if ml.get("days_learned", 0) < 3:
        note = ("Модели NIGOH ҳоло меомӯзад (камтар аз 3 рӯз маълумот).",
                "Модель NIGOH ещё учится (меньше 3 дней данных).",
                "NIGOH's model is still learning (under 3 days of data).")[i]
        return [f"• NIGOH ML: {note}"]
    text = (
        f"• NIGOH ML: имрӯз {level} (одатан ~{typical} дақ), пешгӯӣ то шаб ~{forecast} дақ, тамоюли ҳафта {arrow}.",
        f"• NIGOH ML: сегодня {level} (обычно ~{typical} мин), прогноз на день ~{forecast} мин, тренд недели {arrow}.",
        f"• NIGOH ML: today is {level} (usually ~{typical} min), forecast ~{forecast} min, weekly trend {arrow}.",
    )[i]
    lines = [text]
    if fun:
        lines.append(("• Барномаҳои фароғатии имрӯз: ", "• Развлечения сегодня: ", "• Entertainment today: ")[i] + fun + ".")
    return lines


def _agent_status_answer(facts: dict, lang: str) -> str:
    """Маълумоти агентро бо забони интихобшуда ва шакли хонданбоб месозад."""

    name = facts["child_name"]
    updated_at = facts["last_seen_at"]
    seen = datetime.fromisoformat(updated_at).astimezone(_DUSHANBE).strftime("%d.%m.%Y %H:%M") if updated_at else None
    location = facts["location"] or {}
    location_text = location.get("current_place") or location.get("address")
    if (
        not location_text
        and location.get("latitude") is not None
        and location.get("longitude") is not None
    ):
        location_text = f"{location['latitude']:.5f}, {location['longitude']:.5f}"
    battery = facts["battery_level"]
    total = facts["screen_time_minutes_today"]
    hours, minutes = divmod(total, 60)
    usage = f"{hours}:{minutes:02d}"
    top = ", ".join(f"{item['name']} ({item['minutes']} min)" for item in facts["top_apps_today"][:3])
    blocked = ", ".join(facts["blocked_apps"][:6])
    installed = len(facts["installed_apps"])
    missing = len(facts["protection_missing"])
    if lang == "ru":
        lines = [f"Состояние {name}:"]
        lines.append(f"• Последнее место: {location_text or 'ещё не получено'}.")
        lines.append(f"• Последняя связь: {seen or 'ещё не было'} — {'онлайн' if facts['online'] else 'не в сети'}.")
        lines.append(f"• Батарея: {f'{battery}%' if battery is not None else 'нет данных'}.")
        lines.append(f"• Экран сегодня: {usage}. Приложений: {installed}, заблокировано: {len(facts['blocked_apps'])}.")
        if top:
            lines.append(f"• Больше всего использовались: {top}.")
        if blocked:
            lines.append(f"• Заблокированы: {blocked}.")
        lines.append("• Защита активна полностью." if missing == 0 else f"• Требуют внимания настройки защиты: {missing}.")
        lines.extend(_ml_lines(facts, "ru"))
        return "\n".join(lines)
    if lang == "en":
        lines = [f"{name}'s current status:"]
        lines.append(f"• Last location: {location_text or 'not received yet'}.")
        lines.append(f"• Last contact: {seen or 'not available'} — {'online' if facts['online'] else 'offline'}.")
        lines.append(f"• Battery: {f'{battery}%' if battery is not None else 'no data'}.")
        lines.append(f"• Screen time today: {usage}. Apps: {installed}, blocked: {len(facts['blocked_apps'])}.")
        if top:
            lines.append(f"• Most used: {top}.")
        if blocked:
            lines.append(f"• Blocked: {blocked}.")
        lines.append("• Protection is fully active." if missing == 0 else f"• Protection settings needing attention: {missing}.")
        lines.extend(_ml_lines(facts, "en"))
        return "\n".join(lines)
    lines = [f"Ҳолати ҳозираи {name}:"]
    lines.append(f"• Макони охирин: {location_text or 'ҳоло гирифта нашудааст'}.")
    lines.append(f"• Алоқаи охирин: {seen or 'ҳоло нест'} — {'онлайн' if facts['online'] else 'офлайн'}.")
    lines.append(f"• Батарея: {f'{battery}%' if battery is not None else 'маълумот нест'}.")
    lines.append(f"• Вақти экран имрӯз: {usage}. Барномаҳо: {installed}, баста: {len(facts['blocked_apps'])}.")
    if top:
        lines.append(f"• Бештар истифода шуд: {top}.")
    if blocked:
        lines.append(f"• Барномаҳои баста: {blocked}.")
    lines.append("• Муҳофизат пурра фаъол аст." if missing == 0 else f"• Танзимоти муҳофизати диққатталаб: {missing}.")
    lines.extend(_ml_lines(facts, "tg"))
    return "\n".join(lines)


def _contains_any(text: str, terms: tuple[str, ...]) -> bool:
    value = text.casefold()
    return any(term in value for term in terms)


@router.post("/ai/rules/preview")
def preview_ai_rules(child_id: int, payload: AiInstruction, request: Request, db: Session = Depends(get_db)):
    """Аз забони оддӣ preview-и қоида месозад; ягон тағйиротро татбиқ намекунад."""

    check_rate_limit(request, "gemini_rules", max_requests=12, window_seconds=3600)
    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    _, language = _reply_language(request)
    proposal = _rule_proposal(db, child, payload.instruction, language)
    return {"status": "success", "proposal": proposal.model_dump(), "applied": False}


@router.post("/ai/agent")
def ai_agent(child_id: int, payload: AiHelpRequest, request: Request, db: Session = Depends(get_db)):
    """Агенти ягона: ҳолати зинда, ҷавоби ёрӣ ва preview-и фармонҳои барнома."""

    check_rate_limit(request, "gemini_agent", max_requests=30, window_seconds=3600)
    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    lang, language = _reply_language(request)
    question = payload.question.strip()
    wants_status = _contains_any(question, _STATUS_TERMS)
    wants_rules = _contains_any(question, _RULE_TERMS)
    answer_parts = []
    actions = []
    facts = {}
    if wants_status:
        facts = _agent_facts(db, child)
        answer_parts.append(_agent_status_answer(facts, lang))
    if wants_rules:
        proposal = _rule_proposal(db, child, question, language)
        answer_parts.append(proposal.summary)
        actions = [action.model_dump() for action in proposal.actions]
    sources = []
    if not answer_parts:
        # Савол дар бораи дунё: ҷустуҷӯи Google бо манбаъҳо. Маълумоти фарзанд фиристода намешавад.
        try:
            answer, sources = gemini_ai.search_answer(question, language)
            answer_parts.append(answer[:2400])
        except gemini_ai.GeminiUnavailable:
            sources = []
    if not answer_parts:
        schema = {"type": "object", "properties": {"answer": {"type": "string"}}, "required": ["answer"]}
        raw = _ai_call(
            f"Answer in {language} as NIGOH AI by Munis. Explain parental-control settings, safe places, "
            "screen-time limits, web filter, permissions, location freshness, and battery alerts. "
            "Never claim you changed a setting and never invent child data. Question: " + question,
            schema,
        )
        answer = str(raw.get("answer", "")).strip()[:1600]
        if not answer:
            raise HTTPException(status_code=502, detail="AI ҷавоби дуруст барнагардонд")
        answer_parts.append(answer)
    return {
        "status": "success",
        "answer": "\n\n".join(part for part in answer_parts if part)[:3000],
        "actions": actions,
        "facts": facts,
        "sources": sources,
        "assistant": "NIGOH AI by Munis",
        "requires_confirmation": bool(actions),
    }


@router.post("/ai/weekly-summary")
def ai_weekly_summary(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Аз омори ҷамъшудаи 7 рӯз хулосаи кӯтоҳ месозад, бе ном ва макони фарзанд."""

    check_rate_limit(request, "gemini_summary", max_requests=12, window_seconds=3600)
    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    _, language = _reply_language(request)
    start = date.today() - timedelta(days=6)
    rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id, AppUsageDaily.usage_date >= start
    ).all()
    names = dict(db.query(AppRule.package_name, AppRule.app_name).filter(AppRule.child_id == child.id).all())
    data = [
        {"date": row.usage_date.isoformat(), "app": names.get(row.package_name, "App"), "minutes": row.minutes or 0}
        for row in rows if (row.minutes or 0) > 0
    ]
    schema = {
        "type": "object",
        "properties": {
            "summary": {"type": "string"},
            "tips": {"type": "array", "items": {"type": "string"}},
        },
        "required": ["summary", "tips"],
    }
    raw = _ai_call(
        f"Summarize this 7-day child screen-time aggregate in {language}. Be supportive, not diagnostic; "
        "give at most 3 concrete tips. No names or assumptions. Data: " + json.dumps(data, ensure_ascii=False),
        schema,
    )
    summary = str(raw.get("summary", "")).strip()[:1200]
    tips = [str(item).strip()[:300] for item in raw.get("tips", []) if str(item).strip()][:3]
    if not summary:
        raise HTTPException(status_code=502, detail="AI хулосаи дуруст барнагардонд")
    return {"status": "success", "summary": summary, "tips": tips}


@router.post("/ai/help")
def ai_help(child_id: int, payload: AiHelpRequest, request: Request, db: Session = Depends(get_db)):
    """Ёвари кӯтоҳи NIGOH бе фиристодани маълумоти шахсии фарзанд."""

    check_rate_limit(request, "gemini_help", max_requests=20, window_seconds=3600)
    user = require_mobile_user(request, db)
    _parent_only(user)
    _child(db, user, child_id)
    _, language = _reply_language(request)
    schema = {"type": "object", "properties": {"answer": {"type": "string"}}, "required": ["answer"]}
    raw = _ai_call(
        f"Answer in {language} as NIGOH Family help. Explain only parental-control settings, safe places, "
        "screen-time limits, web filter, and permissions. Never claim you changed settings. Question: "
        + payload.question.strip(),
        schema,
    )
    answer = str(raw.get("answer", "")).strip()[:1600]
    if not answer:
        raise HTTPException(status_code=502, detail="AI ҷавоби дуруст барнагардонд")
    return {"status": "success", "answer": answer}


@router.post("/ai/categories/preview")
def preview_ai_categories(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Категорияҳои барномаҳоро пешниҳод мекунад, вале то тасдиқ база тағйир намеёбад."""

    check_rate_limit(request, "gemini_categories", max_requests=8, window_seconds=3600)
    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    apps = db.query(AppRule).filter(
        AppRule.child_id == child.id,
        AppRule.is_installed == 1,
    ).order_by(AppRule.app_name.asc()).limit(100).all()
    catalog = [{"package_name": app.package_name, "app_name": app.app_name} for app in apps]
    schema = {
        "type": "object",
        "properties": {
            "categories": {
                "type": "array",
                "items": {
                    "type": "object",
                    "properties": {
                        "package_name": {"type": "string"},
                        "category": {
                            "type": "string",
                            "enum": ["games", "social", "education", "video", "other"],
                        },
                    },
                    "required": ["package_name", "category"],
                },
            },
        },
        "required": ["categories"],
    }
    raw = _ai_call(
        "Classify every installed Android app into exactly one category: games, social, education, "
        "video, or other. Return JSON only. Catalog: " + json.dumps(catalog, ensure_ascii=False),
        schema,
    )
    installed = {app.package_name for app in apps}
    clean = []
    for item in raw.get("categories", [])[:100]:
        try:
            value = AiCategoryAction.model_validate(item)
        except ValidationError:
            continue
        if value.package_name in installed:
            clean.append(value.model_dump())
    return {"status": "success", "categories": clean, "applied": False}


@router.post("/ai/categories/apply")
def apply_ai_categories(
    child_id: int,
    payload: AiCategoriesApply,
    request: Request,
    db: Session = Depends(get_db),
):
    """Танҳо категорияҳои аз ҷониби волидайн тасдиқшударо нигоҳ медорад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    by_package = {
        app.package_name: app
        for app in db.query(AppRule).filter(
            AppRule.child_id == child.id,
            AppRule.is_installed == 1,
        ).all()
    }
    updated = 0
    for item in payload.categories:
        app = by_package.get(item.package_name)
        if app is None:
            continue
        app.category = item.category
        updated += 1
    db.commit()
    return {"status": "success", "updated": updated}


# ---------- Location history ----------

@router.get("/locations")
def location_history(
    child_id: int,
    request: Request,
    db: Session = Depends(get_db),
    hours: int = Query(default=24, ge=1, le=168),
):
    """Дархости `GET /locations`-ро барои location таърих коркард мекунад."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    since = datetime.now(timezone.utc) - timedelta(hours=hours)
    rows = db.query(LocationPoint).filter(
        LocationPoint.child_id == child.id,
        LocationPoint.created_at >= since.replace(tzinfo=None),
    ).order_by(LocationPoint.id.asc()).limit(1000).all()
    return {"status": "success", "points": [r.to_dict() for r in rows]}


# ---------- Screen time history ----------

@router.get("/usage")
def usage_history(
    child_id: int,
    request: Request,
    db: Session = Depends(get_db),
    days: int = Query(default=7, ge=1, le=31),
):
    """Дархости `GET /usage`-ро барои истифода таърих коркард мекунад."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    start = date.today() - timedelta(days=days - 1)
    names = dict(db.query(AppRule.package_name, AppRule.app_name).filter(AppRule.child_id == child.id).all())
    rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id,
        AppUsageDaily.usage_date >= start,
    ).all()
    per_day: dict = {}
    for row in rows:
        per_day.setdefault(row.usage_date, []).append(row)
    result = []
    for offset in range(days):
        day = start + timedelta(days=offset)
        items = sorted(per_day.get(day, []), key=lambda r: r.minutes or 0, reverse=True)
        result.append({
            "date": day.isoformat(),
            "minutes": sum(r.minutes or 0 for r in items),
            "top": [
                {"package_name": r.package_name, "app_name": names.get(r.package_name, r.package_name), "minutes": r.minutes or 0}
                for r in items[:5] if (r.minutes or 0) > 0
            ],
        })
    return {"status": "success", "days": result}


# ---------- Per-app details & browser sites ----------

_DOMAIN_RE = re.compile(r"^(?=.{3,253}$)(?!-)[a-z0-9-]{1,63}(?<!-)(\.(?!-)[a-z0-9-]{1,63}(?<!-))+$")
BROWSER_PACKAGES = {
    "com.android.chrome", "com.chrome.beta", "com.sec.android.app.sbrowser",
    "org.mozilla.firefox", "org.mozilla.focus", "com.opera.browser", "com.opera.mini.native",
    "com.microsoft.emmx", "com.yandex.browser", "ru.yandex.searchplugin", "com.brave.browser",
    "com.mi.globalbrowser", "com.google.android.googlequicksearchbox", "com.UCMobile.intl",
    "com.duckduckgo.mobile.android", "com.vivaldi.browser", "com.kiwibrowser.browser",
}


def _clean_domain(raw: str) -> Optional[str]:
    """Доменро ба шакли кӯтоҳ (бе www., бе порт) меорад; суроғаи нодурустро рад мекунад."""

    value = (raw or "").strip().lower().rstrip(".")
    if value.startswith("www."):
        value = value[4:]
    value = value.split(":", 1)[0]
    return value if _DOMAIN_RE.match(value) else None


class WebVisitItem(BaseModel):
    """Як домен, ки фарзанд дар браузер кушодааст."""

    package_name: str = Field(..., min_length=1, max_length=255)
    domain: str = Field(..., min_length=3, max_length=253)
    visits: int = Field(default=1, ge=1, le=10_000)
    last_visit_at: datetime


class WebVisitBatch(BaseModel):
    """Бастаи сайтҳо аз телефони фарзанд."""

    visits: List[WebVisitItem] = Field(default_factory=list, max_length=500)


HISTORY_DAYS = 3


def purge_old_history(db: Session, child_id: Optional[int] = None) -> int:
    """Таърихи сайтҳо ва видеоҳои кӯҳнатар аз 3 рӯзро нест мекунад, то сервер пур нашавад."""

    cutoff_day = date.today() - timedelta(days=HISTORY_DAYS - 1)
    cutoff_time = datetime.now(timezone.utc).replace(tzinfo=None) - timedelta(days=HISTORY_DAYS)
    web = db.query(WebVisitDaily).filter(WebVisitDaily.visit_date < cutoff_day)
    media = db.query(MediaView).filter(MediaView.viewed_at < cutoff_time)
    if child_id is not None:
        web = web.filter(WebVisitDaily.child_id == child_id)
        media = media.filter(MediaView.child_id == child_id)
    removed = web.delete(synchronize_session=False) + media.delete(synchronize_session=False)
    return removed


class MediaViewItem(BaseModel):
    """Як видео ё рилс аз YouTube-и фарзанд."""

    package_name: str = Field(..., min_length=1, max_length=255)
    title: str = Field(..., min_length=2, max_length=200)
    kind: Literal["video", "short"] = "video"
    viewed_at: datetime


class MediaViewBatch(BaseModel):
    """Бастаи видеоҳо аз телефони фарзанд."""

    views: List[MediaViewItem] = Field(default_factory=list, max_length=300)


@router.post("/media-views")
def report_media_views(child_id: int, payload: MediaViewBatch, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /media-views`: видеоҳо ва рилсҳои тамошокардаи фарзанд (3 рӯз нигоҳ дошта мешаванд)."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    cutoff = datetime.now(timezone.utc).replace(tzinfo=None) - timedelta(days=HISTORY_DAYS)
    saved = 0
    for item in payload.views:
        stamp = item.viewed_at
        stamp = (stamp.astimezone(timezone.utc) if stamp.tzinfo else stamp).replace(tzinfo=None, microsecond=0)
        if stamp < cutoff:
            continue
        title = " ".join(item.title.split())[:200]
        exists = db.query(MediaView.id).filter(
            MediaView.child_id == child.id,
            MediaView.package_name == item.package_name,
            MediaView.title == title,
            MediaView.viewed_at == stamp,
        ).first()
        if exists:
            continue
        db.add(MediaView(child_id=child.id, package_name=item.package_name, title=title,
                         kind=item.kind, viewed_at=stamp))
        saved += 1
    purge_old_history(db, child.id)
    db.commit()
    return {"status": "success", "saved": saved}


@router.post("/web-visits")
def report_web_visits(child_id: int, payload: WebVisitBatch, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /web-visits`: телефони фарзанд сайтҳои кушодаро (танҳо домен) мефиристад."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    saved = 0
    for item in payload.visits:
        domain = _clean_domain(item.domain)
        if domain is None:
            continue
        stamp = item.last_visit_at
        stamp = (stamp.astimezone(timezone.utc) if stamp.tzinfo else stamp).replace(tzinfo=None)
        day = stamp.replace(tzinfo=timezone.utc).astimezone(_DUSHANBE).date()
        row = db.query(WebVisitDaily).filter(
            WebVisitDaily.child_id == child.id,
            WebVisitDaily.package_name == item.package_name,
            WebVisitDaily.domain == domain,
            WebVisitDaily.visit_date == day,
        ).first()
        if row is None:
            row = WebVisitDaily(child_id=child.id, package_name=item.package_name, domain=domain,
                                visit_date=day, visits=0)
            db.add(row)
            db.flush()
        row.visits = min(1_000_000, (row.visits or 0) + item.visits)
        if row.last_visit_at is None or stamp > row.last_visit_at:
            row.last_visit_at = stamp
        saved += 1
    purge_old_history(db, child.id)
    db.commit()
    return {"status": "success", "saved": saved}


@router.get("/apps/{package_name}/info")
def app_info(
    child_id: int,
    package_name: str,
    request: Request,
    db: Session = Depends(get_db),
    days: int = Query(default=7, ge=1, le=31),
):
    """Дархости `GET /apps/{package}/info`: ҳама маълумот дар бораи як барнома барои волидайн."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    rule = db.query(AppRule).filter(AppRule.child_id == child.id, AppRule.package_name == package_name).first()
    if rule is None:
        raise HTTPException(status_code=404, detail="Барнома ёфт нашуд")
    today = date.today()
    start = today - timedelta(days=days - 1)
    usage_rows = db.query(AppUsageDaily).filter(
        AppUsageDaily.child_id == child.id,
        AppUsageDaily.package_name == package_name,
        AppUsageDaily.usage_date >= start,
    ).all()
    by_day = {row.usage_date: row for row in usage_rows}

    def minutes_on(day: date) -> int:
        row = by_day.get(day)
        return (row.minutes or 0) if row else 0

    series = [
        {"date": (start + timedelta(days=i)).isoformat(), "minutes": minutes_on(start + timedelta(days=i))}
        for i in range(days)
    ]
    last_used = max((row.last_used_at for row in usage_rows if row.last_used_at), default=None)
    total = sum(item["minutes"] for item in series)
    active_days = sum(1 for item in series if item["minutes"] > 0)

    site_rows = db.query(
        WebVisitDaily.domain,
        func.sum(WebVisitDaily.visits),
        func.max(WebVisitDaily.last_visit_at),
    ).filter(
        WebVisitDaily.child_id == child.id,
        WebVisitDaily.package_name == package_name,
        WebVisitDaily.visit_date >= today - timedelta(days=HISTORY_DAYS - 1),
    ).group_by(WebVisitDaily.domain).all()
    sites = sorted(
        ({"domain": domain, "visits": int(count or 0), "last_visit_at": last.isoformat() if last else None}
         for domain, count, last in site_rows),
        key=lambda item: (item["last_visit_at"] or "", item["visits"]),
        reverse=True,
    )[:60]
    videos = [
        row.to_dict() for row in db.query(MediaView).filter(
            MediaView.child_id == child.id,
            MediaView.package_name == package_name,
            MediaView.viewed_at >= datetime.now(timezone.utc).replace(tzinfo=None) - timedelta(days=HISTORY_DAYS),
        ).order_by(MediaView.viewed_at.desc()).limit(100).all()
    ]
    today_sites = db.query(func.count(WebVisitDaily.id)).filter(
        WebVisitDaily.child_id == child.id,
        WebVisitDaily.package_name == package_name,
        WebVisitDaily.visit_date == today,
    ).scalar() or 0
    schedule = None
    if rule.schedule_json:
        try:
            schedule = json.loads(rule.schedule_json)
        except (TypeError, json.JSONDecodeError):
            schedule = None
    today_iso = today.isoformat()
    return {
        "status": "success",
        "app": {
            "package_name": rule.package_name,
            "app_name": rule.app_name,
            "app_icon": rule.app_icon,
            "category": rule.category,
            "is_blocked": bool(rule.is_blocked),
            "is_installed": bool(rule.is_installed),
            "daily_limit_minutes": rule.daily_limit_minutes or 0,
            "always_allowed": bool(rule.always_allowed),
            "bonus_minutes_today": (rule.bonus_minutes or 0) if rule.bonus_date == today_iso else 0,
            "schedule": schedule,
            "first_seen_at": rule.first_seen_at.isoformat() if rule.first_seen_at else None,
            "installed_at": rule.installed_at.isoformat() if rule.installed_at else None,
            "last_synced_at": rule.last_synced_at.isoformat() if rule.last_synced_at else None,
        },
        "usage": {
            "today": minutes_on(today),
            "yesterday": minutes_on(today - timedelta(days=1)),
            "total": total,
            "average": round(total / days) if days else 0,
            "active_days": active_days,
            "last_used_at": last_used.isoformat() if last_used else None,
            "days": series,
        },
        "is_browser": package_name in BROWSER_PACKAGES or bool(sites),
        "sites": sites,
        "sites_today": int(today_sites),
        "videos": videos,
        "history_days": HISTORY_DAYS,
    }


# ---------- Extra-time requests ----------

class TimeRequestCreate(BaseModel):
    """Маълумоти `TimeRequestCreate`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    package_name: str = Field(..., min_length=1, max_length=255)
    minutes: int = Field(default=15, ge=5, le=120)
    reason: Optional[str] = Field(default=None, max_length=300)


class TimeRequestDecision(BaseModel):
    """Маълумоти `TimeRequestDecision`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    approve: bool
    minutes: Optional[int] = Field(default=None, ge=5, le=240)


def _request_payload(db: Session, row: AppExtensionRequest) -> dict:
    """Маълумоти ёрирасони дархост payload-ро омода карда, ба caller бармегардонад."""

    rule = db.query(AppRule).filter(AppRule.child_id == row.child_id, AppRule.package_name == row.package_name).first()
    return {**row.to_dict(), "app_name": rule.app_name if rule else row.package_name}


@router.post("/requests")
def create_time_request(child_id: int, payload: TimeRequestCreate, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /requests`-ро барои create вақт дархост коркард мекунад; тағйиротро дар пойгоҳи додаҳо сабт мекунад ва notification мефиристад."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    pending = db.query(AppExtensionRequest).filter(
        AppExtensionRequest.child_id == child.id,
        AppExtensionRequest.package_name == payload.package_name,
        AppExtensionRequest.status == "pending",
    ).first()
    if pending:
        raise HTTPException(status_code=409, detail="Дархост аллакай фиристода шудааст. Ҷавоби волидайнро интизор шавед")
    row = AppExtensionRequest(
        child_id=child.id,
        package_name=payload.package_name,
        requested_minutes=payload.minutes,
        reason=(payload.reason or "").strip() or None,
        status="pending",
    )
    db.add(row)
    rule = db.query(AppRule).filter(AppRule.child_id == child.id, AppRule.package_name == payload.package_name).first()
    app_name = rule.app_name if rule else payload.package_name
    family_events.emit(db, child, "parent", "time_request", f"{child.name}: +{payload.minutes} дақ барои {app_name}",
                       row.reason or "Фарзанд вақти иловагӣ мепурсад.",
                       {"package_name": payload.package_name, "app_name": app_name,
                        "minutes": payload.minutes, "reason": row.reason})
    db.commit()
    db.refresh(row)
    return {"status": "success", "request": _request_payload(db, row)}


@router.get("/requests")
def list_time_requests(
    child_id: int,
    request: Request,
    db: Session = Depends(get_db),
    status: str = Query(default="all", pattern="^(all|pending)$"),
):
    """Дархости `GET /requests`-ро барои list вақт дархостҳо коркард мекунад."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    query = db.query(AppExtensionRequest).filter(AppExtensionRequest.child_id == child.id)
    if status == "pending":
        query = query.filter(AppExtensionRequest.status == "pending")
    rows = query.order_by(AppExtensionRequest.id.desc()).limit(50).all()
    return {"status": "success", "requests": [_request_payload(db, r) for r in rows]}


@router.post("/requests/{request_id}/decision")
def decide_time_request(
    child_id: int,
    request_id: int,
    payload: TimeRequestDecision,
    request: Request,
    db: Session = Depends(get_db),
):
    """Дархости `POST /requests/{request_id}/decision`-ро барои decide вақт дархост коркард мекунад; тағйиротро дар пойгоҳи додаҳо сабт мекунад ва notification мефиристад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    row = db.query(AppExtensionRequest).filter(
        AppExtensionRequest.id == request_id,
        AppExtensionRequest.child_id == child.id,
    ).first()
    if row is None:
        raise HTTPException(status_code=404, detail="Дархост ёфт нашуд")
    if row.status != "pending":
        raise HTTPException(status_code=409, detail="Ба ин дархост аллакай ҷавоб дода шудааст")
    row.status = "approved" if payload.approve else "denied"
    row.processed_at = datetime.now(timezone.utc)
    row.processed_by = user["id"]
    if payload.approve:
        rule = db.query(AppRule).filter(AppRule.child_id == child.id, AppRule.package_name == row.package_name).first()
        if rule is None:
            raise HTTPException(status_code=404, detail="Барнома ёфт нашуд")
        _add_bonus(rule, payload.minutes or row.requested_minutes)
    rule_name = _request_payload(db, row)["app_name"]
    family_events.emit(
        db, child, "child", "time_decision",
        "Иҷозат дода шуд" if payload.approve else "Дархост рад шуд",
        f"{rule_name}: +{payload.minutes or row.requested_minutes} дақ" if payload.approve else rule_name,
        {"approved": payload.approve, "app_name": rule_name,
         "minutes": (payload.minutes or row.requested_minutes) if payload.approve else 0},
    )
    db.commit()
    return {"status": "success", "request": _request_payload(db, row)}


# ---------- Bonus time ----------

class BonusRequest(BaseModel):
    """Маълумоти `BonusRequest`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    minutes: int = Field(..., ge=5, le=240)


@router.post("/apps/{package_name}/bonus")
def give_bonus(child_id: int, package_name: str, payload: BonusRequest, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /apps/{package_name}/bonus`-ро барои give вақти иловагӣ коркард мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    rule = db.query(AppRule).filter(AppRule.child_id == child.id, AppRule.package_name == package_name).first()
    if rule is None:
        raise HTTPException(status_code=404, detail="Барнома ёфт нашуд")
    _add_bonus(rule, payload.minutes)
    db.commit()
    return {"status": "success", "bonus_minutes_today": rule.bonus_minutes}


# ---------- Bedtime ----------

class Bedtime(BaseModel):
    """Маълумоти `Bedtime`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    enabled: bool = False
    start: str = Field(default="21:30", pattern=_TIME)
    end: str = Field(default="07:00", pattern=_TIME)


class StudyMode(BaseModel):
    """Маълумоти `StudyMode`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    enabled: bool = False
    start: str = Field(default="08:00", pattern=_TIME)
    end: str = Field(default="13:00", pattern=_TIME)
    weekdays: list = Field(default_factory=lambda: [1, 2, 3, 4, 5, 6])


class WebFilterSettings(BaseModel):
    """Танзими филтри сайтҳо: сатҳи синну сол ва сайтҳое, ки волидайн дастӣ бастанд."""

    level: Literal["off", "kids", "teen"] = "off"
    blocked: List[str] = Field(default_factory=list, max_length=200)


class ChildSettings(BaseModel):
    """Маълумоти `ChildSettings`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    bedtime: Optional[Bedtime] = None
    study: Optional[StudyMode] = None
    web_filter: Optional[WebFilterSettings] = None


@router.put("/settings")
def update_child_settings(child_id: int, payload: ChildSettings, request: Request, db: Session = Depends(get_db)):
    """Дархости `PUT /settings`-ро барои update фарзанд танзимот коркард мекунад; тағйиротро дар пойгоҳи додаҳо сабт мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    if payload.study is not None:
        days = sorted({int(d) for d in payload.study.weekdays if 1 <= int(d) <= 7})
        payload.study.weekdays = days
        child.study_json = payload.study.model_dump_json()
    if payload.bedtime is not None:
        child.bedtime_json = payload.bedtime.model_dump_json()
    if payload.web_filter is not None:
        web_filter.save(child, payload.web_filter.level, payload.web_filter.blocked)
    db.commit()
    return {
        "status": "success",
        "bedtime": json.loads(child.bedtime_json) if child.bedtime_json else None,
        "study": json.loads(child.study_json) if child.study_json else None,
        "web_filter": web_filter.payload(child),
    }


class WebFilterState(BaseModel):
    """Ҳолати филтри сайтҳо, ки телефони фарзанд хабар медиҳад."""

    state: Literal["active", "off", "needs_permission", "unsupported"]


@router.post("/web-filter/state")
def report_web_filter_state(child_id: int, payload: WebFilterState, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /web-filter/state`: телефони фарзанд мегӯяд, ки филтр фаъол аст ё не."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    web_filter.report_state(db, child, payload.state)
    db.commit()
    return {"status": "success", "web_filter": web_filter.payload(child)}


class ProtectionState(BaseModel):
    """Ҳолати иҷозатҳо ва хидматҳои муҳофизат дар телефони фарзанд."""

    usage: bool = False
    overlay: bool = False
    accessibility: bool = False
    deviceAdmin: bool = False
    location: bool = False
    backgroundLocation: bool = False
    gps: bool = False
    notifications: bool = False
    androidVersion: Optional[str] = Field(default=None, max_length=40)
    manufacturer: Optional[str] = Field(default=None, max_length=80)
    sdk: Optional[int] = Field(default=None, ge=1, le=1000)
    appVersion: Optional[str] = Field(default=None, max_length=40)
    versionCode: Optional[int] = Field(default=None, ge=1)


@router.post("/protection")
def report_protection(child_id: int, payload: ProtectionState, request: Request, db: Session = Depends(get_db)):
    """Телефони фарзанд ҳолати воқеии муҳофизатро хабар медиҳад."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    previous = json.loads(child.protection_json) if child.protection_json else {}
    state = payload.model_dump(exclude_none=True)
    child.protection_json = json.dumps(state, ensure_ascii=False)
    child.protection_reported_at = datetime.now(timezone.utc)
    critical = ("usage", "overlay", "accessibility", "location", "notifications")
    missing = [key for key in critical if not state.get(key, False)]
    previously_missing = [key for key in critical if previous and not previous.get(key, False)]
    if missing and (not previous or set(missing) != set(previously_missing)):
        family_events.emit(
            db,
            child,
            "parent",
            "protection_off",
            f"Муҳофизати {child.name} пурра фаъол нест",
            f"{len(missing)} иҷозати муҳим хомӯш аст.",
            {"missing": missing},
        )
    db.commit()
    return {"status": "success", "protection": state}


# ---------- Safe places ----------

class SafePlaceCreate(BaseModel):
    """Маълумоти `SafePlaceCreate`-ро барои санҷиш ва коркарди request нигоҳ медорад."""

    name: str = Field(..., min_length=1, max_length=80)
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    radius_meters: int = Field(default=100, ge=50, le=2000)


@router.get("/places")
def list_places(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Дархости `GET /places`-ро барои list маконҳо коркард мекунад."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    rows = db.query(SafePlace).filter(SafePlace.child_id == child.id).order_by(SafePlace.id.asc()).all()
    return {"status": "success", "places": [r.to_dict() for r in rows]}


@router.post("/places")
def add_place(child_id: int, payload: SafePlaceCreate, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /places`-ро барои add макон коркард мекунад; тағйиротро дар пойгоҳи додаҳо сабт мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    if db.query(func.count(SafePlace.id)).filter(SafePlace.child_id == child.id).scalar() >= 10:
        raise HTTPException(status_code=400, detail="Ҳадди аксар 10 ҷой")
    row = SafePlace(child_id=child.id, **payload.model_dump())
    row.name = row.name.strip()
    db.add(row)
    db.commit()
    db.refresh(row)
    return {"status": "success", "place": row.to_dict()}


class PlaceAppRule(BaseModel):
    """Қоидаи як барнома дар ҷой: баста, бо лимит ё ҳамеша кушода."""

    mode: Literal["block", "limit", "allow"]
    minutes: Optional[int] = Field(default=None, ge=5, le=720)


class PlaceRules(BaseModel):
    """Қоидаҳои ҷой: барномаҳо ва огоҳии омадан/рафтан."""

    apps: dict[str, PlaceAppRule] = Field(default_factory=dict, max_length=300)
    notify: bool = False
    alert_child: bool = False
    vibrate_child: bool = False


class SafePlaceUpdate(BaseModel):
    """Тағйири ҷой: ном, радиус ва/ё қоидаҳо (майдонҳои холӣ иваз намешаванд)."""

    name: Optional[str] = Field(default=None, min_length=1, max_length=80)
    radius_meters: Optional[int] = Field(default=None, ge=50, le=2000)
    rules: Optional[PlaceRules] = None


@router.put("/places/{place_id}")
def update_place(child_id: int, place_id: int, payload: SafePlaceUpdate, request: Request, db: Session = Depends(get_db)):
    """Дархости `PUT /places/{place_id}`: ном, радиус ва қоидаҳои барномаҳоро дар ин ҷой иваз мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    row = db.query(SafePlace).filter(SafePlace.id == place_id, SafePlace.child_id == child.id).first()
    if row is None:
        raise HTTPException(status_code=404, detail="Ҷой ёфт нашуд")
    if payload.name is not None:
        row.name = payload.name.strip() or row.name
    if payload.radius_meters is not None:
        row.radius_meters = payload.radius_meters
    if payload.rules is not None:
        rules = place_rules.normalize_rules(payload.rules.model_dump())
        row.rules_json = json.dumps(rules, ensure_ascii=False)
    db.commit()
    db.refresh(row)
    return {"status": "success", "place": row.to_dict()}


@router.delete("/places/{place_id}")
def delete_place(child_id: int, place_id: int, request: Request, db: Session = Depends(get_db)):
    """Дархости `DELETE /places/{place_id}`-ро барои delete макон коркард мекунад; тағйиротро дар пойгоҳи додаҳо сабт мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    db.query(SafeRoute).filter(
        SafeRoute.child_id == child.id,
        (SafeRoute.start_place_id == place_id) | (SafeRoute.end_place_id == place_id),
    ).delete(synchronize_session=False)
    deleted = db.query(SafePlace).filter(SafePlace.id == place_id, SafePlace.child_id == child.id).delete()
    db.commit()
    if not deleted:
        raise HTTPException(status_code=404, detail="Ҷой ёфт нашуд")
    return {"status": "success"}


# ---------- Safe routes ----------

class SafeRouteCreate(BaseModel):
    """Масири нав байни ду ҷойи бехатар."""

    name: str = Field(..., min_length=1, max_length=80)
    start_place_id: int = Field(..., ge=1)
    end_place_id: int = Field(..., ge=1)
    start_time: str = Field(default="07:30", pattern=_TIME)
    arrive_by: str = Field(default="08:00", pattern=_TIME)
    weekdays: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5], min_length=1, max_length=7)
    corridor_meters: int = Field(default=300, ge=100, le=2000)
    enabled: bool = True

    @model_validator(mode="after")
    def valid_route(self):
        if self.start_place_id == self.end_place_id:
            raise ValueError("start and end places must differ")
        if any(day < 1 or day > 7 for day in self.weekdays):
            raise ValueError("weekday must be 1..7")
        self.weekdays = sorted(set(self.weekdays))
        if self.arrive_by <= self.start_time:
            raise ValueError("arrive_by must be after start_time")
        return self


class SafeRouteUpdate(BaseModel):
    """Тағйири ихтиёрии масир."""

    name: Optional[str] = Field(default=None, min_length=1, max_length=80)
    start_time: Optional[str] = Field(default=None, pattern=_TIME)
    arrive_by: Optional[str] = Field(default=None, pattern=_TIME)
    weekdays: Optional[list[int]] = Field(default=None, min_length=1, max_length=7)
    corridor_meters: Optional[int] = Field(default=None, ge=100, le=2000)
    enabled: Optional[bool] = None

    @model_validator(mode="after")
    def valid_days(self):
        if self.weekdays is not None:
            if any(day < 1 or day > 7 for day in self.weekdays):
                raise ValueError("weekday must be 1..7")
            self.weekdays = sorted(set(self.weekdays))
        return self


class SafeRouteCheckIn(BaseModel):
    status: Literal["ok", "call", "sos"]


def _route_context(db: Session, child: Child):
    places = db.query(SafePlace).filter(SafePlace.child_id == child.id).all()
    return places, {place.id: place for place in places}


@router.get("/safe-routes")
def list_safe_routes(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Танҳо масирҳои ин оиларо бармегардонад."""

    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    places, by_id = _route_context(db, child)
    rows = db.query(SafeRoute).filter(SafeRoute.child_id == child.id).order_by(SafeRoute.id.asc()).all()
    if rows and safe_routes.check_overdue(db, child, rows, places):
        db.commit()
    return {"status": "success", "routes": [item for row in rows if (item := safe_routes.route_payload(row, by_id))]}


@router.post("/safe-routes")
def add_safe_route(child_id: int, payload: SafeRouteCreate, request: Request, db: Session = Depends(get_db)):
    """Масири бехатарро бе ҳеҷ маълумоти demo месозад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    if db.query(func.count(SafeRoute.id)).filter(SafeRoute.child_id == child.id).scalar() >= 6:
        raise HTTPException(status_code=400, detail="Ҳадди аксар 6 масир")
    _, by_id = _route_context(db, child)
    if payload.start_place_id not in by_id or payload.end_place_id not in by_id:
        raise HTTPException(status_code=400, detail="Ҷойи оғоз ё манзил ба ин фарзанд тааллуқ надорад")
    row = SafeRoute(
        child_id=child.id,
        name=payload.name.strip(),
        start_place_id=payload.start_place_id,
        end_place_id=payload.end_place_id,
        start_time=payload.start_time,
        arrive_by=payload.arrive_by,
        weekdays_json=json.dumps(payload.weekdays),
        corridor_meters=payload.corridor_meters,
        enabled=1 if payload.enabled else 0,
    )
    db.add(row)
    db.commit()
    db.refresh(row)
    return {"status": "success", "route": safe_routes.route_payload(row, by_id)}


@router.put("/safe-routes/{route_id}")
def update_safe_route(child_id: int, route_id: int, payload: SafeRouteUpdate, request: Request, db: Session = Depends(get_db)):
    """Вақт, рӯз, паҳнои роҳ ё ҳолати масирро иваз мекунад."""

    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    row = db.query(SafeRoute).filter(SafeRoute.id == route_id, SafeRoute.child_id == child.id).first()
    if row is None:
        raise HTTPException(status_code=404, detail="Масир ёфт нашуд")
    start_time = payload.start_time or row.start_time
    arrive_by = payload.arrive_by or row.arrive_by
    if arrive_by <= start_time:
        raise HTTPException(status_code=422, detail="Вақти расидан бояд аз вақти рафтан дертар бошад")
    if payload.name is not None:
        row.name = payload.name.strip()
    row.start_time, row.arrive_by = start_time, arrive_by
    if payload.weekdays is not None:
        row.weekdays_json = json.dumps(payload.weekdays)
    if payload.corridor_meters is not None:
        row.corridor_meters = payload.corridor_meters
    if payload.enabled is not None:
        row.enabled = 1 if payload.enabled else 0
    db.commit()
    db.refresh(row)
    _, by_id = _route_context(db, child)
    return {"status": "success", "route": safe_routes.route_payload(row, by_id)}


@router.delete("/safe-routes/{route_id}")
def delete_safe_route(child_id: int, route_id: int, request: Request, db: Session = Depends(get_db)):
    user = require_mobile_user(request, db)
    _parent_only(user)
    child = _child(db, user, child_id)
    deleted = db.query(SafeRoute).filter(SafeRoute.id == route_id, SafeRoute.child_id == child.id).delete()
    db.commit()
    if not deleted:
        raise HTTPException(status_code=404, detail="Масир ёфт нашуд")
    return {"status": "success"}


@router.post("/safe-routes/{route_id}/checkin")
def safe_route_checkin(child_id: int, route_id: int, payload: SafeRouteCheckIn, request: Request, db: Session = Depends(get_db)):
    """Ҷавоби фарзандро ба огоҳии дермонӣ ба волид мерасонад."""

    user = require_mobile_user(request, db)
    _child_only(user)
    child = _child(db, user, child_id)
    row = db.query(SafeRoute).filter(SafeRoute.id == route_id, SafeRoute.child_id == child.id).first()
    if row is None:
        raise HTTPException(status_code=404, detail="Масир ёфт нашуд")
    if safe_routes.today_status(row) not in ("pending", "late"):
        raise HTTPException(status_code=409, detail="Ин савол дигар фаъол нест")
    row.checkin_status = payload.status
    titles = {
        "ok": f"{child.name}: ҳамааш хуб аст",
        "call": f"{child.name} занг мепурсад",
        "sos": f"SOS: {child.name} ба кӯмак ниёз дорад",
    }
    bodies = {
        "ok": "Фарзанд ба саволи масир ҷавоб дод.",
        "call": "Лутфан ҳозир занг занед.",
        "sos": "Ҳолати фарзандро фавран санҷед.",
    }
    family_events.emit(
        db, child, "parent", f"safe_route_{payload.status}", titles[payload.status], bodies[payload.status],
        {"route_id": row.id, "route": row.name},
    )
    db.commit()
    return {"status": "success", "checkin_status": row.checkin_status}


# ---------- Read receipts ----------

@router.post("/chat/read")
def mark_chat_read(child_id: int, request: Request, db: Session = Depends(get_db)):
    """Дархости `POST /chat/read`-ро барои mark chat read коркард мекунад."""
    user = require_mobile_user(request, db)
    child = _child(db, user, child_id)
    other = "child" if user.get("role") == "parent" else "parent"
    updated = db.query(ChatMessage).filter(
        ChatMessage.child_id == child.id,
        ChatMessage.sender_role == other,
        ChatMessage.is_read == 0,
    ).update({ChatMessage.is_read: 1})
    db.commit()
    return {"status": "success", "marked": updated}
