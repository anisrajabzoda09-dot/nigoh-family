"""Кадрҳои PNG-и mobile/tool/clips-ро ба WebP-и аниматсионӣ барои «Ҳамаи функсияҳо» табдил медиҳад.

Истифода:
    CLIPS_OUT=/tmp/clips CLIPS_TILES=/tmp/tiles flutter test tool/clips/clips_test.dart   # дар mobile/
    python3 scripts/video/feature_clips.py /tmp/clips mobile/assets/clips day_route traffic apps ai
"""

import glob
import os
import sys

from PIL import Image, ImageDraw

WIDTH = 360          # бари клип дар барнома (пиксел)
FRAME_MS = 83        # 12 кадр дар сония, мисли сабт
QUALITY = 62


def _taps(src: str) -> list[tuple[int, float, float]]:
    """taps.txt: «кадр x y» бо пикселҳои мантиқии экран (390 бар)."""
    path = os.path.join(src, "taps.txt")
    if not os.path.exists(path):
        return []
    out = []
    for line in open(path):
        parts = line.split()
        if len(parts) == 3:
            out.append((int(parts[0]), float(parts[1]), float(parts[2])))
    return out


def _finger(im: Image.Image, x: float, y: float, age: int) -> None:
    """Доираи нарми «ангушт» (мисли демои сайт): пайдо шудан, пахш ва мавҷ."""
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    r = 17 if age < 3 else 14
    d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 150), outline=(20, 24, 38, 110), width=2)
    if age >= 3:
        w = 14 + (age - 3) * 6
        alpha = max(0, 200 - (age - 3) * 45)
        d.ellipse((x - w, y - w, x + w, y + w), outline=(74, 91, 224, alpha), width=3)
    im.paste(Image.alpha_composite(im.convert("RGBA"), layer).convert("RGB"))


def convert(src: str, dst: str) -> int:
    frames = sorted(glob.glob(os.path.join(src, "f*.png")))
    if not frames:
        raise SystemExit(f"кадр нест: {src}")
    taps = _taps(src)
    images = []
    for index, path in enumerate(frames):
        im = Image.open(path).convert("RGB")
        h = round(im.height * WIDTH / im.width)
        im = im.resize((WIDTH, h), Image.LANCZOS)
        scale = WIDTH / 390
        for frame, x, y in taps:
            age = index - frame
            if 0 <= age < 8:
                _finger(im, x * scale, y * scale, age)
        images.append(im)
    # Кадри охир каме дарозтар мемонад, баъд клип аз нав оғоз мешавад.
    durations = [FRAME_MS] * len(images)
    durations[-1] = 1200
    images[0].save(dst, save_all=True, append_images=images[1:], duration=durations,
                   loop=0, quality=QUALITY, method=5)
    return os.path.getsize(dst)


if __name__ == "__main__":
    root, out, *names = sys.argv[1:]
    os.makedirs(out, exist_ok=True)
    for name in names:
        size = convert(os.path.join(root, name), os.path.join(out, f"{name}.webp"))
        print(f"{name}.webp {size // 1024} KB")
