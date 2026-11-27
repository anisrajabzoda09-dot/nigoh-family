# NIGOH Family — видеои «Модар ва Фирӯз»

Аниматсияи 2D, 2:00, 1920x1080, 24 fps, MP4 (H.264 + AAC), бо тоҷикӣ (субтитрҳо).
Сенария: Claude Docs «Сенарияи видеоии NIGOH Family».

```bash
python3 -I scripts/video/make_video.py /path/NIGOH-Family-Modar-va-Firuz-tg.mp4
python3 -I scripts/video/make_video.py /tmp/pv --preview 13 48 67.5   # кадрҳои намунавӣ (PNG)
```

- `art.py` — қаҳрамонон (як функсия барои ҳар нафар, рӯйҳо дар ҳамаи саҳнаҳо якхела) ва заминаҳо.
- `phone.py` — экранҳои NIGOH 3.1 бо тоҷикӣ ва логотипи воқеӣ.
- `make_video.py` — 19 саҳна, субтитрҳо, гузаришҳо ва мусиқии худсохт (numpy).

Ниёз: Python 3 бо Pillow ва numpy, ffmpeg, ҳарфи Noto Sans (`/usr/share/fonts/truetype/noto`).
