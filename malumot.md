# Маълумоти пурра дар бораи лоиҳаи NIGOH Family

Ин ҳуҷҷат аз рӯйи коди воқеии ҳамин репозиторий тартиб дода шудааст. Дар он шарҳ дода мешавад, ки барнома аз кадом қисмҳо иборат аст, маълумот дар куҷо нигоҳ дошта мешавад, локация аз куҷо гирифта мешавад, сервер бо он чӣ кор мекунад ва кадом технологияҳо ё хизматҳои беруна истифода мешаванд.

> Ҳолати санҷидашуда: версияи барнома `2.27.0+55`. Манбаъҳои версия: `mobile/pubspec.yaml` ва `app/core/config.py`.

## 1. Хулосаи хеле кӯтоҳ

NIGOH Family аз се қисми асосӣ иборат аст:

1. **Барномаи Android** — бо Flutter/Dart сохта шудааст; вазифаҳои сатҳи Android бо Kotlin иҷро мешаванд.
2. **Сервер ва API** — бо Python, FastAPI ва SQLAlchemy сохта шудааст.
3. **Сомона ва панели админ** — бо Jinja2, HTML, CSS ва JavaScript кор мекунад.

Маълумоти асосии сервер дар ин файл нигоҳ дошта мешавад:

```text
app/nigoh.db
```

Ин базаи **SQLite** аст. Маълумоти хурди маҳаллии телефон, мисли токени воридшавӣ, нақш, забон ва мавзӯъ, дар **Android SharedPreferences** нигоҳ дошта мешавад.

Нақшаи умумӣ:

```text
Телефони фарзанд ── GPS / барномаҳо / вақти истифода / батарея
        │
        │ HTTPS + JSON + Bearer token
        ▼
FastAPI server ── SQLAlchemy ── app/nigoh.db (SQLite)
        ▲
        │ HTTPS + JSON
        │
Телефони волидайн ── харита / қоидаҳо / чат / ҳисобот

Сомона ва админ ── ҳамон FastAPI server ва ҳамон SQLite
```

## 2. Сохтори лоиҳа ва вазифаи папкаҳо

| Роҳ | Вазифа |
|---|---|
| `mobile/lib/` | Интерфейс ва мантиқи асосии барномаи Flutter/Dart |
| `mobile/android/app/src/main/kotlin/` | Қисми native-и Android: бастани барнома, usage, VPN/DNS filter, notification, update ва PIN |
| `mobile/android/app/src/main/AndroidManifest.xml` | Permission, service, activity ва receiver-ҳои Android |
| `app/main.py` | Сохтани FastAPI, middleware, амният, static ва пайваст кардани router-ҳо |
| `app/routers/` | Endpoint-ҳои сайт, auth, admin, mobile API, realtime, OTP ва download |
| `app/models/` | Ҷадвалҳои SQLAlchemy — сохтори маълумоти база |
| `app/crud/` | Амалҳои хондан, навиштан, поккунӣ ва ҳисобот |
| `app/core/` | Танзимот, амният, OAuth, pairing, AI, geofence, safe route ва web filter |
| `app/db/` | Пайвастшавӣ ба SQLite, сохтани ҷадвалҳо ва migration |
| `app/templates/` | HTML/Jinja2-и сомона, auth ва панели админ |
| `app/static/` | CSS, JavaScript, расмҳо, logo ва manifest-и сайт |
| `tests/` | Санҷишҳои сервер |
| `mobile/test/` | Санҷишҳои Flutter |
| `deploy/` | Конфигуратсияи Nginx ва HTTPS |
| `scripts/` | Deployment, backup ва тоза кардани маълумоти техникӣ |

## 3. Маълумоти барнома дар кадом файл нигоҳ дошта мешавад?

### 3.1. Маълумоти сервер

Ҷойи асосӣ:

```text
app/nigoh.db
```

Роҳи он дар `app/core/config.py` сохта мешавад:

```text
BASE_DIR = app/
DB_PATH = app/nigoh.db
DATABASE_URL = sqlite:///.../app/nigoh.db
```

Пайвастшавӣ дар `app/db/session.py` бо `create_engine()` ва `SessionLocal` анҷом мешавад. Ҷадвалҳо ва migration-ҳои сабук ҳангоми оғози сервер аз `app/db/init_db.py` иҷро мешаванд.

Муҳим: `app/nigoh.db` танҳо як файл аст, аммо дар дохили он ҷадвалҳои зиёд мавҷуданд.

| Ҷадвал | Чӣ нигоҳ медорад | Model |
|---|---|---|
| `users` | ҳисобҳо, ном, email, hash-и парол, OAuth ID, avatar ва маълумоти 2FA | `app/models/user.py` |
| `mobile_sessions` | hash-и bearer token, дастгоҳ ва вақти охирини фаъолият | `app/models/mobile_session.py` |
| `children` | профили фарзанд, пайвастшавӣ, локацияи охирин, батарея, ҳолати online ва settings | `app/models/child.py` |
| `app_rules` | рӯйхати барномаҳо, block/allow, лимит, schedule, bonus ва installed state | `app/models/app_rule.py` |
| `app_usage_daily` | вақти истифодаи ҳар барнома барои ҳар рӯз | `app/models/app_usage.py` |
| `app_extension_requests` | дархостҳои фарзанд барои вақти иловагӣ | `app/models/extension_request.py` |
| `chat_messages` | паёмҳои волидайн ва фарзанд | `app/models/chat.py` |
| `location_points` | таърихи координата, accuracy, батарея ва вақт | `app/models/family_extras.py` |
| `safe_places` | хона, мактаб ё дигар геозона: координата, радиус ва қоидаҳо | `app/models/family_extras.py` |
| `safe_routes` | масири байни ду ҷой, вақт, рӯзҳо, corridor ва ҳолати сафар | `app/models/family_extras.py` |
| `family_events` | notification/event: SOS, батарея, расид/баромад, занг ва ғайра | `app/models/family_extras.py` |
| `call_sessions` | ҳолати занг: ringing, active, ended, declined ё missed | `app/models/family_extras.py` |
| `call_signals` | WebRTC offer, answer ва ICE candidate | `app/models/family_extras.py` |
| `email_codes` | рамзҳои муваққатии воридшавӣ бо email | `app/models/email_code.py` |
| `app_bundles` | bundle/patch-и конфигуратсияи мобилӣ | `app/models/app_bundle.py` |
| `site_analytics` | омори боздиди саҳифаҳои сомона | `app/models/analytics.py` |
| `contact_messages` | паёмҳои формаи тамос | `app/models/contact.py` |
| `reviews` | review-ҳои система | `app/models/review.py` |

### 3.2. Маълумоти маҳаллӣ дар телефони Android

Барномаи Flutter барои маълумоти хурд `shared_preferences`-ро истифода мекунад. Дар Android ин маълумот ба SharedPreferences-и дохилии худи барнома меравад ва барномаи дигар одатан ба он дастрасӣ надорад.

Мисолҳои муҳим:

| Маълумоти маҳаллӣ | Калид ё ҷой | Файл |
|---|---|---|
| Bearer token | `nigoh.token` | `mobile/lib/core/session.dart` |
| Нақши дастгоҳ | `nigoh.role` | `mobile/lib/core/session.dart` |
| Номи cache-шудаи корбар | `nigoh.user` | `mobile/lib/core/session.dart` |
| Профили фарзанд пеш аз pairing | `nigoh.child_profile` | `mobile/lib/core/child_profile.dart` |
| Забон | `nigoh.locale` | `mobile/lib/l10n/l10n.dart` |
| Theme | `nigoh.theme_mode` | `mobile/lib/features/settings/theme_mode.dart` |
| Bundle-и конфигуратсияи гирифташуда | SharedPreferences | `mobile/lib/core/bundle_manager.dart` |
| Қоидаҳои бастани барнома | `nigoh_app_control` | `AppBlockMonitorService.kt` |
| PIN ва ҳолати амният | `nigoh_security` | `PinSecurity.kt` |
| Ҳолати web filter | SharedPreferences-и native | `WebFilterVpnService.kt` |

Токени аслии mobile дар телефон нигоҳ дошта мешавад, аммо дар сервер **худи токен не**, танҳо SHA-256 hash-и он дар `mobile_sessions.token_hash` сабт мешавад.

### 3.3. Чӣ чиз дар файлҳои код нигоҳ дошта намешавад?

Калидҳои махфӣ ва паролҳои production бояд дар `.env` бошанд, на дар код. Намунаи номҳои environment variable дар `.env.example` дода шудааст:

- `ADMIN_PASSWORD`;
- OAuth secret-ҳои Google, GitHub ва Apple;
- `OTP_ENCRYPTION_KEY`;
- маълумоти SMTP;
- `GEMINI_API_KEY`;
- маълумоти TURN server.

Файли `app/core/config.py` ин қиматҳоро аз environment мехонад. `.env.example` танҳо намуна аст ва набояд secret-и воқеӣ дошта бошад.

## 4. Локация аз куҷо гирифта мешавад?

Локацияро **сервер намеёбад**. Он аз телефони фарзанд гирифта мешавад.

### Қадамҳои гирифтани локация

1. Android permission-ҳои зеринро талаб мекунад:

   - `ACCESS_COARSE_LOCATION`;
   - `ACCESS_FINE_LOCATION`;
   - `ACCESS_BACKGROUND_LOCATION`;
   - `FOREGROUND_SERVICE_LOCATION`.

   Онҳо дар `mobile/android/app/src/main/AndroidManifest.xml` эълон шудаанд. Экранҳои дархости иҷозат дар `mobile/lib/pages/access_center_page.dart` ва `mobile/lib/features/onboarding/permissions_wizard.dart` ҳастанд.

2. `mobile/lib/features/child/child_sync.dart` бо package-и Flutter-и `geolocator` ҳолати GPS ва permission-ро месанҷад.

3. `Geolocator.getPositionStream()` координатаҳои навро бо `LocationAccuracy.high` мегирад. Барои fix-и даврӣ `getLastKnownPosition()` ва `getCurrentPosition()` низ истифода мешаванд.

4. Аз position ин маълумот омода мешавад:

   - `latitude`;
   - `longitude`;
   - `accuracy`;
   - `speed`;
   - фоизи батарея;
   - `is_online: true`.

5. `mobile/lib/core/api.dart` онро бо чунин endpoint мефиристад:

```http
POST /api/mobile/v2/children/{child_id}/location
Authorization: Bearer <token>
Content-Type: application/json
```

6. Суроғаи пешфарзи production API чунин аст:

```text
https://nigohfamily.qobus.tj
```

Он аз `NIGOH_API_BASE_URL` иваз карда мешавад. Танзим дар `mobile/lib/core/api.dart` аст.

### Фосилаи фиристодан

Дар `child_sync.dart` чунин маҳдудиятҳо ҳастанд:

- fix-и локация тақрибан ҳар 60 сония санҷида мешавад;
- position-и нав зудтар аз як бор дар 60 сония фиристода намешавад;
- heartbeat ҳадди ақал ҳар 5 дақиқа иҷозаи фиристодан медиҳад;
- гирифтани current position time limit-и 20 сония дорад.

Инҳо фосилаи мантиқии код мебошанд. Android метавонад вобаста ба permission, GPS, battery optimization, интернет ва ҳолати process локацияро дертар диҳад. Аз ин рӯ «ҳар 60 сония ҳатман» кафолат нест.

### Оё локация аз Google Maps гирифта мешавад?

Не. Координата аз location service-и Android тавассути `geolocator` меояд. Google Maps SDK дар dependency-ҳои лоиҳа нест.

Барои нишон додани заминаи харита барнома аз ин tile server истифода мекунад:

```text
https://tile.openstreetmap.org/{z}/{x}/{y}.png
```

Ин дар `mobile/lib/features/parent/map_screen.dart` навишта шудааст. `flutter_map` харитаро нишон медиҳад ва `latlong2` бо координатаҳо кор мекунад.

### Оё номи кӯча аз интернет гирифта мешавад?

Дар ҷараёни асосии `child_sync.dart` reverse geocoding нест. Телефон координата, accuracy, speed ва батареяро мефиристад, аммо `address` намефиристад. Яъне харита асосан аз рӯйи latitude/longitude кор мекунад. Майдони `address` дар model ва API мавҷуд аст, вале аз коди ҷории локацияи Flutter ба ягон Google/OSM geocoding service дархост дида намешавад.

## 5. Сервер бо локация чӣ кор мекунад?

Endpoint дар `app/routers/mobile.py`, функсияи `update_mobile_location_v2()` ҷойгир аст.

Сервер бо ҳар location update ин корҳоро мекунад:

1. Bearer token-ро месанҷад.
2. Месанҷад, ки request аз нақши `child` омадааст. Волидайн ҳақ надорад локацияи фарзандро аз номи телефон нависад.
3. Latitude-ро байни `-90..90` ва longitude-ро байни `-180..180` бо Pydantic месанҷад.
4. Локацияи охиринро дар сатри фарзанд дар ҷадвали `children` нав мекунад.
5. Батарея, ҳолати online ва `location_updated_at`-ро нав мекунад.
6. Нуқтаи навро ба `location_points` илова мекунад.
7. Таърихи аз 30 рӯз кӯҳнаро пок мекунад.
8. Қоидаи огоҳии батареяро месанҷад.
9. Геозонаҳоро месанҷад: фарзанд ба хона/мактаб расид ё аз он баромад.
10. Масири бехатарро месанҷад: оғоз, расидан, дур шудан аз corridor ва дер мондан.
11. Тағйиротро дар SQLite commit мекунад.
12. Локацияи навро ба телефон ҷавоб медиҳад.

### Ду ҷойи нигоҳдории локация барои чӣ лозим аст?

- `children.latitude`, `children.longitude`, `children.location_updated_at` — танҳо ҳолати охирин, барои snapshot ва зуд нишон додан дар dashboard.
- `location_points` — таърихи ҳаракат бо вақт, accuracy ва батарея.

Волидайн таърихро аз ин endpoint мехонад:

```http
GET /api/mobile/v2/children/{child_id}/locations?hours=24
```

Endpoint дар `app/routers/mobile_family.py` аст. Аз 1 то 168 соат дархост кардан мумкин аст ва ҷавоб то 1000 нуқта маҳдуд шудааст. Интерфейси ҷорӣ одатан таърихи 24 соатро нишон медиҳад.

### Geofence чӣ тавр ҳисоб мешавад?

`app/core/place_rules.py` масофаро бо формулаи Haversine ҳисоб мекунад.

- Ҷой дорои latitude, longitude ва `radius_meters` аст.
- Барои пешгирии «даромад/баромад»-и пайдарпай дар канори давра, ҳангоми баромадан 40 метр margin истифода мешавад.
- Агар accuracy аз 150 метр бадтар бошад, он нуқта ҳолати ҷойро иваз намекунад.
- Агар notification фаъол бошад, event-и `place_arrive` ё `place_leave` сохта мешавад.
- Қоидаҳои барнома барои ҷой ба телефон ҳам sync мешаванд, то қисми маҳдудкунӣ бе интернет ҳам кор карда тавонад.

### Safe route чӣ тавр кор мекунад?

`app/core/safe_routes.py` нуқтаи GPS-ро нисбат ба хати байни ҷойи оғоз ва анҷом месанҷад.

- route рӯзҳои ҳафта, вақти оғоз, вақти расидан ва паҳнои corridor дорад;
- дуршавӣ танҳо баъди ду нуқтаи пайдарпай тасдиқ мешавад;
- огоҳиҳои такрории дуршавӣ cooldown-и 15 дақиқа доранд;
- расидан ба радиуси ҷойи охир сафарро `arrived` мекунад;
- агар вақти расидан гузарад, ба волидайн ва фарзанд event-и check-in фиристода мешавад;
- вақтҳо бо timezone-и `Asia/Dushanbe` ҳисоб мешаванд.

## 6. Маълумот аз куҷо меояд ва ба куҷо меравад?

| Маълумот | Манбаи аслӣ | Роҳи коркард | Ҷойи нигоҳдорӣ |
|---|---|---|---|
| Ном, email, профил | корбар ё OAuth provider | mobile/web auth API | `users` |
| Парол | корбар | scrypt + salt | hash дар `users`, на пароли одӣ |
| Локация | location service-и Android | `child_sync.dart` → mobile API | `children` + `location_points` |
| Батарея | Android method channel | ҳамроҳи location update | `children` + `location_points` |
| Рӯйхати app-ҳо | Android PackageManager тавассути Kotlin | Flutter sync API | `app_rules` |
| Вақти истифода | Android `UsageStatsManager` | report usage API | `app_usage_daily` |
| Қоидаи block/limit | волидайн | server → snapshot → телефон | `app_rules` + local SharedPreferences |
| Геозона | волидайн дар харита | API + Haversine | `safe_places` |
| Масири бехатар | волидайн | API + route calculation | `safe_routes` |
| Чат | волидайн ё фарзанд | chat API | `chat_messages` |
| SOS | фарзанд | event/API, координата ва батареяи дастрас | `family_events` ва паёми urgent |
| Notification | event-ҳои сервер | long-poll `/api/mobile/v3/events` | `family_events`, баъд Android notification |
| Занг | микрофони ду телефон | WebRTC, server барои signaling | `call_sessions` + `call_signals` |
| Web filter | қоидаи волидайн | local Android VPN/DNS | settings дар `children`, ҳолат local |
| Омори сайт | request-и браузер | middleware-и `app/main.py` | `site_analytics` |
| Танзимоти AI | дастури волидайн | server → Gemini, баъд preview/confirm | қоида танҳо баъди тасдиқ дар база |

## 7. Технологияҳои истифодашуда

### Backend ва база

- **Python** — забони сервер.
- **FastAPI 0.141.1** — REST API, validation, route ва OpenAPI docs.
- **Uvicorn 0.35.0** — ASGI server.
- **SQLAlchemy 2.1.1** — ORM ва кор бо SQLite.
- **Pydantic 2.13.5** — санҷиши request/response schema.
- **SQLite** — базаи асосӣ дар `app/nigoh.db`.
- **Jinja2 3.1.6** — HTML template-и сомона ва админ.
- **HTTPX** — дархостҳои server-to-server ба OAuth, Firebase legacy ва Gemini.
- **PyJWT + cryptography** — token/identity ва рамзгузории қисмҳои амниятӣ.
- **qrcode + Pillow** — QR барои download ё pairing.

Версияҳои дақиқ дар `requirements.txt` ҳастанд.

### Барномаи мобилӣ

- **Flutter / Dart** — интерфейс ва мантиқи умумии mobile.
- **Kotlin** — вазифаҳои native-и Android.
- **geolocator** — гирифтани GPS/location.
- **permission_handler** — permission-ҳои Android.
- **flutter_map + latlong2** — харита ва координатаҳо.
- **http** — пайвастшавӣ ба REST API.
- **shared_preferences** — cache ва settings-и маҳаллӣ.
- **mobile_scanner + qr_flutter** — хондан ва сохтани QR.
- **flutter_webrtc** — занги овозӣ.
- **google_sign_in**, **sign_in_with_apple**, **flutter_web_auth_2** — OAuth/sign-in.
- **image_picker** — интихоби avatar.

Версияҳои дақиқ дар `mobile/pubspec.yaml` ҳастанд.

### Android native

- `AccessibilityService` — зуд дидани app-и кушодашуда ва нишон додани экрани block.
- `UsageStatsManager` — app-и foreground ва вақти истифода.
- Foreground services — app monitor ва notification polling.
- `VpnService` + DNS filter — бастани domain ва SafeSearch дар худи телефон.
- `DevicePolicyManager` / Device Admin — муҳофизати амалҳои ҳассос.
- `PackageInstaller` — насби update-и APK.
- `MethodChannel` — алоқаи Dart бо Kotlin.
- Gradle `9.3.1`, Java/JVM `17`, APK signing v2 ва v3 — аз конфигуратсияи ҷорӣ.

### Сомона ва production

- HTML + CSS + JavaScript;
- Jinja2 template;
- Nginx reverse proxy;
- HTTPS дар production;
- FastAPI/Uvicorn дар `127.0.0.1:8080`, Nginx request-ро ба он мегузаронад.

Конфигуратсия: `deploy/nigohfamily.conf`.

## 8. Кори сервер

`app/main.py` нуқтаи асосии server application аст. Он:

- FastAPI app месозад;
- CORS-ро танҳо барои domain-и расмӣ ва localhost танзим мекунад;
- CSRF origin-и request-ҳои тағйирдиҳандаро месанҷад;
- security header-ҳо мегузорад;
- `/static`-ро хизмат мекунад;
- омори page view-ро дар background менависад;
- ҳангоми startup база ва migration-ро омода мекунад;
- router-ҳои public, auth, admin, mobile, realtime, download, contact ва OTP-ро мепайвандад.

Router-ҳои муҳим:

| Файл | Вазифа |
|---|---|
| `app/routers/mobile_auth.py` | register/login/OAuth/logout ва профили mobile |
| `app/routers/mobile.py` | pairing, snapshot, app sync, location, chat, usage, SOS ва OTA |
| `app/routers/mobile_family.py` | history, settings, places, safe routes, requests ва AI |
| `app/routers/mobile_realtime.py` | long-poll event ва signaling-и WebRTC |
| `app/routers/auth.py` | воридшавии web ва OAuth callback |
| `app/routers/admin.py` | панели админ ва омор |
| `app/routers/otp.py` | email code, TOTP ва recovery code |
| `app/routers/download.py` | APK, QR ва download |
| `app/routers/public.py` | саҳифаҳои public, sitemap ва health |

Ҳуҷҷатҳои интерактивии API ҳангоми кор кардани сервер:

```text
/api/docs
/api/redoc
```

## 9. Notification ва realtime чӣ тавр кор мекунад?

Система барои notification-и асосии ҷорӣ Firebase Cloud Messaging-ро истифода намекунад.

Раванди ҷорӣ:

1. Сервер event-ро дар `family_events` месозад.
2. `NotifyService.kt` endpoint-и `/api/mobile/v3/events`-ро бо long-poll мехонад.
3. Агар event нав бошад, Android notification, vibration ё full-screen alert месозад.
4. Барои SOS ва занг channel/alert-и махсус истифода мешавад.

Дар код модули `firebase_mobile.py` ҳанӯз ҳаст, аммо он танҳо барои санҷидани Firebase ID token-и build-ҳои кӯҳна истифода мешавад. Он базаи Firebase нест ва ҷараёни асосии notification-и нав низ FCM нест.

## 10. Занг чӣ тавр кор мекунад?

- Аудио байни ду телефон бо **WebRTC** меравад.
- Сервер худи аудиоро дар SQLite нигоҳ намедорад.
- Сервер ҳолати занг ва signaling-и `offer`, `answer`, `ICE candidate`-ро нигоҳ медорад.
- Бо нобаёнӣ Google STUN server-ҳо дода мешаванд.
- Агар `TURN_URLS`, `TURN_USERNAME`, `TURN_PASSWORD` дар environment гузошта шаванд, TURN ҳам истифода мешавад.
- Permission-ҳои `RECORD_AUDIO` ва `MODIFY_AUDIO_SETTINGS` дар AndroidManifest ҳастанд.

Файлҳои асосӣ:

- `mobile/lib/features/call/rtc_engine.dart`;
- `mobile/lib/features/call/call_controller.dart`;
- `app/routers/mobile_realtime.py`;
- `app/models/family_extras.py`.

## 11. Назорати барномаҳо ва вақти экран

1. Kotlin рӯйхати package-ҳои насбшударо аз Android мехонад.
2. `UsageStatsManager` вақти истифода ва app-и foreground-ро муайян мекунад.
3. Flutter маълумотро ба API sync мекунад.
4. Сервер рӯйхат, лимит ва schedule-ро дар `app_rules` нигоҳ медорад.
5. Телефони фарзанд snapshot-ро гирифта, қоидаҳоро дар `nigoh_app_control` local нигоҳ медорад.
6. `NIGOHAccessibilityService.kt` ва `AppBlockMonitorService.kt` app-и кушодашударо месанҷанд.
7. Агар app blocked ё limit тамом бошад, `BlockedActivity.kt` ё overlay кушода мешавад.

Қоидаҳои local барои он лозиманд, ки block ҳатто ҳангоми муваққатан набудани интернет иҷро шавад.

## 12. Web filter чӣ тавр кор мекунад?

`WebFilterVpnService.kt` VPN-и маҳаллӣ месозад ва DNS request-ҳоро коркард мекунад. `WebFilterDns.kt` domain-ҳои манъшуда, SafeSearch ва сатҳи `kids` ё `teen`-ро татбиқ мекунад.

- Ин VPN барои фиристодани тамоми traffic ба сервери NIGOH сохта нашудааст; мантиқи асосӣ local DNS filtering аст.
- Ҳолати хоҳишшуда дар server нигоҳ дошта мешавад.
- Ҳолати воқеии фаъол/хомӯш будани filter аз телефон ба server report мешавад.
- Агар filter хомӯш шавад, система метавонад event созад.

## 13. Хизматҳои беруна: аз куҷо чӣ гирифта мешавад?

| Хизмат | Барои чӣ истифода мешавад | Чӣ маълумот меравад/меояд |
|---|---|---|
| OpenStreetMap tile server | заминаи харита | device tile-и қисми намоёнро мегирад; координата дар URL-и tile мустақим нест, аммо IP ва минтақаи харита ба provider маълум шуда метавонад |
| Google OAuth | воридшавӣ | ID token, email-и тасдиқшуда, ном ва avatar |
| GitHub OAuth/API | воридшавӣ | OAuth code/token ва профили тасдиқшуда |
| Apple Sign In | воридшавӣ | identity token, subject/email вобаста ба Apple |
| Google Identity Toolkit/Firebase | танҳо compatibility-и token-и build-и кӯҳна | Firebase ID token санҷида мешавад |
| Gemini API | NIGOH AI | prompt-и сохтаи сервер; калид танҳо дар server мемонад |
| SMTP provider | рамзи воридшавӣ бо email | суроғаи email ва коди якдафъаина |
| Google STUN | WebRTC connectivity | metadata-и ICE/network барои пайвасти занг |
| TURN-и интихобӣ | relay-и WebRTC | аудио метавонад аз TURN relay гузарад, агар direct connection нашавад |

Муҳим: Gemini key ба APK ё ҷавоби API фиристода намешавад. Дар ҷараёни AI қоидаҳои сохторӣ аввал ҳамчун preview меоянд; тағйироти назоратӣ бояд аз тарафи волидайн тасдиқ шавад.

## 14. Амният

- Паролҳо бо **scrypt + salt-и алоҳида** hash мешаванд (`app/core/security.py`).
- Mobile session token тасодуфӣ аст; server танҳо SHA-256 hash-и онро нигоҳ медорад.
- Mobile bearer session 180 рӯз TTL дорад ва logout онро аз база нест мекунад.
- Request-ҳои auth rate limit доранд.
- Pydantic навъ ва ҳудуди payload-ро месанҷад.
- SQLAlchemy query-ҳои параметрдорро истифода мекунад.
- HTTPS дар production пешбинӣ шудааст; Android cleartext traffic-ро манъ мекунад.
- CORS, CSRF origin check, CSP, HSTS ва security header-ҳо дар `app/main.py` ҳастанд.
- OTP/TOTP, recovery code ва email code дастгирӣ мешаванд.
- Secret-ҳо бояд дар `.env` бошанд.
- Android backup бо `android:allowBackup="false"` хомӯш аст.

Нуктаи муҳим: web session-ҳои сомона дар `app/core/security.py` дар RAM-и process нигоҳ дошта мешаванд. Бо restart-и server онҳо аз байн мераванд. Mobile session-ҳо бошанд дар SQLite ҳастанд ва баъди restart мемонанд.

## 15. Махфият ва мӯҳлати нигоҳдорӣ

Дар `app/crud/crud_privacy.py` чунин қоидаҳо ҳастанд:

- location history баъди **30 рӯз** пок мешавад;
- интерфейси волидайн одатан 24 соати охирро нишон медиҳад;
- IP ва user-agent-и analytics баъди **180 рӯз** anonymize мешаванд, аммо рақами умумии event мемонад;
- ҳангоми хориҷ кардани фарзанд history-и location, chat, place, route, event, request ва call тоза мешавад;
- ҳангоми пурра нест кардани маълумоти фарзанд app rules ва usage низ пок мешаванд.

## 16. Backup ва deployment

- Backup-и production: `scripts/backup_production.py`.
- Deployment: `scripts/deploy_production.py`.
- Nginx config: `deploy/nigohfamily.conf`.
- HTTPS setup: `deploy/setup_https.sh`.
- Оғози маҳаллӣ: `run.py` ё `start.sh`.

Барои оғози одии маҳаллӣ:

```bash
python run.py
```

`run.py` аввал port-и озодро аз `8080`, `8000`, `8081`, `8888`, `5000` интихоб мекунад. Дар production Nginx ба Uvicorn-и `127.0.0.1:8080` proxy мекунад.

Пеш аз backup ё интиқоли сервер муҳимтарин файлҳои маълумотӣ инҳоянд:

1. `app/nigoh.db` — ҳамаи маълумоти асосӣ;
2. `.env` — secret ва танзимоти production;
3. APK/release files ва signing key — барои сохтани update-и ҳамон application ID.

Secret, `.env`, signing keystore ва backup-и база набояд public карда шаванд.

## 17. Файлҳои муҳим барои зуд ёфтани мантиқ

| Савол | Файл |
|---|---|
| База куҷост? | `app/core/config.py`, `app/db/session.py` |
| Ҷадвалҳо чӣ гунаанд? | `app/models/*.py` |
| Migration куҷост? | `app/db/init_db.py` |
| Локация дар телефон куҷо гирифта мешавад? | `mobile/lib/features/child/child_sync.dart` |
| Локация ба кадом API меравад? | `mobile/lib/core/api.dart` |
| Сервер локацияро куҷо қабул мекунад? | `app/routers/mobile.py` |
| Таърихи локация куҷо дода мешавад? | `app/routers/mobile_family.py` |
| Geofence чӣ тавр ҳисоб мешавад? | `app/core/place_rules.py` |
| Safe route чӣ тавр ҳисоб мешавад? | `app/core/safe_routes.py` |
| Харита аз куҷо меояд? | `mobile/lib/features/parent/map_screen.dart` |
| Permission-ҳои Android куҷоянд? | `mobile/android/app/src/main/AndroidManifest.xml` |
| App block куҷост? | `AppBlockMonitorService.kt`, `NIGOHAccessibilityService.kt` |
| Web filter куҷост? | `WebFilterVpnService.kt`, `WebFilterDns.kt` |
| Notification куҷост? | `NotifyService.kt`, `app/routers/mobile_realtime.py` |
| Login ва token куҷост? | `app/core/mobile_auth.py`, `mobile/lib/core/session.dart` |
| AI куҷост? | `app/core/gemini_ai.py`, `app/routers/mobile_family.py` |
| Танзимоти домен ва secret куҷост? | `app/core/config.py`, `.env`, `.env.example` |

## 18. Ҷавобҳои кӯтоҳ ба саволҳои асосӣ

**Маълумоти барнома дар куҷо нигоҳ дошта мешавад?**  
Маълумоти server дар `app/nigoh.db` (SQLite), маълумоти хурди local дар Android SharedPreferences.

**Локация аз куҷо гирифта мешавад?**  
Аз location service-и телефони фарзанд тавассути package-и `geolocator`, бо permission-и Android.

**Харита аз куҷо меояд?**  
Аз tile-ҳои OpenStreetMap; интерфейс бо `flutter_map` сохта шудааст.

**Оё server GPS мегирад?**  
Не. Server GPS hardware надорад; телефон координатаро ба server мефиристад.

**Server бо location чӣ мекунад?**  
Онро месанҷад, location-и охирин ва history-ро нигоҳ медорад, батарея/online-ро нав мекунад, geofence ва safe route-ро месанҷад ва event месозад.

**Оё Firebase базаи асосӣ аст?**  
Не. Базаи асосӣ SQLite аст. Firebase танҳо барои compatibility-и санҷиши token-и build-ҳои кӯҳна мондааст.

**Оё notification аз FCM меояд?**  
Дар ҷараёни ҷорӣ не. Android `NotifyService` event-ҳои server-ро бо long-poll мегирад.

**Оё server аудиои зангро сабт мекунад?**  
Не. Аудио бо WebRTC байни дастгоҳҳо меравад; server signaling ва ҳолати зангро идора мекунад.

**Барнома бе интернет чӣ кор карда метавонад?**  
Қоидаҳои қаблан sync-шудаи app blocking, баъзе schedule ва place rule дар телефон local мемонанд. Вале фиристодани location, notification-и server, chat ва нав шудани қоидаҳо интернет мехоҳанд.

## 19. Хулоса

NIGOH Family архитектураи server-и худӣ дорад. Телефони фарзанд маълумоти воқеии дастгоҳро ҷамъ мекунад, FastAPI онро қабул ва дар SQLite нигоҳ медорад, телефони волидайн онро аз API мехонад. Kotlin назорати амиқи Android-ро иҷро мекунад, Flutter интерфейс ва ҳамоҳангсозиро идора мекунад, Python/FastAPI бошад маркази auth, маълумот, қоида, history, event ва ҳисобот аст.

Муҳимтарин ҷавобҳо:

- база: `app/nigoh.db`;
- server: FastAPI + SQLAlchemy + SQLite;
- mobile: Flutter/Dart + Kotlin;
- location: Android → `geolocator` → HTTPS API → SQLite;
- map: OpenStreetMap tiles;
- geofence ва safe route: дар server бо координатаҳои фиристодаи телефон ҳисоб мешаванд;
- local offline rules: Android SharedPreferences;
- production domain: `https://nigohfamily.qobus.tj`.
