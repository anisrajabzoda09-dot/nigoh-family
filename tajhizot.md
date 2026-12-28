# 📋 Ҳамаи технологияҳо, фреймворкҳо ва меъмории лоиҳаи NIGOH Family

Файл: `tajhizot.md` — хулосаи пурраи ҳамаи қисмҳои лоиҳа (бэкенд, фронтенд, мобилӣ, базаи додаҳо, амният, AI, deploy ва ғайра).

---

## 1. Хулосаи умумӣ

NIGOH Family — системаи пурраи назорати волидайн барои Android, ки аз сифр сохта шудааст: барномаи мобилӣ (Flutter + Kotlin), сервери худӣ (FastAPI), сомона бо 3 забон (тоҷикӣ/русӣ/англисӣ) ва панели админ. Ягон хидмати бегона (Firebase, Google Cloud Messaging) лозим нест.

Се қисми асосӣ:
1. **Барномаи Android** — Flutter/Dart + Kotlin (native).
2. **Сервер ва API** — Python + FastAPI + SQLAlchemy + SQLite.
3. **Сомона ва панели админ** — Jinja2 + HTML/CSS/JS.

---

## 2. Бэкенд (Backend) — фреймворкҳо ва чаро

### 2.1. Забон ва фреймворкҳои асосӣ

| Технология | Версия | Барои чӣ | Чаро истифода шудааст |
|---|---|---|---|
| **Python** | 3.10+ / 3.12+ | Забони асосии сервер | Typed Python, экосистемаи бузург, async, бехатарӣ |
| **FastAPI** | 0.141.1 | Веб-фреймворк / REST API | Яке аз тезтарин фреймворкҳо; ба Starlette + AnyIO асос ёфта; async, валидатсияи худкор, OpenAPI/Swagger |
| **Uvicorn** | 0.35.0 (standard) | ASGI веб-сервер | Ғайринавбатӣ (async), ҳазорҳо дархост/сония, production-ready |
| **Pydantic** | 2.13.5 | Валидатсияи маълумот (schemas) | Санҷиши сареъ ва қатъии воридот; мисли DRF Serializers |
| **SQLAlchemy** | 2.1.1 | ORM (Object-Relational Mapping) | Бонуфузтарин ва амнтарин ORM дар Python; Parameterized Queries → SQL Injection = 0% |
| **Jinja2** | 3.1.6 | Муҳаррики қолаб (SSR) | Server-Side Rendering: суръати боршавӣ баланд, SEO 100% барои Google/Yandex |
| **qrcode[pil]** | 8.2 | Генератори QR | PNG шаффоф барои боргирӣ ва ҷуфткунии телефони волидайн/фарзанд |
| **httpx** | 0.28.1 | HTTP client | Асинхронӣ, барои OAuth ва Gemini API |
| **python-multipart** | 0.0.32 | Парсинги multipart/form-data | Боргузории файлҳо/формаҳо |
| **python-dotenv** | 1.1.1 | Идоракунии `.env` | Нигоҳ доштани калидҳо берун аз код/git |
| **PyJWT[crypto]** | 2.15.1 | JWT токенҳо | Sign in with Apple (ES256/RS256) ва ғайра |
| **cryptography** | 50.0.2 | Криптография | Fernet (OTP encryption), имзоҳо, сертификатҳо |

### 2.2. Пойгоҳи додаҳо (Database)

| Технология | Барои чӣ | Чаро |
|---|---|---|
| **SQLite 3 (WAL mode)** | Базаи асосӣ | Як файл (`app/nigoh.db`); WAL → хондан/навиштан ҳамзамон бе блок; дар оянда бо ивази connection string ба PostgreSQL/MySQL гузаштан мумкин |

Ҷадвалҳои асосӣ: `users`, `mobile_sessions`, `children`, `app_rules`, `app_usage_daily`, `app_extension_requests`, `chat_messages`, `location_points`, `safe_places`, `safe_routes`, `family_events`, `call_sessions`, `call_signals`, `email_codes`, `app_bundles`, `site_analytics`, `contact_messages`, `reviews`.

### 2.3. Меъмории бэкенд (Clean Architecture / DRF-style)

```
app/
├── core/      # танзимот, амният, OAuth, pairing, AI, geofence, web_filter
├── db/        # base, session, init_db
├── models/    # SQLAlchemy ORM (data layer)
├── schemas/   # Pydantic v2 (валидатсия)
├── crud/      # data access / services
├── routers/   # FastAPI routers (views)
├── templates/ # Jinja2 HTML
├── static/    # CSS, JS, расмҳо, APK
└── main.py    # нуқтаи оғоз
```

Routers: `public`, `auth`, `admin`, `mobile`, `mobile_auth`, `mobile_family`, `mobile_realtime`, `contact`, `download`, `otp`.

### 2.4. Сервери истеҳсолӣ (Production)

- **nginx** reverse proxy → Uvicorn (127.0.0.1:8080), HTTPS, `client_max_body_size 150M`.
- Домен: `https://nigohfamily.qobus.tj`.

---

## 3. Фронтенд (Frontend) — фреймворкҳо ва чаро

| Технология | Барои чӣ | Чаро |
|---|---|---|
| **Jinja2 (SSR)** | Муҳаррики қолаб | Суръати боршавӣ баланд; SEO 100% |
| **Tailwind CSS 3.x (CDN)** | Стил / дизайн | Responsive, Glassmorphism, Dark/Light gradient |
| **Google Fonts — Plus Jakarta Sans** | Шрифт | Геометрии муосир |
| **Font Awesome 6.5.1** | Иконкаҳо | Векторӣ барои сайт ва панели админ |
| **Vanilla JavaScript (ES6+)** | Интерактивӣ | Бе китобхонаҳои вазнин (React/Angular нест); саҳифа дар ~0.2 с кушода мешавад |
| **ApexCharts.js** | Графика/омор | Диграммаи динамикии ҳафтаина дар панели админ |

Сомона: HTML/CSS/JS-и тоза (бе framework), компонентҳо аз uiverse.io. 3 забон, режими рӯз/шаб.

---

## 4. Барномаи мобилӣ (Android) — фреймворкҳо ва чаро

### 4.1. Flutter / Dart

| Технология | Версия | Барои чӣ | Чаро |
|---|---|---|---|
| **Flutter** | SDK ^3.13.3 | UI framework | Як кодбаза барои Android (ва эҳтимол iOS); UI тез |
| **Dart** | — | Забон | Забони расмии Flutter |
| **flutter_localizations** | sdk | Тарҷума | 3 забон (tg/ru/en) |
| **geolocator** | ^14.0.3 | GPS | Локацияи фарзанд (без Google Maps SDK) |
| **permission_handler** | ^12.0.1 | Иҷозатҳо | Location, notification ва ғ. |
| **mobile_scanner** | ^7.4.2 | Сканери QR | Ҷуфткунӣ / боргирӣ |
| **qr_flutter** | ^4.1.0 | Генератори QR | Ҷуфткунӣ |
| **flutter_map** | ^8.3.2 | Харита | Замина аз OpenStreetMap tiles |
| **latlong2** | ^0.10.1 | Координатаҳо | Барои харита |
| **intl** | ^0.20.3 | Формати сана/ рақам | i18n |
| **package_info_plus** | ^10.2.1 | Маълумоти барнома | Версия барои OTA |
| **crypto** | ^3.0.6 | Криптография | Хэш ва ғ. |
| **shared_preferences** | ^2.5.3 | Маълумоти маҳаллӣ | Токен, нақш, забон, theme |
| **http** | ^1.3.0 | HTTP client | API-и сервер |
| **flutter_webrtc** | ^1.6.2+hotfix.3 | Занги овозӣ | WebRTC (STUN/TURN) |
| **image_picker** | ^1.2.3 | Интихоби акс | Акси профил |
| **sign_in_with_apple** | ^8.2.0 | Apple OAuth | Sign in with Apple |
| **flutter_web_auth_2** | ^5.1.0 | OAuth web flow | GitHub/Google дар телефон |
| **cupertino_icons** | ^1.0.8 | Иконкаҳои iOS | — |

### 4.2. Kotlin / Java (native Android)

| Компонент | Барои чӣ | Чаро |
|---|---|---|
| **Kotlin** | Забони асосии native | Забони расмии Android; 100% муосир |
| **Java** | Backward compatibility | Хадамоти куҳна |
| **Gradle 8.x + AGP** | Build system | Системаи стандартӣ |
| **kotlinx-coroutines-android** | 1.8.0 | Async дар native |
| **JUnit 4** | Санҷишҳо | DNS filter tests |

Хидматҳои native (low-level):
- **AccessibilityService** — ошкор ва бастани барномаҳо дар даҳяки сония.
- **DevicePolicyManager (Device Admin/Owner)** — пешгирӣ аз uninstall.
- **UsageStatsManager** — вақти экран (Screen Time).
- **Foreground Service + NOTIFICATION_SERVICE** — барнома дар background намемирад.
- **VPN (DNS-only)** — филтри сайтҳо аз рӯи синну сол бе root.

### 4.3. Мушаххасоти APK

- Package: `tj.nigoh.nigoh_family_parent`
- Min SDK: Android 7.0 (API 24)
- Target SDK: Android 14/15/16 (API 34/35)
- Имзо: APK Signature Scheme v2 + v3 (SHA-256)
- Версия: 2.27.0+55

IDE: Android Studio Ladybug/Iguana.

---

## 5. AI (NIGOH AI / Gemini)

| Технология | Барои чӣ | Чаро |
|---|---|---|
| **Google Gemini API** | AI-агент | Танҳо дар сервер фарёд карда мешавад (калид дар сервер); structured JSON output; `gemini-3.1-flash-lite` / `gemini-3.5-flash-lite` |
| **httpx** | HTTP client ба Gemini | Async, timeout |

Маълумоти шахсӣ (макон ва ғ.) ба Gemini фиристода намешавад — танҳо дар сервер коркард мешавад.

---

## 6. Парсинг ва коркарди маълумот (Parsing)

### А) User-Agent parsing
- Аз `request.headers.get("user-agent")`.
- Муайян кардани дастгоҳ/OS (Android, iOS, Windows/Mac); пешниҳоди тугмаи дақиқи APK; омор дар панели админ.

### Б) IP parsing (X-Forwarded-For / Client Host)
- Аз сарлавҳаи `X-Forwarded-For` (аз nginx).
- Unique visitors; сабти боргириҳои APK; Rate Limiting (Anti-Brute Force: >15 кӯшиш/60с → блок).

### В) QR code generation (`qrcode`)
- Пайванди боргирӣ (`/qr` → `/download/android`); ҷуфткунии фаврӣ (Pairing Code).

### Г) OTA version check
- `/api/mobile/version`: барнома версияи худро бо сервер муқоиса мекунад; агар навтар бошад — навсозӣ мустақилона.

### Д) Локация
- Аз телефони фарзанд тавассути `geolocator` (GPS), на Google Maps. Заминаи харита: OpenStreetMap tiles.
- Ҳар ~60 с санҷиш, фиристодан ҳадди ақал 60 с, heartbeat 5 дақ.

---

## 7. Амният (Security)

- SQL Injection: 100% пешгирӣ (SQLAlchemy ORM, parameterized).
- Brute-Force: RateLimiter дар `app/core/security.py` (HTTP 429).
- Timing Attacks: `hmac.compare_digest`.
- Security Headers: `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `X-XSS-Protection`, `Permissions-Policy`, HSTS, CSP, COOP/CORP.
- Сессияҳо: HTTP-Only, SameSite=Lax кукиҳо; токенҳо дар база танҳо SHA-256.
- 2FA (TOTP RFC 6238): Fernet-encrypted keys, 8 recovery codes, email code (10 дақ, 5 кӯшиш, 3/соат).
- Қулфи ҳисоб пас аз 5 хато (15 дақ); рамзи пайвастшавӣ 15 дақ, 10 кӯшиш.
- CSRF: тафтиши `Origin` барои POST/PUT/DELETE; OAuth `state`.
- Навсозӣ танҳо бо ҳамон калиди имзо (certificate pinning дар deploy).
- Нигоҳдории маҳдуд: макон 30 рӯз, IP дар омор 180 рӯз.

---

## 8. Инфраструктура ва deploy

- **nginx** (reverse proxy, HTTPS).
- **systemd** (имконан) барои Uvicorn.
- Скриптҳо: `scripts/deploy_production.py`, `scripts/backup_production.py`.
- APK-ҳо берун аз git (маҳдудияти 100MB GitHub); сервер версияи охиринро аз рӯйхат меёбад.
- `.env.deploy` (берун аз git) барои SSH.

---

## 9. Санҷишҳо (Tests)

- Сервер: 15 файли pytest, 1000+ санҷиш (API, OAuth, OTP, филтр, махфият, амният, саҳифаҳо).
- Flutter: 44–45 файл, 374–378 санҷиш.
- Kotlin: 9 санҷиши JUnit (DNS).
- Headless Chrome QA (360/390/1440px, light/dark).

---

## 10. Сохтори папкаҳо

| Папка | Мазмун |
|---|---|
| `app/` | Сервер: FastAPI, моделҳо, сайт, панели админ |
| `app/routers/` | mobile*, auth, public, admin, download, otp, contact |
| `mobile/` | Барномаи Android (Flutter) |
| `tests/` | Санҷишҳои сервер |
| `mobile/test/` | Санҷишҳои Flutter |
| `scripts/` | Нашр, backup, cleanup |
| `deploy/` | nginx, HTTPS |
| `docs/` | HOW_IT_WORKS, FUNCTIONS, MOBILE_API, OAuth setup-ҳо |
| `design/` | Тарҳҳо, презентатсия |

---

## 11. Воридшавӣ (Auth)

5 роҳ: почта/парол, рамз ба почта (OTP), Google OAuth, GitHub OAuth, Sign in with Apple (ES256/RS256). Ҳимояи дуқабата (Authenticator) бо QR, 8 рамзи эҳтиётӣ.

---

## 12. 10 функсияи нави назорати волидайн

1. SOS (Emergency Panic Alert) — `/api/mobile/sos`
2. Geofencing Safe Zones — `/api/mobile/geofence`
3. Bedtime Schedule — `/api/mobile/schedule/bedtime`
4. Remote Device Lock — `/api/mobile/device/lock`
5. SafeSearch & Web Content Filtering — `/api/mobile/webfilter`
6. Live Location Ping — `/api/mobile/location/ping`
7. Screen Time Bonus — `/api/mobile/screentime/bonus`
8. Recent App Installs — `/api/mobile/apps/recent`
9. Low Battery Alert — `/api/mobile/battery/alert`
10. Family Daily Report — `/api/mobile/reports/daily`

Илова: қоидаҳо аз рӯи ҷой, safe routes, NIGOH AI (Gemini), WebRTC занги овозӣ, чат бо read receipts.

---

## 13. Ҷамъбаст: барои чӣ ҳар фреймворк?

- **FastAPI + Uvicorn**: тез, async, валидатсияи худкор, OpenAPI.
- **SQLAlchemy + SQLite (WAL)**: амн (SQLi 0%), содда (як файл), scale ба PostgreSQL.
- **Pydantic v2**: қатъии маълумот.
- **Jinja2 SSR**: SEO + суръат.
- **Tailwind CDN**: responsive, без build step.
- **Vanilla JS**: сабук, без framework overhead.
- **Flutter + Kotlin**: як кодбаза + дастрасӣ ба low-level Android API.
- **OpenStreetMap**: ройгон, бе Google Maps SDK.
- **Gemini**: AI-агент танҳо дар сервер.
- **nginx**: reverse proxy, HTTPS, статик.

---

*Манбаъҳо: README.md, TECH_STACK.md, malumot.md, docs/*, коди воқеӣ. Версия: 2.27.0+55.*
