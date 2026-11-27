"""Рассомии видеои NIGOH: ҳарфҳо, ёварҳо, қаҳрамонон ва заминаҳо (PIL, 2x суперсэмплинг).

Ҳар қаҳрамон аз як функсия бо параметрҳои собит кашида мешавад — рӯй, мӯй ва либос
дар ҳамаи саҳнаҳо якхелаанд; танҳо ифода (табассум, ғам, хоб ...) иваз мешавад.
"""

from __future__ import annotations

import math
import random
from functools import lru_cache

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
SS = 2  # суперсэмплинг: расм дар 2x кашида, баъд хурд карда мешавад (кунҷҳои ҳамвор)

FONT_DIR = "/usr/share/fonts/truetype/noto/"
_WEIGHTS = {
    "regular": "NotoSans-Regular.ttf",
    "medium": "NotoSans-Medium.ttf",
    "semibold": "NotoSans-SemiBold.ttf",
    "bold": "NotoSans-Bold.ttf",
    "extrabold": "NotoSans-ExtraBold.ttf",
    "black": "NotoSans-Black.ttf",
}

# Палитраи NIGOH 3
NAVY = (11, 18, 48)
ABYSS = (8, 11, 20)
MIDNIGHT = (15, 20, 36)
DUSK = (23, 30, 53)
INDIGO = (36, 44, 75)
PRIMARY = (67, 87, 224)
PRIMARY_DARK = (142, 157, 255)
TEAL = (12, 159, 148)
MINT = (25, 184, 138)
AMBER = (255, 176, 32)
CORAL = (229, 72, 77)
PINK = (236, 72, 153)
VIOLET = (124, 92, 255)
MIST = (243, 245, 251)
CLOUD = (233, 237, 248)
HAZE = (217, 223, 238)
INK = (14, 20, 40)
MUTED = (91, 99, 128)
WHITE = (255, 255, 255)


@lru_cache(maxsize=256)
def font(size: int, weight: str = "regular") -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_DIR + _WEIGHTS[weight], size)


def rgba(color, alpha=255):
    return (*color[:3], alpha)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def ease(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def ease_out(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def ease_back(t: float) -> float:
    t = max(0.0, min(1.0, t))
    c1, c3 = 1.70158, 2.70158
    return 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2


def canvas(w, h, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (w * SS, h * SS), color)


def shrink(img: Image.Image) -> Image.Image:
    return img.resize((img.width // SS, img.height // SS), Image.LANCZOS)


def vgrad(w, h, top, bottom):
    """Градиенти амудӣ (ҳаҷми воқеӣ, на 2x)."""
    g = Image.new("RGB", (1, 256))
    for y in range(256):
        g.putpixel((0, y), mix(top, bottom, y / 255))
    return g.resize((w, h), Image.BILINEAR).convert("RGBA")


def dgrad(w, h, a, b):
    """Градиенти диагоналӣ."""
    g = Image.new("RGB", (256, 256))
    px = g.load()
    for y in range(256):
        for x in range(256):
            px[x, y] = mix(a, b, (x + y) / 510)
    return g.resize((w, h), Image.BILINEAR).convert("RGBA")


def text_w(d: ImageDraw.ImageDraw, s: str, f) -> int:
    return int(d.textlength(s, font=f))


def wrap(d, s, f, max_w):
    words, lines, cur = s.split(), [], ""
    for word in words:
        trial = (cur + " " + word).strip()
        if text_w(d, trial, f) <= max_w or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def shadow(img: Image.Image, radius=24, offset=(0, 18), alpha=90):
    """Сояи мулоим зери спрайт (андозаи спрайт + ҳошия)."""
    pad = radius * 3
    base = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), (0, 0, 0, 0))
    mask = img.split()[3].point(lambda v: v * alpha // 255)
    sh = Image.new("RGBA", img.size, (5, 10, 30, 255))
    sh.putalpha(mask)
    base.paste(sh, (pad + offset[0], pad + offset[1]), sh)
    base = base.filter(ImageFilter.GaussianBlur(radius))
    base.alpha_composite(img, (pad, pad))
    return base, pad


# ---------------------------------------------------------------- characters

SKIN = (236, 196, 160)
SKIN_SHADE = (219, 172, 135)
BLUSH = (240, 150, 140)

CHARACTERS = {
    # Модар — Зарина: мӯйи қаҳваранги торик дар гиреҳ, либоси кабуди равшан бо нақши миллӣ.
    "zarina": dict(skin=(232, 190, 152), hair=(58, 36, 26), cloth=(98, 140, 226), trim=(255, 196, 64),
                   face_w=200, face_h=236, style="bun", eye=(70, 44, 30), age="adult"),
    # Фирӯз — 12-сола: мӯйи сиёҳи парешон, ҳудии норинҷӣ.
    "firuz": dict(skin=(236, 196, 160), hair=(28, 24, 26), cloth=(244, 128, 54), trim=(255, 255, 255),
                  face_w=196, face_h=214, style="messy", eye=(52, 34, 24), age="kid"),
    # Фирӯз дар либоси мактабӣ (ҳамон рӯй, либоси дигар).
    "firuz_school": dict(skin=(236, 196, 160), hair=(28, 24, 26), cloth=(245, 247, 252), trim=(36, 48, 96),
                         face_w=196, face_h=214, style="messy", eye=(52, 34, 24), age="kid", tie=True),
    # Мадина — хоҳари 8-сола: ду гесӯ, куртаи гулобӣ.
    "madina": dict(skin=(240, 202, 168), hair=(46, 30, 24), cloth=(242, 120, 168), trim=(255, 226, 120),
                   face_w=176, face_h=190, style="braids", eye=(60, 38, 26), age="kid"),
    # Муаллима: айнак, кости хокистарӣ.
    "teacher": dict(skin=(226, 186, 150), hair=(70, 50, 40), cloth=(110, 118, 140), trim=(240, 240, 245),
                    face_w=198, face_h=232, style="short", eye=(60, 40, 30), age="adult", glasses=True),
}

EXPRESSIONS = ("smile", "happy", "neutral", "sad", "worried", "sleepy", "surprised", "angry_soft", "laugh", "closed")


def character(name: str, expr: str = "neutral", blink: bool = False, look=(0, 0), glow=None) -> Image.Image:
    """Нимқади қаҳрамон (сар ва китфҳо), RGBA, андозаи воқеӣ ~ 520x620."""
    return _character(name, expr, blink, look, glow)


@lru_cache(maxsize=256)
def _character(name, expr, blink, look, glow):
    c = CHARACTERS[name]
    w, h = 520, 640
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    s = SS
    cx = w * s // 2
    fw, fh = c["face_w"] * s, c["face_h"] * s
    top = 90 * s if c["age"] == "adult" else 120 * s
    face = (cx - fw // 2, top, cx + fw // 2, top + fh)
    skin, hair, cloth, trim = c["skin"], c["hair"], c["cloth"], c["trim"]
    shade = mix(skin, (150, 100, 80), 0.18)

    # Мӯйи пушти сар
    if c["style"] == "bun":
        d.ellipse((cx - 70 * s, top - 70 * s, cx + 70 * s, top + 60 * s), fill=hair)
        d.ellipse((face[0] - 26 * s, top - 18 * s, face[2] + 26 * s, top + fh * 0.75), fill=hair)
    elif c["style"] == "braids":
        for side in (-1, 1):
            bx = cx + side * (fw // 2 + 6 * s)
            for i in range(6):
                y = top + fh * 0.45 + i * 34 * s
                d.ellipse((bx - 24 * s, y, bx + 24 * s, y + 42 * s), fill=hair)
            d.ellipse((bx - 18 * s, top + fh * 0.45 + 196 * s, bx + 18 * s, top + fh * 0.45 + 226 * s), fill=trim)
        d.ellipse((face[0] - 20 * s, top - 22 * s, face[2] + 20 * s, top + fh * 0.7), fill=hair)
    elif c["style"] == "short":
        d.ellipse((face[0] - 24 * s, top - 26 * s, face[2] + 24 * s, top + fh * 0.62), fill=hair)
    else:
        d.ellipse((face[0] - 18 * s, top - 24 * s, face[2] + 18 * s, top + fh * 0.55), fill=hair)

    # Бадан ва китфҳо
    neck_w = 64 * s if c["age"] == "adult" else 56 * s
    body_top = face[3] - 30 * s
    d.rounded_rectangle((cx - neck_w // 2, face[3] - 50 * s, cx + neck_w // 2, body_top + 70 * s), radius=20 * s, fill=shade)
    sh_w = 470 * s if c["age"] == "adult" else 430 * s
    d.rounded_rectangle((cx - sh_w // 2, body_top + 40 * s, cx + sh_w // 2, h * s + 200 * s), radius=150 * s, fill=cloth)
    if name.startswith("firuz") and not c.get("tie"):
        # ҳудӣ: капюшон ва ресмонҳо
        d.arc((cx - 150 * s, body_top - 10 * s, cx + 150 * s, body_top + 150 * s), 200, 340, fill=mix(cloth, (0, 0, 0), 0.15), width=26 * s)
        for side in (-1, 1):
            d.line((cx + side * 40 * s, body_top + 90 * s, cx + side * 46 * s, body_top + 200 * s), fill=trim, width=7 * s)
            d.ellipse((cx + side * 46 * s - 8 * s, body_top + 196 * s, cx + side * 46 * s + 8 * s, body_top + 212 * s), fill=trim)
    elif c.get("tie"):
        d.polygon([(cx - 70 * s, body_top + 44 * s), (cx, body_top + 120 * s), (cx + 70 * s, body_top + 44 * s)], fill=WHITE)
        d.polygon([(cx - 16 * s, body_top + 70 * s), (cx + 16 * s, body_top + 70 * s), (cx + 10 * s, body_top + 230 * s),
                   (cx, body_top + 250 * s), (cx - 10 * s, body_top + 230 * s)], fill=trim)
        for side in (-1, 1):
            d.polygon([(cx + side * 70 * s, body_top + 44 * s), (cx + side * 200 * s, body_top + 90 * s),
                       (cx + side * 120 * s, h * s)], fill=mix(trim, (0, 0, 0), 0.1))
    else:
        # нақши миллӣ дар гиребон
        d.arc((cx - 90 * s, body_top + 10 * s, cx + 90 * s, body_top + 130 * s), 20, 160, fill=trim, width=12 * s)
        for i in range(7):
            ang = math.radians(30 + i * 20)
            px = cx + math.cos(ang) * 90 * s
            py = body_top + 70 * s + math.sin(ang) * 60 * s
            d.ellipse((px - 7 * s, py - 7 * s, px + 7 * s, py + 7 * s), fill=mix(trim, (200, 60, 60), 0.4))
        if c["age"] == "kid":
            for i in range(9):
                x = cx - 170 * s + i * 42 * s
                y = body_top + 200 * s + (i % 2) * 40 * s
                d.ellipse((x, y, x + 24 * s, y + 24 * s), fill=trim)

    # Гӯшҳо
    for side in (-1, 1):
        ex = cx + side * (fw // 2 - 4 * s)
        d.ellipse((ex - 22 * s, top + fh * 0.42, ex + 22 * s, top + fh * 0.62), fill=shade)
    # Рӯй
    d.ellipse(face, fill=skin)
    # Мӯйи пешонӣ
    if c["style"] == "messy":
        d.ellipse((face[0] - 6 * s, top - 40 * s, face[2] + 6 * s, top + fh * 0.30), fill=hair)
        d.polygon([(cx + 10 * s, top - 30 * s), (cx + 60 * s, top - 64 * s), (cx + 50 * s, top - 10 * s)], fill=hair)
        for i in range(5):  # тори мӯй дар пешонӣ
            x = face[0] + 30 * s + i * (fw - 60 * s) / 4
            d.polygon([(x - 26 * s, top + fh * 0.18), (x + 26 * s, top + fh * 0.18), (x + 6 * s, top + fh * 0.31)], fill=hair)
    elif c["style"] in ("bun", "short", "braids"):
        d.chord((face[0] - 6 * s, top - 30 * s, face[2] + 6 * s, top + fh * 0.55), 180, 360, fill=hair)
        d.polygon([(cx - 4 * s, top - 10 * s), (face[0] + 10 * s, top + fh * 0.34), (face[0] - 8 * s, top + fh * 0.2)], fill=hair)
        d.polygon([(cx + 4 * s, top - 10 * s), (face[2] - 30 * s, top + fh * 0.26), (face[2] + 8 * s, top + fh * 0.2)], fill=hair)

    _face(d, c, face, expr, blink, look, s)

    if c.get("glasses"):
        ey = top + fh * 0.5
        for side in (-1, 1):
            gx = cx + side * fw * 0.2
            d.rounded_rectangle((gx - 34 * s, ey - 26 * s, gx + 34 * s, ey + 24 * s), radius=14 * s, outline=(40, 40, 50), width=5 * s)
        d.line((cx - 12 * s, ey - 4 * s, cx + 12 * s, ey - 4 * s), fill=(40, 40, 50), width=5 * s)

    out = shrink(img)
    if glow:
        # нури кабуди телефон ба рӯй (шаб)
        layer = Image.new("RGBA", out.size, (0, 0, 0, 0))
        gd = ImageDraw.Draw(layer)
        gd.ellipse((60, 160, 460, 520), fill=(90, 150, 255, 90))
        layer = layer.filter(ImageFilter.GaussianBlur(50))
        mask = out.split()[3]
        tint = Image.new("RGBA", out.size, (0, 0, 0, 0))
        tint.paste(layer, (0, 0), mask)
        out = Image.alpha_composite(out, tint)
    return out


def _face(d, c, face, expr, blink, look, s):
    x0, y0, x1, y1 = face
    fw, fh = x1 - x0, y1 - y0
    cx = (x0 + x1) / 2
    ey = y0 + fh * 0.5
    eye_dx = fw * 0.2
    lx, ly = look[0] * 6 * s, look[1] * 4 * s
    closed = blink or expr in ("sleepy", "closed", "laugh")
    for side in (-1, 1):
        ex = cx + side * eye_dx
        if closed:
            if expr == "laugh":
                d.arc((ex - 22 * s, ey - 10 * s, ex + 22 * s, ey + 22 * s), 200, 340, fill=(50, 34, 28), width=6 * s)
            else:
                d.arc((ex - 22 * s, ey - 18 * s, ex + 22 * s, ey + 12 * s), 20, 160, fill=(50, 34, 28), width=6 * s)
            continue
        r = 22 * s if expr != "surprised" else 26 * s
        d.ellipse((ex - r, ey - r * 1.1, ex + r, ey + r * 1.1), fill=WHITE)
        ir = 14 * s
        d.ellipse((ex - ir + lx, ey - ir + ly, ex + ir + lx, ey + ir + ly), fill=c["eye"])
        d.ellipse((ex - 6 * s + lx, ey - 6 * s + ly, ex + 6 * s + lx, ey + 6 * s + ly), fill=(16, 10, 8))
        d.ellipse((ex + 2 * s + lx, ey - 9 * s + ly, ex + 9 * s + lx, ey - 2 * s + ly), fill=WHITE)
        if expr == "sleepy":
            d.chord((ex - r - 2 * s, ey - r * 1.2, ex + r + 2 * s, ey + 2 * s), 180, 360, fill=c["skin"])
    # Абрӯвон
    brow = {"sad": 14, "worried": 18, "angry_soft": -14, "surprised": 0}.get(expr, 4)
    lift = {"surprised": -16, "happy": -6, "laugh": -6}.get(expr, 0) * s
    for side in (-1, 1):
        ex = cx + side * eye_dx
        inner = (ex - side * 22 * s, ey - 46 * s + lift - brow * s * 0.6)
        outer = (ex + side * 24 * s, ey - 46 * s + lift + brow * s * 0.3)
        d.line((inner, outer), fill=mix(c["hair"], (0, 0, 0), 0.2), width=8 * s)
    # Бинӣ
    d.arc((cx - 12 * s, ey + 18 * s, cx + 12 * s, ey + 46 * s), 20, 160, fill=mix(c["skin"], (120, 70, 50), 0.35), width=5 * s)
    # Рухсораҳо
    if expr in ("smile", "happy", "laugh"):
        for side in (-1, 1):
            bx = cx + side * fw * 0.3
            d.ellipse((bx - 24 * s, ey + 34 * s, bx + 24 * s, ey + 58 * s), fill=mix(c["skin"], BLUSH, 0.55))
    # Даҳон
    my = y0 + fh * 0.78
    lip = (176, 84, 84)
    if expr in ("smile", "happy"):
        d.arc((cx - 40 * s, my - 34 * s, cx + 40 * s, my + 16 * s), 20, 160, fill=lip, width=7 * s)
    elif expr == "laugh":
        d.chord((cx - 42 * s, my - 30 * s, cx + 42 * s, my + 34 * s), 0, 180, fill=(140, 50, 60))
        d.chord((cx - 30 * s, my - 6 * s, cx + 30 * s, my + 30 * s), 20, 160, fill=(240, 120, 120))
    elif expr in ("sad", "worried"):
        d.arc((cx - 32 * s, my - 4 * s, cx + 32 * s, my + 34 * s), 200, 340, fill=lip, width=7 * s)
    elif expr == "surprised":
        d.ellipse((cx - 14 * s, my - 18 * s, cx + 14 * s, my + 16 * s), fill=(140, 50, 60))
    elif expr == "angry_soft":
        d.line((cx - 26 * s, my, cx + 26 * s, my - 4 * s), fill=lip, width=7 * s)
    else:
        d.line((cx - 22 * s, my - 4 * s, cx + 22 * s, my - 4 * s), fill=lip, width=7 * s)


# ---------------------------------------------------------------- backgrounds


def _stars(d, w, h, n, seed):
    rnd = random.Random(seed)
    for _ in range(n):
        x, y, r = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(1.5, 4)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 230, rnd.randint(120, 255)))


@lru_cache(maxsize=32)
def background(kind: str, clock: str = "") -> Image.Image:
    """Заминаи саҳна, RGBA 1920x1080."""
    s = SS
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    if kind == "bedroom_night":
        img.paste(vgrad(W * s, H * s, (14, 22, 52), (26, 32, 70)), (0, 0))
        d = ImageDraw.Draw(img)
        # тиреза бо моҳ
        wx, wy = 1300 * s, 140 * s
        d.rounded_rectangle((wx, wy, wx + 420 * s, wy + 380 * s), radius=18 * s, fill=(8, 14, 40), outline=(70, 80, 120), width=14 * s)
        _stars(d, 0, 0, 0, 1)
        rnd = random.Random(3)
        for _ in range(30):
            x, y = wx + rnd.uniform(20, 400) * s, wy + rnd.uniform(20, 360) * s
            d.ellipse((x - 3 * s, y - 3 * s, x + 3 * s, y + 3 * s), fill=(255, 250, 220))
        d.ellipse((wx + 260 * s, wy + 60 * s, wx + 360 * s, wy + 160 * s), fill=(250, 240, 200))
        d.ellipse((wx + 230 * s, wy + 45 * s, wx + 330 * s, wy + 145 * s), fill=(8, 14, 40))
        d.line((wx + 210 * s, wy, wx + 210 * s, wy + 380 * s), fill=(70, 80, 120), width=10 * s)
        # кат ва кӯрпа
        d.rounded_rectangle((-40 * s, 760 * s, 1500 * s, 1200 * s), radius=60 * s, fill=(40, 52, 104))
        d.rounded_rectangle((-40 * s, 700 * s, 300 * s, 840 * s), radius=50 * s, fill=(210, 220, 245))
        for i in range(6):
            d.arc((100 * s + i * 220 * s, 780 * s, 300 * s + i * 220 * s, 900 * s), 200, 340, fill=(60, 76, 140), width=8 * s)
        # соати девор
        if clock:
            _wall_clock(d, 380 * s, 220 * s, 110 * s, clock)
    elif kind == "kitchen_morning":
        img.paste(vgrad(W * s, H * s, (255, 244, 224), (250, 228, 196)), (0, 0))
        d = ImageDraw.Draw(img)
        wx, wy = 1240 * s, 120 * s
        d.rounded_rectangle((wx, wy, wx + 480 * s, wy + 400 * s), radius=18 * s, fill=(186, 226, 255), outline=(240, 232, 214), width=16 * s)
        d.ellipse((wx + 320 * s, wy + 50 * s, wx + 430 * s, wy + 160 * s), fill=(255, 214, 102))
        for i in range(3):
            d.ellipse((wx + 40 * s + i * 120 * s, wy + 260 * s, wx + 200 * s + i * 120 * s, wy + 380 * s), fill=(120, 190, 110))
        # мизи ошхона
        d.rectangle((0, 820 * s, W * s, H * s), fill=(196, 140, 96))
        d.rectangle((0, 810 * s, W * s, 840 * s), fill=(170, 116, 78))
        # пиёла
        px, py = 1500 * s, 720 * s
        d.rounded_rectangle((px, py, px + 120 * s, py + 100 * s), radius=24 * s, fill=(255, 255, 255))
        d.arc((px + 100 * s, py + 20 * s, px + 160 * s, py + 80 * s), 270, 90, fill=WHITE, width=12 * s)
        for i in range(3):
            d.arc((px + 20 * s + i * 30 * s, py - 70 * s, px + 50 * s + i * 30 * s, py - 10 * s), 90, 270, fill=(255, 255, 255, 160), width=5 * s)
        if clock:
            _wall_clock(d, 380 * s, 200 * s, 100 * s, clock, face=(255, 255, 255), ink=(60, 40, 30))
    elif kind == "street":
        img.paste(vgrad(W * s, H * s, (152, 206, 255), (226, 242, 255)), (0, 0))
        d = ImageDraw.Draw(img)
        # кӯҳҳо (Помир дар дур)
        d.polygon([(0, 560 * s), (300 * s, 300 * s), (560 * s, 520 * s), (860 * s, 260 * s), (1200 * s, 540 * s),
                   (1500 * s, 320 * s), (W * s, 560 * s), (W * s, 700 * s), (0, 700 * s)], fill=(170, 190, 220))
        for x, y in ((300, 300), (860, 260), (1500, 320)):
            d.polygon([(x * s, y * s), ((x - 60) * s, (y + 70) * s), ((x + 60) * s, (y + 70) * s)], fill=WHITE)
        # биноҳо
        rnd = random.Random(7)
        x = 0
        while x < W * s:
            bw = rnd.randint(180, 300) * s
            bh = rnd.randint(260, 460) * s
            col = rnd.choice([(250, 236, 214), (238, 226, 240), (222, 236, 250), (250, 224, 210)])
            d.rectangle((x, 760 * s - bh, x + bw, 760 * s), fill=col)
            for wy in range(760 * s - bh + 30 * s, 740 * s, 70 * s):
                for wx in range(x + 24 * s, x + bw - 40 * s, 60 * s):
                    d.rectangle((wx, wy, wx + 30 * s, wy + 40 * s), fill=(140, 180, 230))
            x += bw + 20 * s
        # дарахтҳо ва роҳ
        for tx in range(80, 1920, 360):
            d.rectangle(((tx - 8) * s, 640 * s, (tx + 8) * s, 780 * s), fill=(120, 84, 60))
            d.ellipse(((tx - 80) * s, 520 * s, (tx + 80) * s, 690 * s), fill=(84, 168, 96))
        d.rectangle((0, 760 * s, W * s, H * s), fill=(200, 200, 206))
        d.rectangle((0, 760 * s, W * s, 790 * s), fill=(230, 230, 236))
    elif kind == "office":
        img.paste(vgrad(W * s, H * s, (236, 240, 250), (220, 228, 244)), (0, 0))
        d = ImageDraw.Draw(img)
        for i in range(4):
            d.rounded_rectangle(((120 + i * 440) * s, 120 * s, (440 + i * 440) * s, 520 * s), radius=12 * s, fill=(206, 222, 246))
        d.rectangle((0, 800 * s, W * s, H * s), fill=(150, 160, 180))
        d.rectangle((0, 790 * s, W * s, 820 * s), fill=(120, 130, 150))
        d.rounded_rectangle((1300 * s, 560 * s, 1760 * s, 800 * s), radius=14 * s, fill=(60, 66, 84))
        d.rounded_rectangle((1320 * s, 580 * s, 1740 * s, 780 * s), radius=8 * s, fill=(130, 170, 240))
    elif kind == "living_evening":
        img.paste(vgrad(W * s, H * s, (250, 226, 200), (236, 200, 170)), (0, 0))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((200 * s, 640 * s, 1720 * s, 960 * s), radius=60 * s, fill=(120, 76, 120))
        d.rounded_rectangle((160 * s, 560 * s, 1760 * s, 720 * s), radius=60 * s, fill=(140, 92, 140))
        d.ellipse((1620 * s, 120 * s, 1820 * s, 320 * s), fill=(255, 230, 160))
        d.polygon([(1640 * s, 200 * s), (1800 * s, 200 * s), (1760 * s, 100 * s), (1680 * s, 100 * s)], fill=(250, 210, 120))
        d.line((1720 * s, 200 * s, 1720 * s, 560 * s), fill=(90, 70, 60), width=10 * s)
        _rug(d, s)
    elif kind == "classroom":
        img.paste(vgrad(W * s, H * s, (240, 236, 214), (226, 220, 196)), (0, 0))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((260 * s, 110 * s, 1660 * s, 560 * s), radius=16 * s, fill=(46, 96, 76), outline=(150, 110, 70), width=18 * s)
        d.text((360 * s, 190 * s), "Математика", font=font(64 * s, "bold"), fill=(240, 240, 230))
        d.text((360 * s, 300 * s), "12 × 7 = 84", font=font(72 * s, "medium"), fill=(240, 240, 230))
        d.text((360 * s, 410 * s), "144 : 12 = 12", font=font(72 * s, "medium"), fill=(240, 240, 230))
        d.rectangle((0, 820 * s, W * s, H * s), fill=(170, 120, 80))
    elif kind == "dinner":
        img.paste(vgrad(W * s, H * s, (255, 214, 160), (240, 170, 120)), (0, 0))
        d = ImageDraw.Draw(img)
        lamp = Image.new("RGBA", (W * s, H * s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lamp)
        ld.ellipse((560 * s, -200 * s, 1360 * s, 500 * s), fill=(255, 245, 210, 140))
        lamp = lamp.filter(ImageFilter.GaussianBlur(80 * s))
        img.alpha_composite(lamp)
        d = ImageDraw.Draw(img)
        _rug(d, s)
    elif kind == "end":
        img.paste(dgrad(W * s, H * s, (27, 42, 107), ABYSS), (0, 0))
        d = ImageDraw.Draw(img)
        rnd = random.Random(11)
        for _ in range(60):
            x, y, r = rnd.uniform(0, W * s), rnd.uniform(0, H * s), rnd.uniform(2, 6) * s
            d.ellipse((x - r, y - r, x + r, y + r), fill=(142, 157, 255, rnd.randint(40, 120)))
    else:
        img.paste(vgrad(W * s, H * s, MIST, CLOUD), (0, 0))
    return shrink(img)


def _rug(d, s):
    for i in range(12):
        x = i * 170 * s
        d.polygon([(x, 1000 * s), (x + 85 * s, 960 * s), (x + 170 * s, 1000 * s), (x + 85 * s, 1040 * s)], fill=(180, 50, 60))
    d.rectangle((0, 1040 * s, W * s, H * s), fill=(150, 40, 50))


def _wall_clock(d, x, y, r, hhmm, face=(235, 238, 250), ink=(20, 24, 40)):
    d.ellipse((x - r, y - r, x + r, y + r), fill=face, outline=(90, 100, 140), width=r // 10)
    hh, mm = (int(v) for v in hhmm.split(":"))
    for i in range(12):
        a = math.radians(i * 30)
        d.line((x + math.sin(a) * r * 0.78, y - math.cos(a) * r * 0.78, x + math.sin(a) * r * 0.88, y - math.cos(a) * r * 0.88), fill=ink, width=r // 20)
    am = math.radians(mm * 6)
    ah = math.radians((hh % 12) * 30 + mm * 0.5)
    d.line((x, y, x + math.sin(ah) * r * 0.5, y - math.cos(ah) * r * 0.5), fill=ink, width=r // 9)
    d.line((x, y, x + math.sin(am) * r * 0.75, y - math.cos(am) * r * 0.75), fill=ink, width=r // 14)
    d.ellipse((x - r // 12, y - r // 12, x + r // 12, y + r // 12), fill=CORAL)


def night(img: Image.Image, amount=0.28, color=(70, 90, 170)) -> Image.Image:
    """Спрайтро барои саҳнаи шаб торик ва кабудтар мекунад (алфа нигоҳ дошта мешавад)."""
    rgb = img.convert("RGB")
    tint = Image.new("RGB", img.size, color)
    out = Image.blend(rgb, Image.composite(tint, rgb, Image.new("L", img.size, 255)), amount)
    out = out.point(lambda v: int(v * (1 - amount * 0.5)))
    res = out.convert("RGBA")
    res.putalpha(img.split()[3])
    return res
