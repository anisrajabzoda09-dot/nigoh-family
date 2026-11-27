"""Файл: модели ML-и худи NIGOH, ки пурра дар сервер кор мекунад (бе хидматҳои берунӣ).

Ду қисм дорад:

1. ``AppClassifier`` — классификатори Naive Bayes (multinomial) барои гурӯҳбандии
   барномаҳо: games, social, education, video, other. Аз маҷмӯи тухмии дохилӣ ва аз
   категорияҳое, ки волидайн/AI дар пойгоҳи додаҳо гузоштаанд, меомӯзад ва ҳар соат
   аз нав омӯзонида мешавад.
2. ``usage_insight`` — таҳлили омории вақти экран: миёна ва паҳншавии 14 рӯз,
   z-score-и имрӯза (ғайриоддӣ будан), пешгӯии то охири рӯз ва тамоюли ҳафта
   (регрессияи хаттии хурдтарин квадратҳо).

Маълумоти фарзанд ҳеҷ гоҳ аз сервер берун намеравад.
"""

from __future__ import annotations

import math
import re
import threading
import time
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta
from typing import Iterable, Optional
from zoneinfo import ZoneInfo

CATEGORIES = ("games", "social", "education", "video", "other")
_DUSHANBE = ZoneInfo("Asia/Dushanbe")
_TOKEN = re.compile(r"[a-z0-9]+|[Ѐ-ӿ]+")
_STOP = {"com", "org", "net", "android", "app", "apps", "mobile", "the", "and", "free", "pro", "lite", "tj", "ru"}

# Маҷмӯи тухмӣ: (матн, категория). Аз package ва номи барномаҳои маъмул сохта шудааст.
_SEED: tuple[tuple[str, str], ...] = (
    ("com.roblox.client roblox", "games"), ("com.mojang.minecraftpe minecraft", "games"),
    ("com.tencent.ig pubg mobile", "games"), ("com.dts.freefireth free fire garena", "games"),
    ("com.supercell.clashofclans clash of clans", "games"), ("com.supercell.brawlstars brawl stars", "games"),
    ("com.king.candycrushsaga candy crush", "games"), ("com.miniclip.eightballpool 8 ball pool", "games"),
    ("com.kiloo.subwaysurf subway surfers", "games"), ("com.outfit7.mytalkingtom talking tom", "games"),
    ("com.innersloth.spacemafia among us", "games"), ("com.ea.gp.fifamobile fifa soccer", "games"),
    ("com.gameloft.android asphalt racing", "games"), ("com.rovio.angrybirds angry birds", "games"),
    ("com.activision.callofduty call of duty shooter", "games"), ("com.mobile.legends mobile legends", "games"),
    ("com.zhiliaoapp.musically tiktok", "video"), ("com.google.android.youtube youtube", "video"),
    ("com.netflix.mediaclient netflix", "video"), ("tv.twitch.android.app twitch stream", "video"),
    ("ru.rutube.app rutube video", "video"), ("video.like likee video", "video"),
    ("org.videolan.vlc vlc player", "video"), ("com.mxtech.videoplayer mx player", "video"),
    ("ru.kinopoisk kinopoisk kino", "video"), ("com.disney.disneyplus disney", "video"),
    ("com.instagram.android instagram", "social"), ("org.telegram.messenger telegram", "social"),
    ("com.whatsapp whatsapp messenger", "social"), ("com.facebook.katana facebook", "social"),
    ("com.snapchat.android snapchat", "social"), ("com.vkontakte.android vk", "social"),
    ("com.twitter.android twitter x", "social"), ("com.discord discord chat", "social"),
    ("ru.ok.android odnoklassniki", "social"), ("com.imo.android.imoim imo chat", "social"),
    ("com.viber.voip viber", "social"), ("com.pinterest pinterest", "social"),
    ("com.duolingo duolingo learn english", "education"), ("org.khanacademy.android khan academy", "education"),
    ("com.google.android.apps.classroom classroom school", "education"),
    ("com.microblink.photomath photomath math", "education"), ("com.quizlet.quizletandroid quizlet study", "education"),
    ("co.brainly brainly homework", "education"), ("org.coursera.android coursera course", "education"),
    ("com.udemy.android udemy course", "education"), ("org.wikipedia wikipedia", "education"),
    ("com.google.android.apps.translate translate dictionary", "education"),
    ("tj.kundalik kundalik dars maktab", "education"), ("com.lingualeo lingua english words", "education"),
    ("com.android.chrome chrome browser", "other"), ("com.google.android.gm gmail mail", "other"),
    ("com.android.camera camera", "other"), ("com.google.android.apps.maps maps", "other"),
    ("com.android.calculator2 calculator", "other"), ("com.android.settings settings", "other"),
    ("com.google.android.dialer phone dialer", "other"), ("com.android.vending play store", "other"),
    ("com.google.android.apps.photos photos gallery", "other"), ("com.spotify.music spotify music", "other"),
)


def tokens(text: str) -> list[str]:
    """Матнро ба калимаҳо (бе калимаҳои беаҳамият) ҷудо мекунад."""

    return [t for t in _TOKEN.findall((text or "").lower()) if len(t) > 1 and t not in _STOP]


class AppClassifier:
    """Multinomial Naive Bayes бо ҳамворкунии Laplace."""

    def __init__(self) -> None:
        self.word_counts: dict[str, Counter] = {c: Counter() for c in CATEGORIES}
        self.doc_counts: Counter = Counter()
        self.vocab: set[str] = set()
        self.trained_at = 0.0

    def fit(self, samples: Iterable[tuple[str, str]]) -> "AppClassifier":
        self.word_counts = {c: Counter() for c in CATEGORIES}
        self.doc_counts = Counter()
        self.vocab = set()
        for text, label in samples:
            if label not in CATEGORIES:
                continue
            words = tokens(text)
            if not words:
                continue
            self.doc_counts[label] += 1
            self.word_counts[label].update(words)
            self.vocab.update(words)
        self.trained_at = time.time()
        return self

    def scores(self, text: str) -> dict[str, float]:
        """Эҳтимоли ҳар категорияро (softmax-и log-probability) бармегардонад."""

        words = tokens(text)
        total_docs = sum(self.doc_counts.values()) or 1
        vocab = len(self.vocab) or 1
        logs = {}
        for label in CATEGORIES:
            docs = self.doc_counts[label]
            if docs == 0:
                continue
            counts = self.word_counts[label]
            denom = sum(counts.values()) + vocab
            value = math.log(docs / total_docs)
            for word in words:
                value += math.log((counts[word] + 1) / denom)
            logs[label] = value
        if not logs:
            return {"other": 1.0}
        peak = max(logs.values())
        exp = {k: math.exp(v - peak) for k, v in logs.items()}
        norm = sum(exp.values())
        return {k: v / norm for k, v in exp.items()}

    def predict(self, package_name: str, app_name: str = "") -> tuple[str, float]:
        """Категория ва боварии модел (0..1)-ро медиҳад; калимаҳои ношинос → other."""

        text = f"{package_name} {app_name}"
        if not any(word in self.vocab for word in tokens(text)):
            return "other", 0.0
        scores = self.scores(text)
        label = max(scores, key=scores.get)
        return label, round(scores[label], 3)


_lock = threading.Lock()
_model: Optional[AppClassifier] = None
_RETRAIN_SECONDS = 3600


def classifier(db=None) -> AppClassifier:
    """Модели омӯзонидашударо медиҳад; ҳар соат бо категорияҳои нави пойгоҳ аз нав меомӯзад."""

    global _model
    with _lock:
        if _model is not None and time.time() - _model.trained_at < _RETRAIN_SECONDS:
            return _model
        samples = list(_SEED)
        if db is not None:
            from app.models.app_rule import AppRule  # import-и дохилӣ: давраи import нашавад

            rows = db.query(AppRule.package_name, AppRule.app_name, AppRule.category).filter(
                AppRule.category.in_(CATEGORIES)
            ).limit(20_000).all()
            samples.extend((f"{pkg} {name or ''}", cat) for pkg, name, cat in rows)
        _model = AppClassifier().fit(samples)
        return _model


def _mean_std(values: list[int]) -> tuple[float, float]:
    if not values:
        return 0.0, 0.0
    mean = sum(values) / len(values)
    var = sum((v - mean) ** 2 for v in values) / len(values)
    return mean, math.sqrt(var)


def _slope(values: list[int]) -> float:
    """Нишеби хати регрессия (дақиқа дар як рӯз) бо хурдтарин квадратҳо."""

    n = len(values)
    if n < 2:
        return 0.0
    xs = range(n)
    mx = (n - 1) / 2
    my = sum(values) / n
    num = sum((x - mx) * (y - my) for x, y in zip(xs, values))
    den = sum((x - mx) ** 2 for x in xs) or 1
    return num / den


def usage_insight(daily_totals: dict[date, int], today: date, now: Optional[datetime] = None) -> dict:
    """Аз ҷамъи рӯзонаи вақти экран хулосаи оморӣ месозад.

    ``daily_totals`` — {сана: дақиқа}. Рӯзҳои бе сабт 0 ҳисоб мешаванд.
    """

    now = now or datetime.now(_DUSHANBE)
    history = [daily_totals.get(today - timedelta(days=i), 0) for i in range(14, 0, -1)]
    active = [v for v in history if v > 0]
    mean, std = _mean_std(active)
    today_minutes = daily_totals.get(today, 0)
    elapsed = max(now.hour * 60 + now.minute, 60) / 1440
    # Пешгӯӣ: истифодаи имрӯза + ҳиссаи боқимондаи рӯз аз миёнаи таърихӣ (бе таърих — суръати имрӯза).
    pace = today_minutes / elapsed
    forecast = round(today_minutes + (1 - elapsed) * (mean if mean else pace))
    # Паҳншавии хеле хурд (рӯзҳои якхела) z-ро беохир калон намекунад: ҳадди ақалл 15% миёна ё 10 дақ.
    floor = max(std, mean * 0.15, 10.0)
    z = (today_minutes - mean) / floor if len(active) >= 3 else 0.0
    week = history[-7:]
    trend = _slope(week)
    if z >= 2:
        level = "unusual_high"
    elif z >= 1:
        level = "above_usual"
    elif active and today_minutes < mean * 0.5 and elapsed > 0.75:
        level = "below_usual"
    else:
        level = "normal"
    return {
        "today": today_minutes,
        "typical": round(mean),
        "spread": round(std),
        "z_score": round(z, 2),
        "level": level,
        "forecast_today": forecast,
        "trend_per_day": round(trend, 1),
        "days_learned": len(active),
    }


def risky_apps(apps: list[tuple[str, str, int]], db=None) -> list[dict]:
    """Барномаҳои фароғатиро (бозӣ/видео/шабака) бо вақти имрӯза бо модел муайян мекунад.

    ``apps`` — [(package, name, minutes_today)].
    """

    model = classifier(db)
    result = []
    for package, name, minutes in apps:
        label, confidence = model.predict(package, name)
        if label in ("games", "video", "social") and minutes > 0:
            result.append({"name": name, "category": label, "minutes": minutes, "confidence": confidence})
    result.sort(key=lambda item: item["minutes"], reverse=True)
    return result[:5]


def family_daily_totals(rows: Iterable[tuple[date, int]]) -> dict[date, int]:
    """Сатрҳои (сана, дақиқа)-ро ба ҷамъи рӯзона табдил медиҳад."""

    totals: dict[date, int] = defaultdict(int)
    for day, minutes in rows:
        totals[day] += max(0, minutes or 0)
    return dict(totals)
