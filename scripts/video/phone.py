"""Экранҳои телефони NIGOH Family барои видео — дар услуби воқеии барнома (NIGOH 3.1), бо тоҷикӣ."""

from __future__ import annotations

import math
import random
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

from art import (AMBER, ABYSS, CLOUD, CORAL, DUSK, HAZE, INK, MINT, MIST, MUTED, NAVY, PINK, PRIMARY,
                 PRIMARY_DARK, SS, TEAL, VIOLET, WHITE, dgrad, font, mix, shrink, text_w, vgrad, wrap)

SW, SH = 392, 832  # экран (андозаи воқеӣ)
ROOT = Path(__file__).resolve().parents[2]
LOGO = ROOT / "mobile/assets/branding/nigoh_family_icon.png"
S = SS


@lru_cache(maxsize=1)
def logo_img():
    return Image.open(LOGO).convert("RGBA")


def _logo(img, x, y, size):
    lg = logo_img().resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
    img.paste(lg, (int(x), int(y)), mask)


def _new(bg=MIST):
    img = Image.new("RGBA", (SW * S, SH * S), (*bg, 255))
    return img, ImageDraw.Draw(img)


def _status(d, dark=False):
    c = WHITE if dark else INK
    d.text((22 * S, 12 * S), "9:41", font=font(14 * S, "semibold"), fill=c)
    for i in range(3):
        d.rounded_rectangle(((330 + i * 8) * S, (24 - i * 3) * S, (335 + i * 8) * S, 28 * S), radius=1 * S, fill=c)
    d.rounded_rectangle((358 * S, 16 * S, 378 * S, 28 * S), radius=3 * S, outline=c, width=2 * S)
    d.rectangle((361 * S, 19 * S, 372 * S, 25 * S), fill=c)


def _card(d, box, fill=WHITE, r=20, outline=None):
    x0, y0, x1, y1 = box
    if fill == WHITE:
        d.rounded_rectangle((x0 * S, (y0 + 3) * S, x1 * S, (y1 + 3) * S), radius=r * S, fill=(220, 225, 240))
    d.rounded_rectangle((x0 * S, y0 * S, x1 * S, y1 * S), radius=r * S, fill=fill, outline=outline, width=2 * S if outline else 0)


def _t(d, x, y, s, size, weight="regular", fill=INK, anchor="la"):
    d.text((x * S, y * S), s, font=font(size * S, weight), fill=fill, anchor=anchor)


def _pill(d, x, y, s, color, size=11, fg=None, bg_alpha=0.16):
    f = font(size * S, "bold")
    w = text_w(d, s, f) // S + 16
    bg = mix(WHITE, color, bg_alpha)
    d.rounded_rectangle((x * S, y * S, (x + w) * S, (y + size + 10) * S), radius=99 * S, fill=bg)
    d.text(((x + 8) * S, (y + 4) * S), s, font=f, fill=fg or color)
    return w


def _app_icon(d, x, y, size, kind):
    """Нишонаҳои соддаи барномаҳо (YouTube, Roblox, Chrome, Telegram, TikTok, Duolingo)."""
    r = size * S
    X, Y = x * S, y * S
    if kind == "youtube":
        d.rounded_rectangle((X, Y, X + r, Y + r), radius=r // 4, fill=(255, 0, 0))
        d.polygon([(X + r * 0.38, Y + r * 0.3), (X + r * 0.38, Y + r * 0.7), (X + r * 0.72, Y + r * 0.5)], fill=WHITE)
    elif kind == "roblox":
        d.rounded_rectangle((X, Y, X + r, Y + r), radius=r // 4, fill=(30, 30, 34))
        d.polygon([(X + r * 0.25, Y + r * 0.35), (X + r * 0.65, Y + r * 0.22), (X + r * 0.78, Y + r * 0.65), (X + r * 0.38, Y + r * 0.78)], fill=WHITE)
        d.rectangle((X + r * 0.44, Y + r * 0.42, X + r * 0.56, Y + r * 0.56), fill=(30, 30, 34))
    elif kind == "chrome":
        d.ellipse((X, Y, X + r, Y + r), fill=(219, 68, 55))
        d.pieslice((X, Y, X + r, Y + r), 90, 210, fill=(15, 157, 88))
        d.pieslice((X, Y, X + r, Y + r), 330, 90, fill=(244, 180, 0))
        d.ellipse((X + r * 0.28, Y + r * 0.28, X + r * 0.72, Y + r * 0.72), fill=WHITE)
        d.ellipse((X + r * 0.35, Y + r * 0.35, X + r * 0.65, Y + r * 0.65), fill=(66, 133, 244))
    elif kind == "telegram":
        d.ellipse((X, Y, X + r, Y + r), fill=(42, 171, 238))
        d.polygon([(X + r * 0.22, Y + r * 0.5), (X + r * 0.75, Y + r * 0.28), (X + r * 0.62, Y + r * 0.74), (X + r * 0.46, Y + r * 0.6)], fill=WHITE)
    elif kind == "tiktok":
        d.rounded_rectangle((X, Y, X + r, Y + r), radius=r // 4, fill=(10, 10, 14))
        d.arc((X + r * 0.25, Y + r * 0.45, X + r * 0.55, Y + r * 0.78), 0, 360, fill=(37, 244, 238), width=max(2, r // 12))
        d.line((X + r * 0.55, Y + r * 0.2, X + r * 0.55, Y + r * 0.62), fill=(254, 44, 85), width=max(2, r // 10))
    elif kind == "duolingo":
        d.rounded_rectangle((X, Y, X + r, Y + r), radius=r // 4, fill=(88, 204, 2))
        d.ellipse((X + r * 0.25, Y + r * 0.3, X + r * 0.48, Y + r * 0.55), fill=WHITE)
        d.ellipse((X + r * 0.52, Y + r * 0.3, X + r * 0.75, Y + r * 0.55), fill=WHITE)
        d.polygon([(X + r * 0.42, Y + r * 0.6), (X + r * 0.58, Y + r * 0.6), (X + r * 0.5, Y + r * 0.72)], fill=AMBER)


def _icon(d, kind, cx, cy, size, color):
    """Нишонаҳои хати (китоб, моҳ, қулф, харита, занг, чат, соат, сипар, ...)."""
    r = size * S / 2
    X, Y = cx * S, cy * S
    w = max(2, int(size * S / 11))
    if kind == "book":
        d.polygon([(X - r, Y - r * 0.7), (X, Y - r * 0.45), (X, Y + r * 0.8), (X - r, Y + r * 0.55)], outline=color, width=w)
        d.polygon([(X + r, Y - r * 0.7), (X, Y - r * 0.45), (X, Y + r * 0.8), (X + r, Y + r * 0.55)], outline=color, width=w)
    elif kind == "moon":
        d.ellipse((X - r, Y - r, X + r, Y + r), fill=color)
        d.ellipse((X - r * 0.45, Y - r * 1.15, X + r * 1.35, Y + r * 0.6), fill=mix(color, NAVY, 0.0) if False else (0, 0, 0, 0))
    elif kind == "lock":
        d.rounded_rectangle((X - r * 0.75, Y - r * 0.1, X + r * 0.75, Y + r * 0.9), radius=int(r * 0.2), fill=color)
        d.arc((X - r * 0.5, Y - r * 0.85, X + r * 0.5, Y + r * 0.3), 180, 360, fill=color, width=w)
    elif kind == "pin":
        d.ellipse((X - r * 0.7, Y - r, X + r * 0.7, Y + r * 0.4), fill=color)
        d.polygon([(X - r * 0.55, Y), (X + r * 0.55, Y), (X, Y + r)], fill=color)
        d.ellipse((X - r * 0.25, Y - r * 0.55, X + r * 0.25, Y - r * 0.05), fill=WHITE)
    elif kind == "phone":
        d.rounded_rectangle((X - r * 0.8, Y - r * 0.25, X - r * 0.2, Y + r * 0.95), radius=int(r * 0.25), fill=color)
        d.arc((X - r * 0.8, Y - r, X + r * 0.8, Y + r * 0.6), 200, 340, fill=color, width=w * 2)
    elif kind == "chat":
        d.rounded_rectangle((X - r, Y - r * 0.75, X + r, Y + r * 0.55), radius=int(r * 0.35), fill=color)
        d.polygon([(X - r * 0.4, Y + r * 0.5), (X - r * 0.6, Y + r), (X - r * 0.05, Y + r * 0.5)], fill=color)
    elif kind == "clock":
        d.ellipse((X - r, Y - r, X + r, Y + r), outline=color, width=w)
        d.line((X, Y, X, Y - r * 0.6), fill=color, width=w)
        d.line((X, Y, X + r * 0.45, Y + r * 0.2), fill=color, width=w)
    elif kind == "shield":
        d.polygon([(X, Y - r), (X + r * 0.85, Y - r * 0.6), (X + r * 0.7, Y + r * 0.4), (X, Y + r), (X - r * 0.7, Y + r * 0.4), (X - r * 0.85, Y - r * 0.6)], fill=color)
    elif kind == "globe":
        d.ellipse((X - r, Y - r, X + r, Y + r), outline=color, width=w)
        d.ellipse((X - r * 0.45, Y - r, X + r * 0.45, Y + r), outline=color, width=w)
        d.line((X - r, Y, X + r, Y), fill=color, width=w)
    elif kind == "sos":
        d.ellipse((X - r, Y - r, X + r, Y + r), fill=color)
        d.text((X, Y), "SOS", font=font(int(r * 0.7), "black"), fill=WHITE, anchor="mm")
    elif kind == "school":
        d.polygon([(X - r, Y - r * 0.2), (X, Y - r * 0.8), (X + r, Y - r * 0.2)], fill=color)
        d.rectangle((X - r * 0.7, Y - r * 0.2, X + r * 0.7, Y + r * 0.8), fill=color)
        d.rectangle((X - r * 0.18, Y + r * 0.25, X + r * 0.18, Y + r * 0.8), fill=WHITE)
    elif kind == "plus":
        d.line((X - r * 0.6, Y, X + r * 0.6, Y), fill=color, width=w * 2)
        d.line((X, Y - r * 0.6, X, Y + r * 0.6), fill=color, width=w * 2)
    elif kind == "home":
        d.polygon([(X - r, Y), (X, Y - r), (X + r, Y)], fill=color)
        d.rectangle((X - r * 0.7, Y, X + r * 0.7, Y + r * 0.9), fill=color)
    elif kind == "check":
        d.line((X - r * 0.6, Y, X - r * 0.15, Y + r * 0.5, X + r * 0.7, Y - r * 0.55), fill=color, width=w * 2, joint="curve")
    elif kind == "play":
        d.polygon([(X - r * 0.4, Y - r * 0.6), (X - r * 0.4, Y + r * 0.6), (X + r * 0.6, Y)], fill=color)


def _moon(d, cx, cy, size, color, bg):
    r = size * S / 2
    X, Y = cx * S, cy * S
    d.ellipse((X - r, Y - r, X + r, Y + r), fill=color)
    d.ellipse((X - r * 0.35, Y - r * 1.2, X + r * 1.45, Y + r * 0.55), fill=bg)


def _nav(d, selected=0, dark=False):
    """Панели поёни нав: сафеди ҳамвор, тугмаи мудаввари кабуд дар мобайн."""
    top = SH - 74
    d.rounded_rectangle((0, top * S, SW * S, (SH + 30) * S), radius=22 * S, fill=WHITE if not dark else DUSK)
    labels = ["Оила", "Барномаҳо", "Харита", "Чат", "Танзимот"]
    icons = ["home", "lock", "pin", "chat", "clock"]
    for i, lab in enumerate(labels):
        cx = 39 + i * 78
        col = PRIMARY if i == selected else MUTED
        if i == 2:
            d.ellipse(((cx - 22) * S, (top + 6) * S, (cx + 22) * S, (top + 50) * S), fill=PRIMARY)
            _icon(d, "pin", cx, top + 28, 20, WHITE)
        else:
            _icon(d, icons[i], cx, top + 24, 20, col)
        d.text((cx * S, (top + 58) * S), lab, font=font(9 * S, "bold" if i == selected else "semibold"), fill=col, anchor="mm")


# ---------------------------------------------------------------- screens


def splash(p: float = 1.0):
    img = Image.new("RGBA", (SW * S, SH * S))
    img.paste(dgrad(SW * S, SH * S, (27, 42, 107), ABYSS), (0, 0))
    d = ImageDraw.Draw(img)
    size = int(120 * S * (0.6 + 0.4 * min(1, p * 1.4)))
    _logo(img, SW * S / 2 - size / 2, 250 * S - size / 2, size)
    d.text((SW * S / 2, 360 * S), "NIGOH Family", font=font(30 * S, "extrabold"), fill=WHITE, anchor="mm")
    lines = ["Оромии дили волидайн", "Вақти экран, ҷой ва бехатарӣ", "NIGOH AI by Munis"]
    for i, line in enumerate(lines):
        a = max(0.0, min(1.0, p * 3 - i * 0.6))
        col = (82, 214, 196) if i == 2 else (220, 226, 245)
        d.text((SW * S / 2, (410 + i * 30) * S), line, font=font((14 if i == 2 else 16) * S, "bold" if i == 2 else "medium"),
               fill=mix((16, 24, 64), col, a), anchor="mm")
    return shrink(img)


def pairing():
    img, d = _new()
    _status(d)
    _t(d, 22, 60, "Илова кардани фарзанд", 22, "extrabold")
    _t(d, 22, 92, "Дар телефони Фирӯз QR-ро скан кунед", 13, "regular", MUTED)
    _card(d, (46, 140, 346, 440))
    rnd = random.Random(5)
    cell = 10
    for gy in range(25):
        for gx in range(25):
            finder = (gx < 7 and gy < 7) or (gx > 17 and gy < 7) or (gx < 7 and gy > 17)
            if finder:
                continue
            if rnd.random() < 0.48:
                x, y = 71 + gx * cell, 165 + gy * cell
                d.rectangle((x * S, y * S, (x + cell) * S, (y + cell) * S), fill=INK)
    for fx, fy in ((71, 165), (251, 165), (71, 345)):
        d.rectangle((fx * S, fy * S, (fx + 70) * S, (fy + 70) * S), fill=INK)
        d.rectangle(((fx + 10) * S, (fy + 10) * S, (fx + 60) * S, (fy + 60) * S), fill=WHITE)
        d.rectangle(((fx + 20) * S, (fy + 20) * S, (fx + 50) * S, (fy + 50) * S), fill=INK)
    _t(d, SW / 2, 480, "Ё кодро ворид кунед", 13, "medium", MUTED, "mm")
    for i, ch in enumerate("482 917"):
        if ch == " ":
            continue
        x = 70 + i * 40
        _card(d, (x, 505, x + 34, 553), fill=CLOUD, r=10)
        _t(d, x + 17, 529, ch, 24, "extrabold", PRIMARY, "mm")
    d.rounded_rectangle((22 * S, 600 * S, 370 * S, 652 * S), radius=16 * S, fill=PRIMARY)
    _t(d, SW / 2, 626, "Пайваст шуд ✓".replace("✓", ""), 16, "bold", WHITE, "mm")
    _icon(d, "check", 262, 626, 16, WHITE)
    return shrink(img)


def home(minutes_label="4 соат 12 дақ", typical=False):
    img, d = _new()
    _status(d)
    _t(d, 22, 54, "Ҳолати имрӯзаи оилаи шумо", 12, "regular", MUTED)
    _t(d, 22, 72, "Салом, Зарина!", 24, "extrabold")
    d.ellipse((318 * S, 56 * S, 366 * S, 104 * S), fill=(98, 140, 226), outline=mix(PRIMARY, WHITE, 0.6), width=3 * S)
    _t(d, 342, 80, "З", 20, "bold", WHITE, "mm")
    # корти торики асосӣ
    hero = dgrad(348 * S, 190 * S, (22, 32, 74), (11, 18, 48))
    m = Image.new("L", hero.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, hero.width - 1, hero.height - 1), radius=24 * S, fill=255)
    img.paste(hero, (22 * S, 122 * S), m)
    _t(d, 40, 138, "Вақти экрани имрӯз", 12, "semibold", (190, 198, 230))
    _t(d, 40, 156, minutes_label, 30, "extrabold", WHITE)
    for i, (txt, col) in enumerate((("1 онлайн", MINT), ("3 баста", (255, 138, 148)))):
        y = 140 + i * 26
        d.rounded_rectangle((268 * S, y * S, 356 * S, (y + 20) * S), radius=99 * S, fill=(44, 54, 96))
        d.ellipse((276 * S, (y + 7) * S, 282 * S, (y + 13) * S), fill=col)
        _t(d, 288, y + 3, txt, 10, "bold", WHITE)
    for i, (ic, lab) in enumerate((("school", "Дарс"), ("moon", "Хоб"), ("clock", "Ҳафта"), ("plus", "Дархостҳо"))):
        cx = 64 + i * 88
        d.ellipse(((cx - 21) * S, 222 * S, (cx + 21) * S, 264 * S), fill=(44, 54, 98))
        if ic == "moon":
            _moon(d, cx, 243, 18, WHITE, (44, 54, 98))
        else:
            _icon(d, ic, cx, 243, 18, WHITE)
        _t(d, cx, 284, lab, 10, "semibold", (220, 226, 245), "mm")
    if typical:
        d.rounded_rectangle((40 * S, 198 * S, 250 * S, 214 * S), radius=99 * S, fill=(30, 70, 90))
        _t(d, 48, 200, "NIGOH ML: мисли одат ↓", 10, "bold", (150, 240, 225))
    # Фаъолияти имрӯз
    _t(d, 22, 330, "Фаъолияти имрӯз", 15, "extrabold")
    _card(d, (22, 356, 370, 556))
    rows = [("youtube", "YouTube", "Фирӯз", "2 соат 40 дақ", CORAL), ("roblox", "Roblox", "Фирӯз", "1 соат 05 дақ", INK),
            ("chrome", "Chrome", "Фирӯз", "18 дақ", INK), ("duolingo", "Duolingo", "Мадина", "25 дақ", INK)]
    if typical:
        rows = [("duolingo", "Duolingo", "Фирӯз", "35 дақ", INK), ("chrome", "Chrome", "Фирӯз", "20 дақ", INK),
                ("youtube", "YouTube", "Фирӯз", "15 дақ", INK), ("telegram", "Telegram", "Мадина", "10 дақ", INK)]
    for i, (ic, name, child, mins, col) in enumerate(rows):
        y = 368 + i * 46
        _app_icon(d, 36, y, 32, ic)
        _t(d, 80, y + 1, name, 14, "bold")
        _t(d, 80, y + 18, child, 11, "regular", MUTED)
        _t(d, 356, y + 9, mins, 13, "extrabold", col, "ra")
    _t(d, 22, 580, "Фарзандон", 15, "extrabold")
    _card(d, (22, 606, 370, 740))
    d.ellipse((38 * S, 622 * S, 82 * S, 666 * S), fill=(255, 226, 200))
    _t(d, 60, 644, "Ф", 18, "bold", (244, 128, 54), "mm")
    _t(d, 94, 624, "Фирӯз", 16, "extrabold")
    _t(d, 94, 646, "12 сола · дида шуд ҳозир", 11, "regular", MUTED)
    _pill(d, 290, 630, "Онлайн", MINT)
    _pill(d, 38, 684, "Батарея 64%", MINT)
    _pill(d, 136, 684, "Дар хона", TEAL)
    _nav(d, 0)
    return shrink(img)


def montage(kind):
    """Як кадри монтажи тез: филтри сайтҳо, ҷои бехатар, занг ё SOS."""
    img, d = _new()
    _status(d)
    titles = {"filter": ("Филтри сайтҳо", "globe", PRIMARY, "Барои 10–13 сола", "Сайтҳои калонсолон ва қимор баста"),
              "place": ("Ҷойҳои бехатар", "school", TEAL, "Мактаб · 300 м", "Расидан ва рафтан ба шумо хабар дода мешавад"),
              "call": ("Занг ба Фирӯз", "phone", MINT, "Занги овозӣ", "Бе рақами телефон, тавассути интернет"),
              "sos": ("SOS", "sos", CORAL, "Тугмаи изтирорӣ", "Фарзанд пахш кунад — шумо фавран мефаҳмед")}
    title, ic, col, big, small = titles[kind]
    _t(d, 22, 60, title, 24, "extrabold")
    d.ellipse(((SW / 2 - 90) * S, 190 * S, (SW / 2 + 90) * S, 370 * S), fill=mix(WHITE, col, 0.15))
    d.ellipse(((SW / 2 - 64) * S, 216 * S, (SW / 2 + 64) * S, 344 * S), fill=col)
    if ic == "sos":
        _t(d, SW / 2, 280, "SOS", 40, "black", WHITE, "mm")
    else:
        _icon(d, ic, SW / 2, 280, 60, WHITE)
    _t(d, SW / 2, 420, big, 22, "extrabold", INK, "mm")
    for i, line in enumerate(wrap(d, small, font(14 * S), 300 * S)):
        _t(d, SW / 2, 456 + i * 22, line, 14, "regular", MUTED, "mm")
    d.rounded_rectangle((22 * S, 560 * S, 370 * S, 612 * S), radius=16 * S, fill=col)
    _t(d, SW / 2, 586, "Фаъол", 16, "bold", WHITE, "mm")
    _nav(d, 1)
    return shrink(img)


def info_youtube(bars_p=1.0):
    img, d = _new(WHITE)
    _status(d)
    d.rounded_rectangle((176 * S, 44 * S, 216 * S, 49 * S), radius=3 * S, fill=HAZE)
    _app_icon(d, 22, 64, 54, "youtube")
    _t(d, 88, 66, "YouTube", 22, "extrabold")
    _t(d, 88, 94, "com.google.android.youtube", 10, "regular", MUTED)
    _pill(d, 88, 112, "Кушода", PRIMARY)
    tiles = [("Имрӯз", "45 дақ", PRIMARY), ("Дирӯз", "3 соат", VIOLET), ("7 рӯз ҷамъ", "14 соат", TEAL), ("Миёна дар рӯз", "2 соат", AMBER)]
    for i, (lab, val, col) in enumerate(tiles):
        x = 22 + (i % 2) * 178
        y = 150 + (i // 2) * 74
        d.rounded_rectangle((x * S, y * S, (x + 170) * S, (y + 64) * S), radius=16 * S, fill=mix(WHITE, col, 0.09), outline=mix(WHITE, col, 0.25), width=2 * S)
        _t(d, x + 14, y + 10, val, 20, "extrabold", INK)
        _t(d, x + 14, y + 38, lab, 11, "semibold", MUTED)
    _t(d, 22, 310, "Вақти истифода дар 7 рӯз", 14, "extrabold")
    d.rounded_rectangle((22 * S, 336 * S, 370 * S, 470 * S), radius=16 * S, fill=CLOUD)
    vals = [70, 95, 120, 60, 150, 180, 45]
    days = ["Дш", "Сш", "Чш", "Пш", "Ҷм", "Шб", "Яш"]
    for i, v in enumerate(vals):
        x = 40 + i * 47
        h = 100 * v / 180 * min(1, max(0, bars_p * 1.4 - i * 0.06))
        col = CORAL if v >= 150 else (PRIMARY if i == 6 else mix(PRIMARY, WHITE, 0.4))
        d.rounded_rectangle((x * S, (446 - h) * S, (x + 26) * S, 446 * S), radius=6 * S, fill=col)
        _t(d, x + 13, 452, days[i], 10, "bold" if i == 6 else "semibold", PRIMARY if i == 6 else MUTED, "ma")
    _t(d, 22, 494, "Видеоҳои тамошокарда", 14, "extrabold")
    _t(d, 370, 496, "3 рӯзи охир", 11, "bold", PRIMARY, "ra")
    vids = [("Майнкрафт: хонаи сирри зери об", True, "ҳозир"), ("Гурбаи хандовар ва сагча", True, "4 дақ пеш"),
            ("Топ-10 бозиҳои 2026", False, "1 соат пеш"), ("Челленҷи 24 соат бе хоб", True, "дирӯз 23:40")]
    for i, (title, short, when) in enumerate(vids):
        y = 522 + i * 54
        col = PINK if short else CORAL
        d.rounded_rectangle((22 * S, y * S, 370 * S, (y + 46) * S), radius=12 * S, fill=CLOUD)
        d.rounded_rectangle((32 * S, (y + 8) * S, 62 * S, (y + 38) * S), radius=8 * S, fill=mix(WHITE, col, 0.2))
        _icon(d, "play", 47, y + 23, 16, col)
        _t(d, 72, y + 6, title[:30] + ("…" if len(title) > 30 else ""), 12, "bold")
        _t(d, 72, y + 25, when, 10, "regular", MUTED)
        _pill(d, 312 if short else 318, y + 13, "Shorts" if short else "Видео", col, size=9)
    return shrink(img)


def ai_chat(p=1.0):
    img, d = _new(WHITE)
    _status(d)
    head = dgrad(SW * S, 84 * S, (27, 42, 107), (67, 87, 224))
    img.paste(head, (0, 40 * S))
    d = ImageDraw.Draw(img)
    _logo(img, 18 * S, 54 * S, 52 * S)
    _t(d, 80, 58, "NIGOH AI by Munis", 17, "extrabold", WHITE)
    _t(d, 80, 82, "ML-и худи NIGOH · ҷустуҷӯ бо манбаъ", 10, "medium", (200, 212, 255))
    q = "Фирӯз имрӯз чӣ хел аст?"
    f = font(14 * S, "medium")
    qw = text_w(d, q, f) // S + 28
    d.rounded_rectangle(((370 - qw) * S, 150 * S, 370 * S, 196 * S), radius=18 * S, fill=PRIMARY)
    _t(d, 370 - qw + 14, 162, q, 14, "medium", WHITE)
    answer = ["Ҳолати Фирӯз:", "• Ҷой: дар хона, 5 дақ пеш", "• Батарея: 64%",
              "• Вақти экран: 4 соат 12 дақ", "• NIGOH ML: имрӯз хеле зиёдтар", "  аз одат (одатан ~1 соат 30 дақ)",
              "• Бештар: YouTube Shorts (2 с 40 д)", "", "Пешниҳод: барои YouTube лимити", "1 соат гузорам?"]
    shown = int(len(answer) * min(1, p * 1.3))
    if shown:
        bh = 24 + shown * 22
        d.rounded_rectangle((22 * S, 214 * S, 330 * S, (214 + bh) * S), radius=18 * S, fill=CLOUD)
        for i, line in enumerate(answer[:shown]):
            _t(d, 38, 226 + i * 22, line, 13, "bold" if i == 0 else "regular", INK)
    if p > 0.85:
        y = 214 + 24 + len(answer) * 22 + 14
        d.rounded_rectangle((22 * S, y * S, 200 * S, (y + 40) * S), radius=14 * S, fill=MINT)
        _t(d, 111, y + 20, "Ҳа, гузор", 14, "bold", WHITE, "mm")
        d.rounded_rectangle((210 * S, y * S, 330 * S, (y + 40) * S), radius=14 * S, outline=HAZE, width=2 * S)
        _t(d, 270, y + 20, "Не", 14, "bold", MUTED, "mm")
    d.rounded_rectangle((22 * S, 760 * S, 370 * S, 806 * S), radius=22 * S, fill=CLOUD)
    _t(d, 40, 774, "Ба NIGOH AI нависед...", 13, "regular", MUTED)
    return shrink(img)


def blocked(kind="study"):
    """Экрани пурраи NIGOH ба ҷои барномаи маҳкам (дар телефони фарзанд)."""
    bg = ABYSS
    img, d = _new(bg)
    _status(d, dark=True)
    accent = {"study": (82, 214, 196), "bedtime": (180, 156, 255), "limit": (255, 193, 94)}[kind]
    title = {"study": "Ҳозир вақти дарс аст", "bedtime": "Вақти хоб аст", "limit": "Вақти бозӣ тамом шуд"}[kind]
    body = {"study": "Ҳолати дарсӣ фаъол аст. «Roblox» то охири дарс маҳкам мемонад — аввал дарсҳоро тайёр кун.",
            "bedtime": "Волидайн вақти хобро фаъол кардаанд. «Roblox» то субҳ маҳкам аст. Шаби хуш!",
            "limit": "Вақти имрӯзаи «YouTube», ки волидайн иҷозат дода буданд, тамом шуд."}[kind]
    until = {"study": "Маҳкам то 18:00", "bedtime": "Маҳкам то 07:00", "limit": "Имрӯз: 60 дақ аз 60 дақ"}[kind]
    _t(d, SW / 2, 70, "NIGOH FAMILY", 12, "bold", (152, 160, 188), "mm")
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse(((SW / 2 - 90) * S, 110 * S, (SW / 2 + 90) * S, 290 * S), fill=(*accent, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(30 * S))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.ellipse(((SW / 2 - 66) * S, 134 * S, (SW / 2 + 66) * S, 266 * S), fill=mix(bg, accent, 0.25))
    if kind == "bedtime":
        _moon(d, SW / 2, 200, 70, accent, mix(bg, accent, 0.25))
    elif kind == "study":
        _icon(d, "book", SW / 2, 200, 66, accent)
    else:
        _icon(d, "clock", SW / 2, 200, 66, accent)
    _t(d, SW / 2, 312, title, 24, "extrabold", (232, 235, 247), "mm")
    for i, line in enumerate(wrap(d, body, font(14 * S), 320 * S)):
        _t(d, SW / 2, 350 + i * 22, line, 14, "regular", (152, 160, 188), "mm")
    d.rounded_rectangle((22 * S, 450 * S, 370 * S, 560 * S), radius=22 * S, fill=DUSK, outline=(36, 44, 75), width=2 * S)
    _app_icon(d, 38, 468, 44, "youtube" if kind == "limit" else "roblox")
    _t(d, 94, 470, "YouTube" if kind == "limit" else "Roblox", 17, "bold", (232, 235, 247))
    _t(d, 94, 494, "Муҳофизат аз ҷониби NIGOH Family", 10, "regular", (152, 160, 188))
    d.rounded_rectangle((278 * S, 476 * S, 358 * S, 500 * S), radius=99 * S, fill=mix(bg, accent, 0.3))
    _t(d, 318, 488, "МАҲКАМ", 10, "black", accent, "mm")
    d.ellipse((40 * S, 529 * S, 48 * S, 537 * S), fill=accent)
    _t(d, 56, 524, until, 13, "bold", accent)
    d.rounded_rectangle((22 * S, 590 * S, 370 * S, 646 * S), radius=18 * S, fill=accent)
    _t(d, SW / 2, 618, "Ба экрани асосӣ", 16, "bold", bg, "mm")
    d.rounded_rectangle((22 * S, 658 * S, 370 * S, 712 * S), radius=18 * S, fill=DUSK, outline=(36, 44, 75), width=2 * S)
    _t(d, SW / 2, 685, "Аз волидайн вақт пурсидан", 14, "medium", (232, 235, 247), "mm")
    _t(d, SW / 2, 746, "Зангҳои таъҷилӣ ҳамеша дастрасанд (SOS)", 11, "regular", (152, 160, 188), "mm")
    return shrink(img)


def pin_screen():
    img, d = _new(ABYSS)
    _status(d, dark=True)
    _t(d, SW / 2, 150, "Тасдиқи волидайн", 22, "extrabold", WHITE, "mm")
    for i, line in enumerate(["Барои нест кардани NIGOH Family", "PIN-и волидайн лозим аст"]):
        _t(d, SW / 2, 190 + i * 22, line, 14, "regular", (152, 160, 188), "mm")
    _icon(d, "lock", SW / 2, 290, 60, PRIMARY_DARK)
    for i in range(4):
        x = SW / 2 - 66 + i * 44
        d.ellipse(((x - 9) * S, 371 * S, (x + 9) * S, 389 * S), outline=PRIMARY_DARK, width=3 * S)
    keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "⌫"]
    for i, k in enumerate(keys):
        if not k:
            continue
        cx = SW / 2 + (i % 3 - 1) * 96
        cy = 470 + (i // 3) * 76
        d.ellipse(((cx - 30) * S, (cy - 30) * S, (cx + 30) * S, (cy + 30) * S), fill=DUSK)
        _t(d, cx, cy, k if k != "⌫" else "<", 22, "bold", WHITE, "mm")
    return shrink(img)


def notification(title, body, icon="lock", color=CORAL):
    """Огоҳинома (баннер) — RGBA 380x84."""
    img = Image.new("RGBA", (380 * S, 84 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, 380 * S - 1, 84 * S - 1), radius=20 * S, fill=(255, 255, 255, 250))
    _logo(img, 12 * S, 14 * S, 56 * S)
    d = ImageDraw.Draw(img)
    _t(d, 80, 14, title, 14, "extrabold", INK)
    _t(d, 80, 40, body, 12, "regular", MUTED)
    _t(d, 366, 14, "ҳозир", 10, "regular", MUTED, "ra")
    return shrink(img)


@lru_cache(maxsize=4)
def map_base():
    img, d = _new((236, 240, 232))
    rnd = random.Random(9)
    for _ in range(40):
        x, y = rnd.uniform(0, SW), rnd.uniform(40, SH)
        w, h = rnd.uniform(30, 90), rnd.uniform(30, 80)
        d.rounded_rectangle((x * S, y * S, (x + w) * S, (y + h) * S), radius=6 * S, fill=(224, 228, 220))
    for y in (180, 420, 640):
        d.rectangle((0, y * S, SW * S, (y + 18) * S), fill=WHITE)
    for x in (80, 250):
        d.rectangle((x * S, 40 * S, (x + 18) * S, SH * S), fill=WHITE)
    d.rounded_rectangle((270 * S, 470 * S, 380 * S, 600 * S), radius=10 * S, fill=(196, 230, 196))
    return img


ROUTE = [(110, 690), (110, 520), (110, 430), (200, 430), (259, 430), (259, 300), (259, 200)]


def map_screen(p=0.0):
    img = map_base().copy()
    d = ImageDraw.Draw(img)
    _status(d)
    pts = [(x * S, y * S) for x, y in ROUTE]
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        steps = int(math.hypot(x1 - x0, y1 - y0) / (14 * S))
        for k in range(steps):
            if k % 2 == 0:
                t0, t1 = k / steps, (k + 1) / steps
                d.line((x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1), fill=PRIMARY, width=6 * S)
    # мактаб ва хона
    sx, sy = ROUTE[0]
    d.ellipse(((sx - 22) * S, (sy - 22) * S, (sx + 22) * S, (sy + 22) * S), fill=TEAL)
    _icon(d, "school", sx, sy, 24, WHITE)
    _t(d, sx + 28, sy - 8, "Мактаб", 12, "bold", INK)
    hx, hy = ROUTE[-1]
    d.ellipse(((hx - 22) * S, (hy - 22) * S, (hx + 22) * S, (hy + 22) * S), fill=AMBER)
    _icon(d, "home", hx, hy, 22, WHITE)
    _t(d, hx + 28, hy - 8, "Хона", 12, "bold", INK)
    # нуқтаи фарзанд
    total = sum(math.dist(ROUTE[i], ROUTE[i + 1]) for i in range(len(ROUTE) - 1))
    dist = total * max(0, min(1, p))
    x, y = ROUTE[0]
    for i in range(len(ROUTE) - 1):
        seg = math.dist(ROUTE[i], ROUTE[i + 1])
        if dist <= seg:
            t = dist / seg if seg else 0
            x = ROUTE[i][0] + (ROUTE[i + 1][0] - ROUTE[i][0]) * t
            y = ROUTE[i][1] + (ROUTE[i + 1][1] - ROUTE[i][1]) * t
            break
        dist -= seg
        x, y = ROUTE[i + 1]
    pulse = 10 + 6 * abs(math.sin(p * 20))
    d.ellipse(((x - 14 - pulse) * S, (y - 14 - pulse) * S, (x + 14 + pulse) * S, (y + 14 + pulse) * S), fill=(196, 204, 240))
    d.ellipse(((x - 14) * S, (y - 14) * S, (x + 14) * S, (y + 14) * S), fill=WHITE)
    d.ellipse(((x - 10) * S, (y - 10) * S, (x + 10) * S, (y + 10) * S), fill=PRIMARY)
    _card(d, (22, 52, 370, 120))
    _t(d, 38, 62, "Фирӯз · роҳи бехатар", 15, "extrabold")
    arrived = p >= 0.99
    _t(d, 38, 88, "Ба хона расид ✓".replace(" ✓", "") if arrived else "Дар роҳ · батарея 64%", 12, "bold" if arrived else "regular",
       MINT if arrived else MUTED)
    _nav(d, 2)
    return shrink(img)


def request_screen(approved=False):
    img, d = _new()
    _status(d)
    _t(d, 22, 60, "Дархостҳо", 24, "extrabold")
    _card(d, (22, 110, 370, 470))
    d.ellipse((38 * S, 126 * S, 82 * S, 170 * S), fill=(255, 226, 200))
    _t(d, 60, 148, "Ф", 18, "bold", (244, 128, 54), "mm")
    _t(d, 94, 128, "Фирӯз +15 дақиқа мепурсад", 14, "extrabold")
    _t(d, 94, 150, "Roblox · соати 18:10", 11, "regular", MUTED)
    d.rounded_rectangle((38 * S, 186 * S, 354 * S, 230 * S), radius=14 * S, fill=CLOUD)
    _t(d, 50, 198, "«Модарҷон, дарсҳо тайёр. Иҷозат?»", 13, "medium", INK)
    # акси дафтар
    d.rounded_rectangle((38 * S, 244 * S, 354 * S, 384 * S), radius=14 * S, fill=(250, 250, 244))
    for i in range(6):
        d.line((52 * S, (266 + i * 20) * S, 340 * S, (266 + i * 20) * S), fill=(200, 214, 240), width=2 * S)
    for i, line in enumerate(["12 × 7 = 84", "144 : 12 = 12", "Машқи 5 — тайёр"]):
        _t(d, 60, 254 + i * 30, line, 14, "medium", (40, 60, 140))
    d.ellipse((300 * S, 330 * S, 344 * S, 374 * S), outline=CORAL, width=3 * S)
    _t(d, 322, 352, "5", 22, "black", CORAL, "mm")
    if approved:
        d.rounded_rectangle((38 * S, 404 * S, 354 * S, 452 * S), radius=14 * S, fill=mix(WHITE, MINT, 0.18))
        _icon(d, "check", 70, 428, 18, MINT)
        _t(d, 92, 418, "Тасдиқ шуд · +15 дақ", 15, "bold", MINT)
    else:
        d.rounded_rectangle((38 * S, 404 * S, 230 * S, 452 * S), radius=14 * S, fill=MINT)
        _t(d, 134, 428, "Тасдиқ", 15, "bold", WHITE, "mm")
        d.rounded_rectangle((240 * S, 404 * S, 354 * S, 452 * S), radius=14 * S, outline=HAZE, width=2 * S)
        _t(d, 297, 428, "Рад", 15, "bold", MUTED, "mm")
    _nav(d, 1)
    return shrink(img)


def chat_unread():
    img, d = _new(WHITE)
    _status(d)
    _t(d, 22, 60, "Фирӯз", 20, "extrabold")
    _t(d, 22, 86, "охирин бор 2 соат пеш", 11, "regular", MUTED)
    msgs = ["Фирӯз, хӯрок хӯрдӣ?", "Ба занг ҷавоб деҳ, лутфан", "Дар куҷоӣ?"]
    for i, m in enumerate(msgs):
        f = font(14 * S, "medium")
        w = text_w(d, m, f) // S + 28
        y = 140 + i * 58
        d.rounded_rectangle(((370 - w) * S, y * S, 370 * S, (y + 42) * S), radius=16 * S, fill=PRIMARY)
        _t(d, 370 - w + 14, y + 11, m, 14, "medium", WHITE)
        _t(d, 366, y + 46, "✓ фиристода шуд".replace("✓ ", ""), 9, "regular", MUTED, "ra")
    d.rounded_rectangle((22 * S, 760 * S, 370 * S, 806 * S), radius=22 * S, fill=CLOUD)
    return shrink(img)


def phone(screen: Image.Image, tilt=0.0) -> Image.Image:
    """Экранро дар рамкаи телефон мегузорад (RGBA ~ 430x870)."""
    pad = 14
    w, h = SW + pad * 2, SH + pad * 2
    img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w * S - 1, h * S - 1), radius=56 * S, fill=(20, 22, 30))
    d.rounded_rectangle((3 * S, 3 * S, w * S - 4, h * S - 4), radius=54 * S, outline=(70, 74, 90), width=2 * S)
    scr = screen.resize((SW * S, SH * S), Image.LANCZOS)
    mask = Image.new("L", scr.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr.width - 1, scr.height - 1), radius=44 * S, fill=255)
    img.paste(scr, (pad * S, pad * S), mask)
    d.rounded_rectangle(((w / 2 - 50) * S, (pad + 8) * S, (w / 2 + 50) * S, (pad + 30) * S), radius=99 * S, fill=(10, 10, 14))
    return shrink(img)
