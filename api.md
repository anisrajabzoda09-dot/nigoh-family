# API-ҳои лоиҳаи NIGOH Family

Ин ҳуҷҷат аз рӯйи коди воқеии лоиҳа тартиб дода шудааст. Дар он нишон дода мешавад, ки кадом API фаъолона истифода мешавад, ба кадом ширкат ё сомона тааллуқ дорад, credential аз куҷо гирифта мешавад, дар кадом файл пайваст шудааст ва кадом маълумот фиристода мешавад.

> Муҳим: дар ин файл ягон API key ё secret-и воқеӣ навишта намешавад. Secret-ҳо бояд танҳо дар `.env`-и хусусии сервер нигоҳ дошта шаванд.

## 1. Ҷавоби кӯтоҳ: кадом API ҳаст ва кадомаш нест?

| API ё хизмат | Ҳолат дар лоиҳа | Соҳиб/сомона | Барои чӣ |
|---|---|---|---|
| NIGOH REST API | ✅ Ҳаст, асосии система | сервери худӣ — `nigohfamily.qobus.tj` | auth, оила, location, app rules, chat, reports ва ғайра |
| Gemini API | ✅ Дар код ҳаст, бо key фаъол мешавад | Google AI | ёрдамчии NIGOH AI, rule preview, weekly summary, app category |
| Google OAuth/OpenID | ✅ Дар код ҳаст, бо credential фаъол мешавад | Google Cloud | воридшавӣ бо Google |
| GitHub OAuth + REST API | ✅ Дар код ҳаст, бо credential фаъол мешавад | GitHub | воридшавӣ ва гирифтани профил/email |
| Sign in with Apple | ✅ Дар код ҳаст, бо credential фаъол мешавад | Apple Developer | воридшавӣ бо Apple |
| Firebase Identity Toolkit | ⚠️ Танҳо барои compatibility-и build-и кӯҳна | Google Firebase | санҷидани Firebase ID token-и кӯҳна |
| OpenStreetMap Tiles | ✅ Фаъол, key намехоҳад | OpenStreetMap | заминаи харита |
| Google STUN | ✅ Фаъол, key намехоҳад | Google | ёфтани роҳи пайвасти WebRTC |
| TURN | ⚙️ Ихтиёрӣ | server/provider-и интихобшуда | relay барои занги WebRTC |
| SMTP | ⚙️ Ихтиёрӣ | email provider-и интихобшуда | фиристодани рамзи воридшавӣ ба email |
| Grok API | ❌ Дар код нест | xAI | истифода намешавад |
| Groq API | ❌ Дар код нест | Groq, ширкати дигар | истифода намешавад |
| OpenAI API / ChatGPT API | ❌ Дар код нест | OpenAI | истифода намешавад |
| Claude API | ❌ Дар код нест | Anthropic | истифода намешавад |
| Google Maps API | ❌ Дар код нест | Google Maps Platform | харита аз OSM аст, на Google Maps |
| Firebase Cloud Messaging | ❌ Дар ҷараёни notification истифода намешавад | Firebase | notification бо long-poll-и сервер меояд |

## 2. NIGOH REST API — API-и худи лоиҳа

Ин API аз ягон сомонаи бегона гирифта нашудааст. Он дар ҳамин лоиҳа бо **Python + FastAPI** сохта шудааст.

### Суроға

```text
https://nigohfamily.qobus.tj
```

Суроғаи пешфарз дар `mobile/lib/core/api.dart`:

```dart
const nigohApiBaseUrl = String.fromEnvironment(
  'NIGOH_API_BASE_URL',
  defaultValue: 'https://nigohfamily.qobus.tj',
);
```

Барои development онро бо `NIGOH_API_BASE_URL` иваз кардан мумкин аст.

### Технология

- FastAPI — route ва REST API;
- Uvicorn — server;
- Pydantic — санҷиши JSON payload;
- SQLAlchemy — кор бо база;
- SQLite — `app/nigoh.db`;
- HTTPS + JSON;
- `Authorization: Bearer <token>` барои mobile;
- session cookie барои website.

### Endpoint-ҳои асосӣ

| Гурӯҳ | Намунаи endpoint | Вазифа |
|---|---|---|
| Mobile auth | `/api/mobile/v3/auth/login` | воридшавӣ |
| Профил | `/api/mobile/v3/me` | маълумоти корбар |
| Pairing | `/api/mobile/v2/pair` | пайваст кардани волидайн ва фарзанд |
| Snapshot | `/api/mobile/v2/snapshot` | гирифтани ҳолати пурраи оила |
| Location | `/api/mobile/v2/children/{id}/location` | фиристодани локацияи фарзанд |
| Location history | `/api/mobile/v2/children/{id}/locations` | таърихи ҳаракат |
| App sync | `/api/mobile/v2/children/{id}/apps/sync` | рӯйхати app-ҳои телефон |
| App rule | `/api/mobile/v2/children/{id}/apps/{package}` | block/limit/schedule |
| Usage | `/api/mobile/v2/children/{id}/usage` | вақти истифода |
| Chat | `/api/mobile/v2/children/{id}/chat` | паёмҳо |
| Events | `/api/mobile/v3/events` | long-poll notification |
| Calls | `/api/mobile/v3/calls` | WebRTC signaling |
| AI | `/api/mobile/v2/children/{id}/ai/...` | NIGOH AI |
| Version | `/api/mobile/version` | OTA update |
| API docs | `/api/docs` | Swagger/OpenAPI |

Файлҳои асосӣ:

- `app/main.py`;
- `app/routers/mobile.py`;
- `app/routers/mobile_auth.py`;
- `app/routers/mobile_family.py`;
- `app/routers/mobile_realtime.py`;
- `mobile/lib/core/api.dart`.

Рӯйхати васеи endpoint-ҳо дар `docs/MOBILE_API.md` мавҷуд аст.

## 3. Gemini API — NIGOH AI

### Оё Gemini ҳаст?

Бале. Gemini ягона AI model API-и дар backend пайвастшуда мебошад.

### Аз кадом сомона гирифта мешавад?

- Сомонаи сохтани API key: [Google AI Studio](https://aistudio.google.com/app/apikey)
- Ҳуҷҷатҳои расмӣ: [Gemini API documentation](https://ai.google.dev/gemini-api/docs)
- Роҳнамои API key: [Using Gemini API keys](https://ai.google.dev/gemini-api/docs/api-key)

### Endpoint-и истифодашаванда

Base URL-и пешфарз:

```text
https://generativelanguage.googleapis.com/v1beta
```

Endpoint аз model сохта мешавад:

```text
POST {GEMINI_API_URL}/models/{GEMINI_MODEL}:generateContent
```

Authentication:

```http
x-goog-api-key: <GEMINI_API_KEY>
```

### Environment variable-ҳо

```dotenv
GEMINI_API_KEY=
GEMINI_MODEL=gemini-3.1-flash-lite
GEMINI_API_URL=https://generativelanguage.googleapis.com/v1beta
GEMINI_TIMEOUT_SECONDS=60
```

`GEMINI_API_KEY` ҳатмист. Агар он холӣ бошад, endpoint-и AI ҷавоби `503` медиҳад, вале location, chat, app blocking ва дигар вазифаҳо кор мекунанд.

### Дар кадом файл аст?

- Танзимот: `app/core/config.py`;
- Дархости HTTP ба Google: `app/core/gemini_ai.py`;
- Endpoint ва prompt-ҳо: `app/routers/mobile_family.py`;
- Намунаи environment: `.env.example`;
- Роҳнамои дохилӣ: `docs/GEMINI_AI_SETUP.md`.

### Барои чӣ истифода мешавад?

1. Табдил додани фармони одии волидайн ба preview-и rule.
2. Хулосаи ҳафтаинаи screen time.
3. Ҷавоб ба саволҳои ёрирасон дар бораи танзимоти parental control.
4. Пешниҳоди category барои app-ҳои насбшуда.

### Кадом маълумот ба Gemini меравад?

Вобаста ба endpoint:

- rule preview: синни фарзанд, дастури волидайн, package/app name, category, ҳолати block ва limit;
- weekly summary: сана, номи app ва дақиқаҳои истифодаи ҷамъшудаи 7 рӯз;
- AI help: саволи навиштаи волидайн;
- category preview: package name ва app name.

Ҷавоби одии «фарзанд куҷост, батарея чанд аст?» дар `/ai/agent` аз маълумоти server **локалӣ** сохта мешавад ва location facts ба Gemini фиристода намешавад. Ном, location, chat ва сурат ба weekly summary низ фиристода намешаванд.

### Қоидаҳои амниятӣ

- key танҳо дар server мемонад;
- key ба Flutter, APK ё API response намеравад;
- AI rule аввал preview аст;
- волидайн бояд apply-ро тасдиқ кунад;
- package name бо рӯйхати воқеии app-ҳо санҷида мешавад;
- phone, SMS, Settings, System UI ва NIGOH бо пешниҳоди AI баста намешаванд;
- ҷавоб бо JSON schema ва Pydantic дубора санҷида мешавад;
- endpoint-ҳо rate limit доранд.

### Нуктаи версияи model

Дар `app/core/config.py` ва `.env.example` default чунин аст:

```text
gemini-3.1-flash-lite
```

Аммо `docs/GEMINI_AI_SETUP.md` намунаи `gemini-3.5-flash-lite` медиҳад. Model-и воқеии production-ро қимати `GEMINI_MODEL` дар `.env` муайян мекунад. Пеш аз deployment бояд model-и дар ҳисоби Google AI дастрас интихоб шавад; ба номи default-и код кӯр-кӯрона такя кардан лозим нест.

## 4. Grok API ва Groq API

### Grok/xAI

**Grok API дар ин лоиҳа пайваст нашудааст.** Дар код ин чизҳо вуҷуд надоранд:

- `XAI_API_KEY`;
- `api.x.ai`;
- xAI SDK;
- Grok model name;
- route ё service-и Grok.

Сомонаҳои расмӣ, агар баъдтар пайваст кардан лозим шавад:

- API key: [xAI Console](https://console.x.ai/)
- Ҳуҷҷатҳо: [xAI API documentation](https://docs.x.ai/)

Одатан environment variable-и он `XAI_API_KEY` ном дорад, аммо ҳоло ба `.env.example` ва backend-и NIGOH илова нашудааст.

### Groq — бо Grok як чиз нест

**Groq** номи inference platform-и дигар аст; он ба Grok-и xAI баробар нест. Groq ҳам дар лоиҳа истифода нашудааст.

- Сомона: [Groq Console](https://console.groq.com/)
- Ҳуҷҷатҳо: [Groq API Docs](https://console.groq.com/docs/quickstart)

### Оё Gemini ва Grok якҷоя истифода мешаванд?

Не. Дар ҳолати ҷории код танҳо adapter-и `gemini_ai.py` вуҷуд дорад. Барои илова кардани Grok ё Groq бояд adapter-и нав, environment variable-и нав, timeout/error handling, schema validation, privacy policy ва test-ҳо сохта шаванд.

## 5. Google OAuth 2.0 ва OpenID Connect

### Аз кадом сомона credential гирифта мешавад?

- [Google Cloud Console](https://console.cloud.google.com/)
- [Google Cloud Credentials](https://console.cloud.google.com/apis/credentials)
- [Ҳуҷҷатҳои OAuth 2.0](https://developers.google.com/identity/protocols/oauth2/)

### Environment variable-ҳо

```dotenv
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_REDIRECT_URI=https://nigohfamily.qobus.tj/auth/google/callback
GOOGLE_MOBILE_CLIENT_IDS=
```

### Endpoint-ҳои Google дар код

```text
https://accounts.google.com/o/oauth2/v2/auth
https://oauth2.googleapis.com/token
https://openidconnect.googleapis.com/v1/userinfo
https://oauth2.googleapis.com/tokeninfo
```

### Барои чӣ истифода мешавад?

- воридшавии website бо authorization code;
- воридшавии Android бо Google ID token;
- гирифтани `sub`, email-и тасдиқшуда, name ва picture;
- пайваст кардани identity ба user-и SQLite.

Файлҳо:

- `app/core/config.py`;
- `app/routers/auth.py`;
- `app/core/mobile_auth.py`;
- `mobile/lib/core/session.dart`;
- `docs/GOOGLE_OAUTH_SETUP.md`.

`GOOGLE_CLIENT_SECRET` танҳо барои server аст. Client ID махфӣ ҳисоб намешавад, аммо redirect URI ва allowed audience бояд дуруст маҳдуд шаванд.

## 6. GitHub OAuth ва GitHub REST API

### Аз кадом сомона гирифта мешавад?

- Сохтани OAuth App: [GitHub Developer Settings](https://github.com/settings/developers)
- Ҳуҷҷатҳои расмӣ: [Creating a GitHub OAuth App](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/creating-an-oauth-app)

### Environment variable-ҳо

```dotenv
GITHUB_CLIENT_ID=
GITHUB_CLIENT_SECRET=
GITHUB_REDIRECT_URI=https://nigohfamily.qobus.tj/auth/github/callback
GITHUB_APP_SCHEME=nigohfamily
```

### Endpoint-ҳо

```text
https://github.com/login/oauth/authorize
https://github.com/login/oauth/access_token
https://api.github.com/user
https://api.github.com/user/emails
```

### Чӣ гирифта мешавад?

- GitHub user ID;
- login;
- name;
- avatar URL;
- email-и verified, беҳтараш primary.

Файлҳои асосӣ:

- `app/core/github_auth.py`;
- `app/routers/auth.py`;
- `app/routers/mobile_auth.py`;
- `mobile/lib/core/session.dart`;
- `docs/GITHUB_SIGNIN_SETUP.md`.

Mobile flow ticket-и яккарата ва nonce истифода мекунад. `GITHUB_CLIENT_SECRET` набояд дар app ё repository гузошта шавад.

## 7. Sign in with Apple

### Аз кадом сомона гирифта мешавад?

- [Apple Developer Account](https://developer.apple.com/account/)
- [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list)
- [Configure Sign in with Apple for the web](https://developer.apple.com/help/account/capabilities/configure-sign-in-with-apple-for-the-web/)

### Environment variable-ҳо

```dotenv
APPLE_CLIENT_ID=
APPLE_TEAM_ID=
APPLE_KEY_ID=
APPLE_PRIVATE_KEY_PATH=
# ё APPLE_PRIVATE_KEY=
APPLE_REDIRECT_URI=https://nigohfamily.qobus.tj/auth/apple/callback
APPLE_MOBILE_CLIENT_IDS=
```

### Endpoint-ҳои Apple

```text
https://appleid.apple.com/auth/authorize
https://appleid.apple.com/auth/token
https://appleid.apple.com/auth/keys
```

### Чӣ кор мекунад?

- authorization code-ро ба identity token иваз мекунад;
- JWKS-и Apple-ро барои санҷиши имзо мегирад;
- issuer, audience, expiry ва nonce-ро месанҷад;
- Apple subject ID, email ва номи дастрасро ба user мепайвандад.

Файлҳо:

- `app/core/apple_auth.py`;
- `app/core/config.py`;
- `app/routers/auth.py`;
- `app/routers/mobile_auth.py`;
- `mobile/lib/core/session.dart`;
- `docs/APPLE_SIGNIN_SETUP.md`.

Файли `.p8` private key аст ва ҳеҷ гоҳ набояд ба Git, APK ё ҳуҷҷати public дарояд.

## 8. Firebase Identity Toolkit — танҳо legacy compatibility

### Ҳолат

Firebase базаи асосии NIGOH нест. Firestore, Realtime Database ва FCM дар ҷараёни асосӣ истифода намешаванд. Модули `app/core/firebase_mobile.py` танҳо bearer token-и build-ҳои кӯҳнаро месанҷад.

### Сомона

- [Firebase Console](https://console.firebase.google.com/)
- [Firebase API key documentation](https://firebase.google.com/docs/projects/api-keys)

### Endpoint

```text
POST https://identitytoolkit.googleapis.com/v1/accounts:lookup?key={FIREBASE_WEB_API_KEY}
```

### Танзимот

```dotenv
FIREBASE_PROJECT_ID=
FIREBASE_WEB_API_KEY=
```

API key-и Firebase project identifier аст; authorization-и user аз ID token меояд. Бо вуҷуди ин, key бояд танҳо барои Firebase API-ҳои зарурӣ restricted бошад. Gemini key бояд аз Firebase key ҷудо бошад.

Файлҳо:

- `app/core/firebase_mobile.py`;
- `app/core/mobile_auth.py`;
- `app/core/config.py`.

## 9. OpenStreetMap — харита

### Оё Google Maps API истифода мешавад?

Не. Google Maps API key ё SDK дар лоиҳа нест.

### Манбаи харита

```text
https://tile.openstreetmap.org/{z}/{x}/{y}.png
```

Ин URL дар `mobile/lib/features/parent/map_screen.dart` истифода шудааст. Package-ҳо:

- `flutter_map`;
- `latlong2`.

OpenStreetMap tile key намехоҳад, вале ин server-и ҷамъиятӣ ва best-effort аст. Қоидаҳои расмии истифода: [OpenStreetMap Tile Usage Policy](https://operations.osmfoundation.org/policies/tiles/).

Барнома `userAgentPackageName: tj.nigoh.nigoh_family_parent` мефиристад. Аммо дар `map_screen.dart` attribution-и намоёни `© OpenStreetMap contributors` дида намешавад. Барои риояи policy онро илова карда, cache ва манъи bulk download-ро низ санҷидан лозим аст.

### Локация аз OSM намеояд

OSM танҳо расми заминаи харитаро медиҳад. Latitude ва longitude аз GPS/location service-и Android тавассути `geolocator` гирифта мешаванд. Дар код reverse-geocoding API барои табдили координата ба номи кӯча нест.

## 10. WebRTC: Google STUN ва TURN

### Google STUN

Server ба барнома чунин STUN URL медиҳад:

```text
stun:stun.l.google.com:19302
stun:stun1.l.google.com:19302
```

STUN API key намехоҳад. Он ба WebRTC барои фаҳмидани network address ва сохтани peer-to-peer connection кумак мекунад. Аудиои занг дар SQLite нигоҳ дошта намешавад.

### TURN

TURN ихтиёрӣ аст, вале барои mobile network ё NAT-и сахт зарур шуда метавонад:

```dotenv
TURN_URLS=turn:turn.example.com:3478?transport=udp,turn:turn.example.com:3478?transport=tcp
TURN_USERNAME=
TURN_PASSWORD=
```

NIGOH provider-и муайяни TURN-ро маҷбур намекунад. Метавон server-и худӣ, масалан [coturn](https://github.com/coturn/coturn), ё provider-и дигар истифода кард.

Файлҳо:

- `app/routers/mobile_realtime.py`;
- `mobile/lib/features/call/rtc_engine.dart`;
- `mobile/lib/features/call/call_controller.dart`.

## 11. SMTP — API не, протоколи email

SMTP барои фиристодани email code истифода мешавад. Ин HTTP API нест. Provider метавонад hosting mail, Gmail SMTP, Microsoft, SendGrid SMTP, Mailgun SMTP ё server-и худӣ бошад.

```dotenv
SMTP_HOST=
SMTP_PORT=587
SMTP_USER=
SMTP_PASSWORD=
SMTP_FROM=
SMTP_SSL=false
```

Файлҳо:

- `app/core/config.py`;
- `app/core/otp.py`.

Агар `SMTP_HOST` ва `SMTP_FROM` набошанд, фиристодани рамзи email фаъол намешавад.

## 12. Notification API

Дар версияи ҷорӣ FCM notification API истифода намешавад.

Раванд:

```text
family_events дар SQLite
        ↓
GET /api/mobile/v3/events  (long-poll)
        ↓
NotifyService.kt
        ↓
Android local notification / vibration / full-screen alert
```

Яъне notification аз NIGOH REST API гирифта мешавад. Файлҳо:

- `app/core/events.py`;
- `app/routers/mobile_realtime.py`;
- `mobile/android/app/src/main/kotlin/.../NotifyService.kt`.

## 13. CDN ва font — API нестанд, вале сомона ба онҳо пайваст мешавад

| Домен | Чӣ гирифта мешавад | Ҷойи истифода |
|---|---|---|
| `fonts.googleapis.com` | CSS-и Google Fonts | саҳифаҳои сайт, auth ва admin |
| `fonts.gstatic.com` | файлҳои font | browser |
| `cdn.tailwindcss.com` | Tailwind browser script | баъзе template-ҳои demo/landing |
| `cdnjs.cloudflare.com` | Three.js, Tween.js, Font Awesome | landing ва 3D pages |
| `cdn.jsdelivr.net` | OrbitControls | 3D page |

Инҳо authentication ё AI API нестанд. Онҳо asset/CDN мебошанд. Permission-и онҳо дар Content Security Policy-и `app/main.py` низ нишон дода шудааст.

## 14. API key-ҳо дар куҷо нигоҳ дошта мешаванд?

Server аз файли зерин мехонад:

```text
.env
```

Намунаи бехатар:

```text
.env.example
```

Loading дар `app/core/config.py`:

```python
load_dotenv(os.path.join(PROJECT_DIR, ".env"))
```

### Дар `.env` нигоҳ доред

- `GEMINI_API_KEY`;
- `GOOGLE_CLIENT_SECRET`;
- `GITHUB_CLIENT_SECRET`;
- `APPLE_PRIVATE_KEY` ё роҳи `.p8`;
- `SMTP_PASSWORD`;
- `TURN_PASSWORD`;
- `OTP_ENCRYPTION_KEY`;
- admin password.

### Дар APK ё Git нагузоред

- Gemini API key;
- OAuth client secret;
- Apple `.p8` private key;
- SMTP password;
- TURN password;
- production `.env`.

Агар key тасодуфан дар Git, screenshot, chat ё terminal log пайдо шавад, онро фавран revoke/rotate кардан лозим аст.

## 15. API credential аз кадом сомона гирифта мешавад?

| Credential | Сомонаи гирифтан | Ба куҷо гузоштан |
|---|---|---|
| Gemini API key | [Google AI Studio](https://aistudio.google.com/app/apikey) | `.env` → `GEMINI_API_KEY` |
| Google OAuth Client ID/Secret | [Google Cloud Credentials](https://console.cloud.google.com/apis/credentials) | `.env` |
| GitHub Client ID/Secret | [GitHub Developer Settings](https://github.com/settings/developers) | `.env` |
| Apple Services ID/Key | [Apple Developer Account](https://developer.apple.com/account/) | `.env` + private `.p8` file |
| Firebase project key | [Firebase Console](https://console.firebase.google.com/) | server config, танҳо legacy verification |
| Grok/xAI key | [xAI Console](https://console.x.ai/) | ҳоло истифода намешавад |
| Groq key | [Groq Console](https://console.groq.com/) | ҳоло истифода намешавад |
| TURN credential | provider ё TURN server-и худӣ | `.env` |
| SMTP credential | email provider | `.env` |

## 16. Чӣ тавр фаҳмем API фаъол аст?

### NIGOH API

```text
GET https://nigohfamily.qobus.tj/health
GET https://nigohfamily.qobus.tj/api/docs
```

### Gemini

- `GEMINI_API_KEY` бояд дар `.env` бошад;
- `GEMINI_MODEL` бояд model-и дастрас бошад;
- server restart шавад;
- AI endpoint набояд `503` диҳад.

### Google/GitHub/Apple

- credential-ҳо дар `.env` бошанд;
- redirect URI дар provider айнан мувофиқ бошад;
- тугмаи sign-in пайдо шавад;
- callback бе mismatch баргардад.

### SMTP

- host/port/from гузошта шаванд;
- TLS ё SSL бо provider мувофиқ бошад;
- email code расад.

### TURN

- `TURN_URLS` ва credential гузошта шаванд;
- `/api/mobile/v3/calls/config` TURN server-ро баргардонад;
- занг дар mobile network-и гуногун санҷида шавад.

## 17. Хулоса

API-и асосии NIGOH — server-и худии FastAPI аст. Аз AI provider танҳо **Google Gemini API** пайваст шудааст. **Grok/xAI, Groq, OpenAI ва Claude дар код нестанд**. Google, GitHub ва Apple барои login истифода мешаванд; Firebase танҳо compatibility-и token-и кӯҳна аст; OpenStreetMap заминаи харитаро медиҳад; Google STUN ва TURN барои WebRTC мебошанд; SMTP рамзи email мефиристад.

Нақшаи кӯтоҳ:

```text
Flutter/Kotlin app
      │
      ├── NIGOH FastAPI ── SQLite
      │        ├── Gemini API (AI)
      │        ├── Google OAuth
      │        ├── GitHub OAuth/API
      │        ├── Apple Sign In
      │        ├── Firebase token lookup (legacy)
      │        └── SMTP
      │
      ├── OpenStreetMap tiles (map)
      └── STUN/TURN (WebRTC call)

Grok / Groq / OpenAI / Claude → пайваст нашудаанд
```
