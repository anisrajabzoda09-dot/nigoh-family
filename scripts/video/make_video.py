"""Видеои «Модар ва Фирӯз» — NIGOH Family, бо тоҷикӣ, MP4 (1920x1080, 24 fps).

Истифода:
    python3 scripts/video/make_video.py OUT.mp4 [--preview SECONDS ...]

Ҳамаи қаҳрамонон аз art.character() кашида мешаванд (як рӯй дар ҳамаи саҳнаҳо),
экранҳои телефон аз phone.py. Мусиқӣ ва садоҳо бо numpy сохта мешаванд (бе файлҳои бегона).
"""

from __future__ import annotations

import math
import os
import subprocess
import sys
import wave
from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import art  # noqa: E402
import phone as P  # noqa: E402
from art import (AMBER, CORAL, H, INK, MINT, PRIMARY, PRIMARY_DARK, TEAL, VIOLET, W, WHITE, background, character,
                 ease, ease_back, ease_out, font, mix, night, shadow, text_w, wrap)

FPS = 24
SR = 44100


# ---------------------------------------------------------------- sprite helpers


@lru_cache(maxsize=128)
def phone_sprite(key: str, scale: float = 1.0):
    """Телефон бо соя; key = 'screen:param'."""
    name, _, arg = key.partition(":")
    fn = {
        "splash": lambda: P.splash(float(arg or 1)),
        "pairing": P.pairing,
        "home": lambda: P.home(),
        "home_typical": lambda: P.home("1 соат 10 дақ", typical=True),
        "info": lambda: P.info_youtube(float(arg or 1)),
        "ai": lambda: P.ai_chat(float(arg or 1)),
        "block_study": lambda: P.blocked("study"),
        "block_bed": lambda: P.blocked("bedtime"),
        "pin": P.pin_screen,
        "map": lambda: P.map_screen(float(arg or 0)),
        "request": lambda: P.request_screen(arg == "ok"),
        "chat": P.chat_unread,
        "m_filter": lambda: P.montage("filter"),
        "m_place": lambda: P.montage("place"),
        "m_call": lambda: P.montage("call"),
        "m_sos": lambda: P.montage("sos"),
    }[name]
    img = P.phone(fn())
    if scale != 1.0:
        img = img.resize((int(img.width * scale), int(img.height * scale)), Image.LANCZOS)
    sh, pad = shadow(img, radius=22, offset=(0, 20), alpha=110)
    return sh, pad


def q(x: float, steps: int) -> float:
    """Квантизатсия барои кэш (параметри анимацияи экран)."""
    return round(max(0.0, min(1.0, x)) * steps) / steps


def put(frame: Image.Image, sprite: Image.Image, x: float, y: float, alpha: float = 1.0):
    if alpha <= 0:
        return
    if alpha < 1:
        sprite = sprite.copy()
        sprite.putalpha(sprite.split()[3].point(lambda v: int(v * alpha)))
    frame.alpha_composite(sprite, (int(x), int(y)))


def put_phone(frame, key, cx, cy, t_in=1.0, scale=1.0, alpha=1.0):
    """Телефонро бо лағжиши поён→боло мегузорад; (cx, cy) — маркази телефон."""
    sh, pad = phone_sprite(key, scale)
    k = ease_back(t_in)
    y = cy - sh.height / 2 + (1 - k) * 700
    put(frame, sh, cx - sh.width / 2, y, alpha * min(1, t_in * 3))


def blink_at(t, seed=0):
    """Ҳар ~3.3 сония як мижа задан (0.12 с)."""
    period = 3.3 + (seed % 3) * 0.4
    return (t + seed * 0.7) % period < 0.12


def person(frame, name, expr, x, y, t, scale=1.0, seed=0, dark=False, glow=False, look=(0, 0), flip=False):
    spr = character(name, expr, blink_at(t, seed), look, glow)
    if dark:
        spr = _night(name, expr, blink_at(t, seed), look, glow)
    if scale != 1.0:
        spr = _scaled(spr, scale)
    if flip:
        spr = spr.transpose(Image.FLIP_LEFT_RIGHT)
    bob = math.sin(t * 2.1 + seed) * 4  # нафаскашӣ
    put(frame, spr, x, y + bob)


@lru_cache(maxsize=64)
def _night(name, expr, blink, look, glow):
    return night(character(name, expr, blink, look, glow))


_scale_cache: dict = {}


def _scaled(spr, scale):
    key = (id(spr), scale)
    if key not in _scale_cache:
        _scale_cache[key] = spr.resize((int(spr.width * scale), int(spr.height * scale)), Image.LANCZOS)
    return _scale_cache[key]


def tag(frame, text, t, color=PRIMARY):
    """Нишони функсия дар кунҷи боло-чап: «Функсия: …»."""
    a = ease_out(min(1, t * 2.5))
    d = ImageDraw.Draw(frame)
    f = font(30, "bold")
    w = text_w(d, text, f) + 64
    x = 60 - (1 - a) * 120
    layer = Image.new("RGBA", (w, 64), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle((0, 0, w - 1, 63), radius=32, fill=(*WHITE, 235))
    ld.ellipse((20, 24, 36, 40), fill=color)
    ld.text((46, 31), text, font=f, fill=INK, anchor="lm")
    put(frame, layer, x, 56, a)


def subtitle(frame, speaker, text, t, dur):
    """Субтитр дар поён: номи гӯянда бо ранг ва матни сафед дар қуттии торик."""
    a = min(1, t / 0.25, max(0, dur - t) / 0.25)
    if a <= 0:
        return
    d = ImageDraw.Draw(frame)
    f = font(40, "semibold")
    lines = wrap(d, text, f, 1400)
    sf = font(28, "extrabold")
    colors = {"Модар": (255, 196, 64), "Фирӯз": (255, 150, 90), "Мадина": (255, 150, 200), "Муаллима": (150, 220, 255),
              "Нақл": (180, 196, 255), "NIGOH AI": (82, 214, 196)}
    box_w = max(text_w(d, ln, f) for ln in lines) + 80
    if speaker:
        box_w = max(box_w, text_w(d, speaker, sf) + 80)
    box_h = len(lines) * 54 + (40 if speaker else 0) + 36
    layer = Image.new("RGBA", (box_w, box_h), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle((0, 0, box_w - 1, box_h - 1), radius=26, fill=(8, 11, 24, 205))
    y = 18
    if speaker:
        ld.text((40, y), speaker, font=sf, fill=colors.get(speaker, WHITE))
        y += 40
    for ln in lines:
        style = font(40, "medium") if speaker == "Нақл" else f
        ld.text((40, y), ln, font=style, fill=(245, 246, 252))
        y += 54
    put(frame, layer, (W - box_w) / 2, H - box_h - 48 + (1 - ease_out(a)) * 20, a)


# ---------------------------------------------------------------- scenes
# Ҳар саҳна: (давомнокӣ, функсияи кашидан, субтитрҳо [(аз, то, гӯянда, матн)])


def s1(f, t, d):
    f.alpha_composite(background("bedroom_night", "00:47"))
    person(f, "firuz", "laugh" if int(t * 2) % 3 == 0 else "smile", 620, 430, t, dark=True, glow=True, seed=1)
    # нури телефон дар дасти Фирӯз
    glow = Image.new("RGBA", (360, 220), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.rounded_rectangle((120, 60, 240, 200), radius=16, fill=(20, 22, 30, 255))
    gd.rounded_rectangle((128, 68, 232, 192), radius=10, fill=(120, 180, 255, 255))
    for i in range(3):
        x = 140 + ((int(t * 6) + i * 3) % 9) * 9
        gd.rectangle((x, 100 + i * 24, x + 18, 112 + i * 24), fill=(255, 220, 80, 255))
    put(f, glow, 700, 860)


def s2(f, t, d):
    f.alpha_composite(background("bedroom_night", "00:48"))
    open_k = ease(t / 1.2)
    # дари кушода — рахи нур
    light = Image.new("RGBA", (int(40 + 260 * open_k), H), (255, 220, 150, int(60 * open_k)))
    put(f, light, 1560, 0)
    person(f, "zarina", "worried", 1380, 330, t, dark=True, seed=2)
    expr = "sleepy" if t > 1.0 else "surprised"
    person(f, "firuz", expr, 520, 500, t, dark=True, seed=1)


def s3(f, t, d):
    f.alpha_composite(background("kitchen_morning", "07:40"))
    person(f, "zarina", "smile" if t < 2.6 else "worried", 1080, 300, t, seed=2, look=(-1, 0))
    person(f, "firuz", "sleepy" if t < 3 else "neutral", 380, 380, t, seed=1, look=(0, 1))


def s4(f, t, d):
    f.alpha_composite(background("street"))
    walk = t / d
    x = 200 + walk * 700
    person(f, "firuz", "laugh" if int(t * 1.5) % 2 else "smile", x, 380 + abs(math.sin(t * 7)) * 10, t, seed=1, look=(1, 1))
    # «Shorts» дар телефони дасти Фирӯз — кадри калон дар рост
    shorts = _shorts_phone(t)
    put(f, shorts, 1250, 120 + (1 - ease_out(t / 0.8)) * 500)
    # мошин
    car_x = 2100 - max(0, t - 3.2) * 1400
    if car_x < 2100:
        _car(f, car_x, 760)


@lru_cache(maxsize=16)
def _shorts_frame(i):
    img = Image.new("RGBA", (P.SW * 2, P.SH * 2), (10, 10, 14, 255))
    d = ImageDraw.Draw(img)
    cols = [(255, 90, 120), (90, 160, 255), (255, 190, 70), (120, 220, 140)]
    c = cols[i % 4]
    d.rounded_rectangle((60, 300, P.SW * 2 - 60, 1100), radius=40, fill=mix((20, 20, 30), c, 0.6))
    d.ellipse((P.SW - 120, 560, P.SW + 120, 800), fill=mix(WHITE, c, 0.3))
    d.polygon([(P.SW - 40, 620), (P.SW - 40, 740), (P.SW + 60, 680)], fill=c)
    d.text((60, 1160), ["#челленҷ", "#гурба", "#майнкрафт", "#футбол"][i % 4], font=font(40, "bold"), fill=WHITE)
    d.text((60, 1220), "Shorts · YouTube", font=font(30, "medium"), fill=(200, 200, 210))
    for k in range(4):
        d.ellipse((P.SW * 2 - 110, 900 + k * 120, P.SW * 2 - 50, 960 + k * 120), fill=(60, 60, 70))
    return art.shrink(img)


def _shorts_phone(t):
    i = int(t / 0.9)
    return _cached_phone_shorts(i % 4)


@lru_cache(maxsize=8)
def _cached_phone_shorts(i):
    sh, _ = shadow(P.phone(_shorts_frame(i)), radius=22, offset=(0, 20), alpha=110)
    return sh


def _car(f, x, y):
    car = Image.new("RGBA", (420, 170), (0, 0, 0, 0))
    d = ImageDraw.Draw(car)
    d.rounded_rectangle((0, 50, 420, 140), radius=40, fill=(230, 70, 70))
    d.rounded_rectangle((80, 0, 320, 80), radius=40, fill=(230, 70, 70))
    d.rounded_rectangle((110, 16, 290, 70), radius=20, fill=(180, 220, 255))
    for wx in (90, 330):
        d.ellipse((wx - 34, 106, wx + 34, 170), fill=(30, 30, 36))
        d.ellipse((wx - 14, 126, wx + 14, 154), fill=(160, 160, 170))
    put(f, car, x, y - 60)


def s5(f, t, d):
    f.alpha_composite(background("office"))
    person(f, "zarina", "worried", 260, 330, t, seed=2, look=(1, 1))
    put_phone(f, "chat", 1180, 520, ease_out(t / 0.7))


def s6(f, t, d):
    f.alpha_composite(background("living_evening"))
    person(f, "zarina", "sad" if t < 3.5 else "smile", 780, 320, t, seed=2, look=(-1, 1))
    mx = 300 + ease_out((t - 2.5) / 1.5) * 220 if t > 2.5 else 300
    person(f, "madina", "smile", mx, 520, t, seed=3, look=(1, -1))


def s7(f, t, d):
    f.alpha_composite(background("living_evening"))
    person(f, "zarina", "surprised" if t < 2.2 else "smile", 330, 330, t, seed=2, look=(1, 0))
    put_phone(f, f"splash:{q(t / 3.2, 16)}", 1220, 540, ease_out(t / 0.6))


def s8(f, t, d):
    f.alpha_composite(background("living_evening"))
    person(f, "zarina", "smile", 200, 330, t, seed=2, look=(1, 0))
    person(f, "firuz", "neutral" if t < 2.4 else "smile", 1300, 380, t, seed=1, look=(-1, 0), flip=True)
    put_phone(f, "pairing", 960, 560, ease_out(t / 0.6), scale=0.82)


MONTAGE = ["m_filter", "m_place", "m_call", "m_sos"]


def s9(f, t, d):
    f.alpha_composite(background("plain"))
    _dots(f)
    if t < 3.2:
        put_phone(f, "home", 960, 540, ease_out(t / 0.6))
    else:
        k = min(3, int((t - 3.2) / 0.9))
        for i in range(k + 1):
            x = 330 + i * 420
            put_phone(f, MONTAGE[i], x, 540, ease_out((t - 3.2 - i * 0.9) / 0.4), scale=0.78)
    if t < 3.2:
        tag(f, "Вақти экран ва фаъолияти имрӯз", t, PRIMARY)
    else:
        tag(f, "Филтри сайтҳо · Ҷойҳо · Занг · SOS", t - 3.2, TEAL)


@lru_cache(maxsize=1)
def _dots_layer():
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for y in range(40, H, 60):
        for x in range(40, W, 60):
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(200, 208, 230, 255))
    d.ellipse((-300, -300, 700, 700), fill=(224, 230, 252, 255))
    d.ellipse((1400, 600, 2300, 1500), fill=(220, 244, 240, 255))
    return layer


def _dots(f):
    f.alpha_composite(_dots_layer())


def s10(f, t, d):
    f.alpha_composite(background("plain"))
    _dots(f)
    person(f, "zarina", "surprised" if 1.6 < t < 3.5 else "worried", 180, 360, t, seed=2, look=(1, 0))
    put_phone(f, f"info:{q((t - 0.6) / 1.6, 12)}", 1180, 540, ease_out(t / 0.6))
    tag(f, "Тугмаи «i»: дирӯз, 7 рӯз, видеоҳо", t, VIOLET)


def s11(f, t, d):
    f.alpha_composite(background("plain"))
    _dots(f)
    person(f, "zarina", "neutral" if t < 3 else "smile", 1380, 360, t, seed=2, look=(-1, 0))
    put_phone(f, f"ai:{q((t - 0.8) / 3.5, 10)}", 720, 540, ease_out(t / 0.6))
    tag(f, "NIGOH AI by Munis", t, TEAL)


def s12(f, t, d):
    f.alpha_composite(background("living_evening"))
    blocked = t > 2.0
    person(f, "firuz", "laugh" if not blocked else ("surprised" if t < 4.2 else "sad"), 260, 360, t, seed=1, look=(1, 0))
    if not blocked:
        put(f, _game_phone(t), 1100, 110 + (1 - ease_out(t / 0.6)) * 500)
    else:
        put_phone(f, "block_study", 1310, 540, ease_out((t - 2.0) / 0.35))
        flash = max(0, 1 - (t - 2.0) / 0.4)
        if flash > 0:
            put(f, Image.new("RGBA", (W, H), (255, 255, 255, int(160 * flash))), 0, 0)
    _clock_badge(f, "16:05")
    tag(f, "Вақти дарс: барнома кушода намешавад", t, (82, 214, 196))


@lru_cache(maxsize=1)
def _game_phone_base():
    img = Image.new("RGBA", (P.SW * 2, P.SH * 2), (40, 150, 90, 255))
    d = ImageDraw.Draw(img)
    for i in range(12):
        d.rectangle((i * 70, 1300, i * 70 + 60, 1664), fill=(120, 80, 50))
        d.rectangle((i * 70, 1280, i * 70 + 60, 1310), fill=(90, 200, 90))
    d.text((40, 120), "ROBLOX", font=font(60, "black"), fill=WHITE)
    return img


def _game_phone(t):
    k = int(t * 8) % 8
    return _game_frame(k)


@lru_cache(maxsize=8)
def _game_frame(k):
    img = _game_phone_base().copy()
    d = ImageDraw.Draw(img)
    x = 200 + k * 40
    d.rectangle((x, 1120, x + 120, 1280), fill=(255, 210, 60))
    d.rectangle((x + 20, 1060, x + 100, 1130), fill=(250, 220, 180))
    d.text((480, 140), f"{120 + k * 5} хол", font=font(50, "bold"), fill=(255, 230, 90))
    sh, _ = shadow(P.phone(art.shrink(img)), radius=22, offset=(0, 20), alpha=110)
    return sh


def _clock_badge(f, txt):
    layer = Image.new("RGBA", (200, 70), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle((0, 0, 199, 69), radius=35, fill=(8, 11, 24, 200))
    d.text((100, 35), txt, font=font(34, "bold"), fill=WHITE, anchor="mm")
    put(f, layer, W - 260, 60)


def s13(f, t, d):
    f.alpha_composite(background("bedroom_night", "22:30"))
    if t < 3.4:
        person(f, "firuz", "angry_soft" if t < 1.5 else "neutral", 300, 430, t, dark=True, glow=True, seed=1)
        put_phone(f, "block_bed", 1320, 540, ease_out(t / 0.5))
        tag(f, "Вақти хоб", t, (180, 156, 255))
    else:
        k = t - 3.4
        person(f, "firuz", "surprised", 300, 430, t, dark=True, glow=True, seed=1)
        put_phone(f, "pin", 1320, 540, ease_out(k / 0.5))
        note = _note("Фирӯз барномаи маҳкамро нест кард", "Roblox · ҳозир")
        put(f, note, 760, 40 + (1 - ease_back(min(1, k / 0.5))) * -200)
        tag(f, "Огоҳӣ ва PIN-и волидайн", k, CORAL)


@lru_cache(maxsize=8)
def _note(title, body):
    n = P.notification(title, body)
    n = n.resize((n.width * 2, n.height * 2), Image.LANCZOS)
    sh, _ = shadow(n, radius=18, offset=(0, 12), alpha=120)
    return sh


def s14(f, t, d):
    f.alpha_composite(background("street"))
    walk = t / d
    person(f, "firuz_school", "smile", 120 + walk * 260, 380 + abs(math.sin(t * 7)) * 8, t, seed=1, look=(1, 0), scale=0.85)
    put_phone(f, f"map:{q((t - 0.5) / (d - 1.6), 60)}", 1330, 540, ease_out(t / 0.6))
    tag(f, "Харита ва роҳи бехатар", t, TEAL)


def s15(f, t, d):
    f.alpha_composite(background("office"))
    person(f, "zarina", "smile" if t > 3.6 else "neutral", 220, 330, t, seed=2, look=(1, 1))
    put_phone(f, "request:ok" if t > 4.2 else "request", 1240, 540, ease_out(t / 0.6))
    tag(f, "Дархости вақти иловагӣ", t, MINT)
    if t > 4.2:
        _confetti(f, t - 4.2)


def _confetti(f, k):
    d = ImageDraw.Draw(f)
    rnd = np.random.default_rng(4)
    for i in range(40):
        x0 = 1240 + rnd.uniform(-260, 260)
        vy = rnd.uniform(200, 420)
        x = x0 + math.sin(k * 3 + i) * 30
        y = 260 + k * vy - 80
        col = [MINT, AMBER, PRIMARY, CORAL, VIOLET][i % 5]
        if y < H:
            d.rectangle((x, y, x + 14, y + 8), fill=col)


def s16(f, t, d):
    f.alpha_composite(background("classroom"))
    person(f, "teacher", "happy", 1260, 300, t, seed=4, look=(-1, 0))
    person(f, "firuz_school", "smile" if t < 2.4 else "laugh", 320, 380, t, seed=1, look=(1, -1))
    if t > 1.4:
        k = ease_back((t - 1.4) / 0.5)
        star = Image.new("RGBA", (240, 240), (0, 0, 0, 0))
        sd = ImageDraw.Draw(star)
        sd.ellipse((10, 10, 230, 230), fill=(255, 255, 255, 255), outline=CORAL, width=10)
        sd.text((120, 120), "5", font=font(150, "black"), fill=CORAL, anchor="mm")
        sz = max(1, int(240 * k))
        put(f, star.resize((sz, sz)), 900 - sz / 2, 300 - sz / 2)


def s17(f, t, d):
    f.alpha_composite(background("dinner"))
    _table(f)
    person(f, "zarina", "smile" if t < 4 else "happy", 1140, 290, t, seed=2, look=(-1, 0), scale=0.95)
    person(f, "firuz", "worried" if t < 3.2 else "smile", 560, 330, t, seed=1, look=(1, 0), scale=0.95)
    person(f, "madina", "laugh" if t > 4 else "smile", 860, 470, t, seed=3, scale=0.8)
    _table(f, front=True)


@lru_cache(maxsize=2)
def _table_layer(front):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if front:
        d.rounded_rectangle((180, 860, 1740, 1120), radius=40, fill=(245, 236, 220, 255))
        d.rectangle((180, 860, 1740, 880), fill=(220, 60, 70, 255))
        for i, x in enumerate((420, 760, 1100, 1440)):
            d.ellipse((x - 110, 900, x + 110, 980), fill=(255, 255, 255, 255))
            d.ellipse((x - 80, 910, x + 80, 970), fill=[(220, 150, 80), (240, 200, 120), (200, 90, 70), (150, 190, 100)][i])
        d.ellipse((880, 980, 1040, 1060), fill=(214, 160, 90, 255))  # нон
        d.ellipse((910, 995, 1010, 1045), fill=(240, 200, 140, 255))
    return layer


def _table(f, front=False):
    if front:
        f.alpha_composite(_table_layer(True))


def s18(f, t, d):
    f.alpha_composite(background("dinner"))
    person(f, "zarina", "happy", 240, 320, t, seed=2, look=(1, 0))
    put_phone(f, "home_typical", 1240, 540, ease_out(t / 0.6))
    tag(f, "NIGOH ML: имрӯз мисли одат", t, TEAL)


def s19(f, t, d):
    f.alpha_composite(background("end"))
    k = ease_back(min(1, t / 0.8))
    size = max(2, int(260 * k))
    lg = P.logo_img().resize((size, size), Image.LANCZOS)
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse((0, 0, size - 1, size - 1), fill=255)
    halo = Image.new("RGBA", (size + 120, size + 120), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((0, 0, size + 119, size + 119), fill=(142, 157, 255, 60))
    put(f, halo, W / 2 - size / 2 - 60, 300 - size / 2 - 60)
    lgm = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    lgm.paste(lg, (0, 0), m)
    put(f, lgm, W / 2 - size / 2, 300 - size / 2)
    d = ImageDraw.Draw(f)
    a = ease(min(1, max(0, (t - 0.6) / 0.6)))
    d.text((W / 2, 520), "NIGOH Family", font=font(96, "extrabold"), fill=mix((16, 24, 64), WHITE, a), anchor="mm")
    b = ease(min(1, max(0, (t - 1.2) / 0.6)))
    d.text((W / 2, 610), "Оромии дили волидайн", font=font(48, "medium"), fill=mix((16, 24, 64), (220, 226, 245), b), anchor="mm")
    c = ease(min(1, max(0, (t - 1.8) / 0.6)))
    if c > 0:
        btn = Image.new("RGBA", (620, 100), (0, 0, 0, 0))
        bd = ImageDraw.Draw(btn)
        bd.rounded_rectangle((0, 0, 619, 99), radius=50, fill=(67, 87, 224, 255))
        bd.text((310, 50), "Боргирӣ барои Android", font=font(38, "bold"), fill=WHITE, anchor="mm")
        put(f, btn, W / 2 - 310, 700, c)
        d.text((W / 2, 870), "nigoh.family.tj", font=font(44, "bold"), fill=mix((16, 24, 64), (82, 214, 196), c), anchor="mm")
        d.text((W / 2, 940), "NIGOH AI by Munis", font=font(28, "semibold"), fill=mix((16, 24, 64), (152, 160, 188), c), anchor="mm")


SCENES = [
    (5.0, s1, [(0.6, 4.8, "Модар", "Фирӯз, вақти хоб аст!")]),
    (5.0, s2, [(0.4, 2.2, "Фирӯз", "Хоб ҳастам, модарҷон…"), (2.4, 4.8, "Модар", "Боз…")]),
    (6.0, s3, [(0.4, 2.8, "Модар", "Дарсҳоят тайёр аст?"), (3.0, 5.8, "Фирӯз", "Ҳа, ҳа…")]),
    (6.0, s4, [(0.6, 5.8, "Нақл", "Дар роҳи мактаб — боз Shorts. Атрофро намебинад.")]),
    (6.0, s5, [(0.4, 5.8, "Модар", "Намедонам, ки куҷост. Намедонам, ки чӣ тамошо мекунад.")]),
    (7.0, s6, [(0.6, 3.2, "Нақл", "Дафтари холӣ. Модари хаста."), (3.6, 6.8, "Мадина", "Модарҷон, ман NIGOH Family-ро дидам!")]),
    (6.0, s7, [(1.0, 5.8, "Модар", "На манъ кардан. Фаҳмидан.")]),
    (5.0, s8, [(0.4, 4.8, "Модар", "Ин барои ҳар дуи мост, Фирӯз.")]),
    (7.0, s9, [(0.4, 3.0, "Модар", "Ҳоло ман мебинам, на тахмин мекунам."), (3.4, 6.8, "Нақл", "Филтри сайтҳо, ҷойҳои бехатар, занг ва SOS — дар як барнома.")]),
    (6.0, s10, [(0.4, 5.8, "Модар", "Дирӯз се соат Shorts… Ман бехабар будам.")]),
    (6.0, s11, [(0.4, 2.8, "Модар", "Фирӯз имрӯз чӣ хел аст?"), (3.0, 5.8, "NIGOH AI", "Имрӯз хеле зиёдтар аз одат. Лимити 1 соат гузорам?")]),
    (7.0, s12, [(0.2, 1.9, "Нақл", "Соати 16:05 — вақти дарс."), (2.4, 6.8, "Фирӯз", "Вой… вақти дарс? Садои бозӣ ҳам хомӯш шуд!")]),
    (7.0, s13, [(0.4, 3.2, "Нақл", "Шаб. Бозӣ маҳкам — вақти хоб."), (3.6, 6.8, "Нақл", "Фирӯз бозиро нест кард — модар фавран медонад. NIGOH-ро бе PIN нест карда намешавад.")]),
    (7.0, s14, [(0.6, 6.8, "Модар", "Ва бори аввал ман нигарон нашудам. Ба хона расид.")]),
    (8.0, s15, [(0.4, 3.8, "Фирӯз", "Модарҷон, дарсҳо тайёр. +15 дақиқа иҷозат?"), (4.4, 7.8, "Модар", "Офарин, писарам. Иҷозат!")]),
    (6.0, s16, [(1.0, 5.8, "Муаллима", "Офарин, Фирӯз! Панҷ!")]),
    (8.0, s17, [(0.6, 3.6, "Фирӯз", "Модарҷон, бубахшед."), (4.0, 7.8, "Модар", "Ман туро дӯст медорам, писарам.")]),
    (5.0, s18, [(0.4, 4.8, "Модар", "Телефон монд. Вале мо боз ҳамдигарро мешунавем.")]),
    (7.0, s19, []),
]

FADE = 0.35


def timeline():
    starts, t = [], 0.0
    for dur, _, _ in SCENES:
        starts.append(t)
        t += dur
    return starts, t


def render_scene(i, t):
    dur, fn, subs = SCENES[i]
    frame = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    fn(frame, t, dur)
    for a, b, who, txt in subs:
        if a <= t <= b:
            subtitle(frame, who, txt, t - a, b - a)
    return frame


def frame_at(T):
    starts, total = timeline()
    i = max(k for k, s in enumerate(starts) if s <= T) if T < total else len(SCENES) - 1
    t = T - starts[i]
    img = render_scene(i, t)
    # гузариш: ибтидои саҳна аз кадри охири саҳнаи пешина ҳамвор омехта мешавад
    if i > 0 and t < FADE:
        prev = render_scene(i - 1, SCENES[i - 1][0] - 0.001)
        img = Image.blend(prev, img, ease(t / FADE))
    if T < 0.5:
        img = Image.blend(Image.new("RGBA", (W, H), (0, 0, 0, 255)), img, T / 0.5)
    if T > total - 0.6:
        img = Image.blend(img, Image.new("RGBA", (W, H), (0, 0, 0, 255)), min(1, (T - (total - 0.6)) / 0.6))
    return img.convert("RGB")


# ---------------------------------------------------------------- audio


def note_freq(n):
    return 440.0 * 2 ** ((n - 69) / 12)


CHORDS = {"Am": [57, 60, 64], "F": [53, 57, 60], "C": [48, 52, 55, 60], "E": [52, 56, 59], "G": [55, 59, 62],
          "Dm": [50, 53, 57]}


def synth(total):
    n = int(total * SR) + SR
    out = np.zeros(n)
    tt = np.arange(n) / SR

    def pad(start, dur, notes, vol):
        a, b = int(start * SR), int((start + dur) * SR)
        seg = tt[a:b] - start
        env = np.minimum(1, seg / 1.2) * np.minimum(1, (dur - seg) / 1.2)
        s = sum(np.sin(2 * np.pi * note_freq(m) * seg) + 0.5 * np.sin(2 * np.pi * note_freq(m) * 1.003 * seg) for m in notes)
        out[a:b] += vol * env * s / len(notes)

    def pluck(start, m, vol, length=1.2):
        a = int(start * SR)
        b = min(n, a + int(length * SR))
        seg = tt[a:b] - start
        env = np.exp(-seg * 4.5) * np.minimum(1, seg / 0.005)
        f = note_freq(m)
        s = np.sin(2 * np.pi * f * seg) + 0.4 * np.sin(4 * np.pi * f * seg) + 0.15 * np.sin(6 * np.pi * f * seg)
        out[a:b] += vol * env * s

    def blip(start, f, vol, length=0.09, square=True):
        a = int(start * SR)
        b = min(n, a + int(length * SR))
        seg = tt[a:b] - start
        wave_ = np.sign(np.sin(2 * np.pi * f * seg)) if square else np.sin(2 * np.pi * f * seg)
        out[a:b] += vol * wave_ * np.exp(-seg * 20)

    def whoosh(start, vol=0.08):
        a = int(start * SR)
        b = min(n, a + int(0.5 * SR))
        seg = tt[a:b] - start
        noise = np.random.default_rng(int(start * 10)).standard_normal(b - a)
        noise = np.convolve(noise, np.ones(40) / 40, mode="same")
        out[a:b] += vol * noise * np.sin(np.pi * seg / 0.5)

    starts, _ = timeline()
    p2, p3 = starts[6], starts[15]
    # Қисми 1: минори ором
    prog1 = ["Am", "F", "C", "E"]
    t = 0.0
    k = 0
    while t < p2:
        ch = prog1[k % 4]
        pad(t, min(4.0, p2 - t), CHORDS[ch], 0.10)
        pluck(t + 0.5, CHORDS[ch][-1] + 12, 0.07)
        pluck(t + 2.5, CHORDS[ch][0] + 12, 0.05)
        t += 4.0
        k += 1
    # садоҳои бозӣ (саҳнаи 1)
    for i in range(30):
        blip(0.3 + i * 0.15, [660, 880, 990, 1320][i % 4], 0.035)
    # Қисми 2: мажори равшан бо арпеджио
    prog2 = ["C", "G", "Am", "F"]
    beat = 60 / 100
    t, k = p2, 0
    while t < p3:
        ch = prog2[k % 4]
        dur = min(beat * 8, p3 - t)
        pad(t, dur, CHORDS[ch], 0.07)
        for j in range(8):
            if t + j * beat / 1 < p3:
                pluck(t + j * beat, CHORDS[ch][j % len(CHORDS[ch])] + 12 + (12 if j % 4 == 3 else 0), 0.05, 0.6)
        t += beat * 8
        k += 1
    # бозӣ дар саҳнаи 12 то лаҳзаи маҳкам — баъд қатъ
    s12 = starts[11]
    for i in range(12):
        blip(s12 + 0.2 + i * 0.15, [660, 990, 880, 1320][i % 4], 0.04)
    blip(s12 + 2.0, 220, 0.06, 0.25, square=False)
    # огоҳинома ва тасдиқ
    for at in (starts[12] + 3.4, starts[14] + 0.3):
        pluck(at, 88, 0.12, 0.6)
        pluck(at + 0.12, 93, 0.12, 0.8)
    for at in (starts[14] + 4.2,):
        for j, m in enumerate((84, 88, 91, 96)):
            pluck(at + j * 0.08, m, 0.10, 0.9)
    # Қисми 3: гарм
    prog3 = ["F", "C", "G", "C"]
    t, k = p3, 0
    end = timeline()[1]
    while t < end:
        ch = prog3[k % 4]
        pad(t, min(4.0, end - t), CHORDS[ch], 0.10)
        mel = {"F": [72, 69, 72], "C": [76, 72, 67], "G": [74, 71, 67], "C2": [72, 76, 79]}[ch if not (ch == "C" and k == 3) else "C2"]
        for j, m in enumerate(mel):
            pluck(t + j * 1.2 + 0.2, m, 0.06, 1.4)
        t += 4.0
        k += 1
    # «вуш» дар ҳар гузариш
    for s in starts[1:]:
        whoosh(s - 0.15, 0.03)
    # охир: аккорди логотип
    for j, m in enumerate((60, 64, 67, 72, 76)):
        pluck(starts[18] + 0.3 + j * 0.06, m, 0.09, 2.5)
    # хомӯшшавии охир
    fade = int(1.2 * SR)
    total_n = int(end * SR)
    out[total_n - fade:total_n] *= np.linspace(1, 0, fade)
    out = out[:total_n]
    out /= max(1e-6, np.max(np.abs(out))) / 0.8
    stereo = np.stack([out, np.roll(out, 220)], axis=1)
    return (stereo * 32767).astype(np.int16)


def write_wav(path, data):
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# ---------------------------------------------------------------- main


def main():
    out = sys.argv[1]
    if "--preview" in sys.argv:
        times = [float(x) for x in sys.argv[sys.argv.index("--preview") + 1:]]
        for T in times:
            frame_at(T).resize((960, 540), Image.LANCZOS).save(f"{out}_{T:06.2f}.png")
        return
    _, total = timeline()
    wav = out + ".wav"
    write_wav(wav, synth(total))
    n = int(total * FPS)
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
           "-i", "-", "-i", wav, "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p",
           "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart",
           "-metadata", "title=NIGOH Family — Модар ва Фирӯз", "-metadata", "language=tgk", out]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for k in range(n):
        proc.stdin.write(frame_at(k / FPS).tobytes())
        if k % (FPS * 10) == 0:
            print(f"{k / FPS:5.1f}s / {total:.1f}s", flush=True)
    proc.stdin.close()
    proc.wait()
    os.remove(wav)
    print("done", out)


if __name__ == "__main__":
    main()
