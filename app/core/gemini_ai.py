"""Gemini integration that keeps the API key and family data on the server."""

import json
from typing import Any

import httpx

from app.core.config import settings


PERSONA = (
    "You are NIGOH AI by Munis — the assistant of the NIGOH Family parental-control app, "
    "created by Munis Rajabzoda in Tajikistan. If asked who you are or who made you, say exactly that. "
    "You run on NIGOH's own server with NIGOH's own on-server ML models for app categories and "
    "screen-time patterns; for language and web search you use a large language model. "
    "Be warm, short and practical. Never invent child data and never claim you changed a setting."
)


class GeminiUnavailable(RuntimeError):
    """Gemini is not configured or did not return a usable response."""


def _extract_json(payload: dict) -> dict:
    try:
        text = payload["candidates"][0]["content"]["parts"][0]["text"].strip()
    except (KeyError, IndexError, TypeError, AttributeError) as exc:
        raise GeminiUnavailable("Gemini ҷавоби дуруст надод") from exc
    if text.startswith("```"):
        text = text.split("\n", 1)[-1].rsplit("```", 1)[0].strip()
    try:
        value = json.loads(text)
    except json.JSONDecodeError as exc:
        raise GeminiUnavailable("Gemini JSON-и дуруст надод") from exc
    if not isinstance(value, dict):
        raise GeminiUnavailable("Gemini объекти JSON надод")
    return value


def generate_json(prompt: str, schema: dict[str, Any]) -> dict:
    """Calls Gemini with structured output; secrets never leave the server."""

    key = settings.GEMINI_API_KEY.strip()
    if not key:
        raise GeminiUnavailable("NIGOH AI ҳоло дар сервер фаъол нашудааст")
    endpoint = (
        f"{settings.GEMINI_API_URL.rstrip('/')}/models/"
        f"{settings.GEMINI_MODEL}:generateContent"
    )
    body = {
        "systemInstruction": {"parts": [{"text": PERSONA}]},
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": 0.2,
            "responseMimeType": "application/json",
            "responseJsonSchema": schema,
        },
    }
    try:
        response = httpx.post(
            endpoint,
            headers={"x-goog-api-key": key, "Content-Type": "application/json"},
            json=body,
            timeout=settings.GEMINI_TIMEOUT_SECONDS,
        )
        response.raise_for_status()
        return _extract_json(response.json())
    except httpx.HTTPError as exc:
        raise GeminiUnavailable("NIGOH AI муваққатан дастнорас аст") from exc


def search_answer(question: str, language: str) -> tuple[str, list[dict]]:
    """Бо ҷустуҷӯи Google дар интернет ҷавоби воқеӣ ва манбаъҳо (title, url) медиҳад.

    Танҳо худи савол фиристода мешавад — маълумоти фарзанд не.
    """

    key = settings.GEMINI_API_KEY.strip()
    if not key:
        raise GeminiUnavailable("NIGOH AI ҳоло дар сервер фаъол нашудааст")
    endpoint = (
        f"{settings.GEMINI_API_URL.rstrip('/')}/models/"
        f"{settings.GEMINI_MODEL}:generateContent"
    )
    body = {
        "systemInstruction": {"parts": [{"text": PERSONA + f" Always answer in {language}. "
                                         "Use Google Search for facts, news, prices and anything that can change."}]},
        "contents": [{"role": "user", "parts": [{"text": question}]}],
        "tools": [{"google_search": {}}],
        "generationConfig": {"temperature": 0.3},
    }
    try:
        response = httpx.post(
            endpoint,
            headers={"x-goog-api-key": key, "Content-Type": "application/json"},
            json=body,
            timeout=settings.GEMINI_TIMEOUT_SECONDS,
        )
        response.raise_for_status()
        payload = response.json()
    except httpx.HTTPError as exc:
        raise GeminiUnavailable("NIGOH AI муваққатан дастнорас аст") from exc
    try:
        candidate = payload["candidates"][0]
        text = "".join(part.get("text", "") for part in candidate["content"]["parts"]).strip()
    except (KeyError, IndexError, TypeError, AttributeError) as exc:
        raise GeminiUnavailable("NIGOH AI ҷавоби дуруст надод") from exc
    if not text:
        raise GeminiUnavailable("NIGOH AI ҷавоби дуруст надод")
    sources, seen = [], set()
    for chunk in (candidate.get("groundingMetadata") or {}).get("groundingChunks") or []:
        web = chunk.get("web") or {}
        url = str(web.get("uri") or "")
        if url.startswith("https://") and url not in seen:
            seen.add(url)
            sources.append({"title": str(web.get("title") or url)[:120], "url": url})
    return text, sources[:5]


def chat(
    system: str,
    contents: list[dict],
    *,
    search: bool = True,
    temperature: float = 0.4,
) -> tuple[str, list[dict]]:
    """Сӯҳбати бисёрқадамаи NIGOH AI: дастур + таърихи гуфтугӯ + ҷустуҷӯи Google (ихтиёрӣ).

    Як бор аз нав мекӯшад (хатои муваққатии 429/5xx ё timeout) ва агар ҷустуҷӯ ҷавоб надиҳад,
    бе ҷустуҷӯ ҷавоб мегирад. Матн ва манбаъҳои веб (title, url)-ро бармегардонад.
    """

    key = settings.GEMINI_API_KEY.strip()
    if not key:
        raise GeminiUnavailable("NIGOH AI ҳоло дар сервер фаъол нашудааст")
    endpoint = (
        f"{settings.GEMINI_API_URL.rstrip('/')}/models/"
        f"{settings.GEMINI_MODEL}:generateContent"
    )
    attempts = [search, False] if search else [False]
    last_error: Exception | None = None
    for use_search in attempts:
        body = {
            "systemInstruction": {"parts": [{"text": system}]},
            "contents": contents,
            "generationConfig": {"temperature": temperature, "maxOutputTokens": 1400},
        }
        if use_search:
            body["tools"] = [{"google_search": {}}]
        for _ in range(2):
            try:
                response = httpx.post(
                    endpoint,
                    headers={"x-goog-api-key": key, "Content-Type": "application/json"},
                    json=body,
                    timeout=settings.GEMINI_TIMEOUT_SECONDS,
                )
                if response.status_code in (429, 500, 502, 503, 504):
                    last_error = GeminiUnavailable(f"HTTP {response.status_code}")
                    continue
                response.raise_for_status()
                payload = response.json()
            except httpx.TimeoutException as exc:
                last_error = exc
                continue
            except httpx.HTTPError as exc:
                last_error = exc
                break
            try:
                candidate = payload["candidates"][0]
                text = "".join(part.get("text", "") for part in candidate["content"]["parts"]).strip()
            except (KeyError, IndexError, TypeError, AttributeError) as exc:
                last_error = exc
                break
            if not text:
                last_error = GeminiUnavailable("empty")
                break
            sources, seen = [], set()
            for chunk in (candidate.get("groundingMetadata") or {}).get("groundingChunks") or []:
                web = chunk.get("web") or {}
                url = str(web.get("uri") or "")
                if url.startswith("https://") and url not in seen:
                    seen.add(url)
                    sources.append({"title": str(web.get("title") or url)[:120], "url": url})
            return text, sources[:5]
    raise GeminiUnavailable("NIGOH AI муваққатан дастнорас аст") from last_error
