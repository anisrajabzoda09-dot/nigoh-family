"""Checks for NIGOH's own on-server ML: app classifier, usage insight and search sources."""

import os as _os
import sys as _sys
from datetime import date, datetime, timedelta

_ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
_sys.path.insert(0, _ROOT)
_os.chdir(_ROOT)

from app.core import gemini_ai, nigoh_ml


def main() -> None:
    model = nigoh_ml.classifier()
    # Unknown apps resembling the seed are classified by learned words, not by a hard-coded list.
    assert model.predict("com.example.racinggame", "Super Racing Game")[0] == "games"
    assert model.predict("com.kids.mathlearn", "Learn Math School")[0] == "education"
    assert model.predict("com.cool.videoplayer", "HD Video Player")[0] == "video"
    assert model.predict("com.chat.messenger", "Fast Messenger Chat")[0] == "social"
    assert model.predict("zz.qq", "") == ("other", 0.0)
    label, confidence = model.predict("com.roblox.client", "Roblox")
    assert label == "games" and 0.5 < confidence <= 1.0

    # Retraining with parent-labelled data changes the answer.
    custom = nigoh_ml.AppClassifier().fit(list(nigoh_ml._SEED) + [("com.tj.somon somon bazaar", "education")] * 5)
    assert custom.predict("com.tj.somon", "Somon")[0] == "education"

    today = date(2026, 11, 20)
    history = {today - timedelta(days=i): 60 + (i % 3) * 5 for i in range(1, 15)}
    history[today] = 240
    noon = datetime(2026, 11, 20, 12, 0)
    insight = nigoh_ml.usage_insight(history, today, now=noon)
    assert insight["level"] == "unusual_high", insight
    assert insight["typical"] in range(60, 71) and insight["forecast_today"] > 240, insight
    calm = dict(history)
    calm[today] = 30
    assert nigoh_ml.usage_insight(calm, today, now=noon)["level"] == "normal"
    rising = {today - timedelta(days=i): 200 - i * 20 for i in range(1, 8)}
    assert nigoh_ml.usage_insight(rising, today, now=noon)["trend_per_day"] > 10
    fresh = nigoh_ml.usage_insight({today: 20}, today, now=noon)
    assert fresh["days_learned"] == 0 and fresh["level"] == "normal"

    fun = nigoh_ml.risky_apps([("com.roblox.client", "Roblox", 50), ("org.wikipedia", "Wikipedia", 30),
                               ("com.zhiliaoapp.musically", "TikTok", 80), ("com.roblox.client", "Roblox", 0)])
    assert [item["name"] for item in fun] == ["TikTok", "Roblox"], fun

    # Web search: sources are parsed from grounding metadata and only https links are kept.
    original_post = gemini_ai.httpx.post
    original_key = gemini_ai.settings.GEMINI_API_KEY

    class Response:
        def raise_for_status(self):
            return None

        def json(self):
            return {"candidates": [{
                "content": {"parts": [{"text": "Dushanbe is the capital of Tajikistan."}]},
                "groundingMetadata": {"groundingChunks": [
                    {"web": {"uri": "https://en.wikipedia.org/wiki/Dushanbe", "title": "Dushanbe"}},
                    {"web": {"uri": "javascript:alert(1)", "title": "bad"}},
                    {"web": {"uri": "https://en.wikipedia.org/wiki/Dushanbe", "title": "dup"}},
                ]},
            }]}

    sent = {}

    def fake_post(url, headers, json, timeout):
        sent.update(json)
        return Response()

    try:
        gemini_ai.settings.GEMINI_API_KEY = "test-key"
        gemini_ai.httpx.post = fake_post
        text, sources = gemini_ai.search_answer("What is the capital of Tajikistan?", "English")
    finally:
        gemini_ai.httpx.post = original_post
        gemini_ai.settings.GEMINI_API_KEY = original_key
    assert text.startswith("Dushanbe")
    assert sources == [{"title": "Dushanbe", "url": "https://en.wikipedia.org/wiki/Dushanbe"}], sources
    assert sent["tools"] == [{"google_search": {}}]
    assert "NIGOH AI by Munis" in sent["systemInstruction"]["parts"][0]["text"]
    print("ALL NIGOH ML CHECKS PASSED")


if __name__ == "__main__":
    main()
