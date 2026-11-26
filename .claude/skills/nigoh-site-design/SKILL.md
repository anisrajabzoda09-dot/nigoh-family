---
name: nigoh-site-design
description: Design and rebuild pages of the NIGOH Family website (https://nigoh.family.tj, server 161.97.138.84) and its admin panel — modern, clean, one topic per page, TJ/RU/EN, light+dark. Use when the user asks to make the site or admin panel nicer, add or split pages, or change the look. Includes screenshots of the current site as the reference baseline.
---

# NIGOH Family — site & admin design

Скил барои зебо ва замонавӣ кардани сайт ва панели админи NIGOH Family.
The site is server-rendered FastAPI + Jinja2. Not a SPA: every page is a real URL.

## 1. Look at the baseline first

`examples/` holds screenshots of the live site (desktop 1440 light, phone 390 dark):

| Page | URL | Template |
|---|---|---|
| Home | `/` | `app/templates/site/home.html` (+ `_home.html`) |
| Features | `/features` | `site/features.html` |
| How it works | `/how-it-works` | `site/how.html` |
| Security | `/security` | `site/security.html` |
| FAQ | `/faq` | `site/faq.html` |
| Download | `/get` | `site/get.html` |

RU/EN versions live in `site/ru/` and `site/en/` and are served under `/ru/...`, `/en/...`.
Open the matching screenshots with Read before changing a page, and take new ones after (section 6).

## 2. Visual language (keep it)

- Font: **Inter** (Cyrillic subset), loaded in `site/base.html`.
- Tokens are CSS variables in `app/static/css/site.css` `:root` and `:root[data-theme="dark"]`.
  Use `var(--ink)`, `var(--muted)`, `var(--surface)`, `var(--soft)`, `var(--line)`, `var(--blue)`, `var(--teal)`,
  `var(--radius)`, `var(--radius-lg)`, `var(--shadow)`, `var(--wrap)`. Never hard-code colours; every new colour
  gets a light **and** dark value.
- **Four-colour palette** in `app/static/css/colors.css` (loaded last on site and admin): `--c1` blue, `--c2` green,
  `--c3` orange, `--c4` violet, each with `-soft` and `-line`, plus `--glow-1..4` for background glows. Light mode uses
  the light set, dark mode (`:root[data-theme="dark"]`) the dark set. Cycle cards/steps/icons through c1→c4.
- Page illustrations: `body[data-page]` (from `active`) puts `page-<name>.webp` in the `.page-hero`. They are composed
  from crops of `hero_poster_clean.png` (phone, status cards, map, QR to https://nigoh.family.tj/get) on a transparent canvas.
- Hero style: huge tight headline (two lines, the second in brand green), short muted paragraph, one dark
  primary button + one text link, small trust checks underneath. Cards: white surface, 1px `--line`, big radius, soft shadow.
- Lots of whitespace, max width `--wrap` (1120px), 20px gutter on phones, no horizontal scroll at 390px.
- Components: take buttons/toggles/loaders/cards from **uiverse.io** first (MIT — keep the author credit comment),
  restyled with the tokens. Put each in its own file in `app/static/css/`.
- Motion: subtle, in `motion.css`, always disabled under `prefers-reduced-motion`.
- Images: real app screenshots or phone mock-ups (`_phone.html`, `_demo_phone.html`) instead of stock photos.
  Store images in `app/static/images/`, use `loading="lazy"`, `width`/`height`, WebP when possible.

## 3. One topic per page

- Each page answers one question. If a section grows past ~2 screens, move it to its own route
  (`/features/<name>`, `/security/<topic>`, …) and link to it with a card.
- New page = template in `site/` (+ `ru/`, `en/`) extending `site/base.html`, a route in
  `app/routers/public.py` next to the existing ones, an entry in the header/footer nav and in `sitemap.xml`
  (same file). Set a unique `<title>` and meta description per language.
- Keep the shared header (logo, nav, login, theme switch, TJ/RU/EN, download CTA) and footer from `base.html`.

## 4. Admin panel (`/admin`)

Files: `app/templates/admin.html`, `_admin_content.html` (overview, traffic), `_admin_records.html`,
`_admin_dialogs.html`, `_admin_ui.html`, styles in `app/static/css/admin.css`, routes in `app/routers/admin.py`.

Target layout:
- Left sidebar (collapses to a bottom bar on phones): Overview · Users · Children & devices · Traffic · Releases · Security · Settings.
  Each item is its own section/route; don't stack everything on one long page.
- Overview = 4 KPI cards (users, children, active devices, new this week) + one chart + latest events.
- Tables: sticky header, search, filters, pagination, row actions in a menu, empty state, skeleton while loading.
- Destructive actions (delete user, revoke device) always go through a confirm dialog from `_admin_dialogs.html`.
- Same tokens and dark mode as the public site. Admin stays `noindex` and admin-only (`role == "admin"` check in every route).
- Never show passwords, OTP secrets, tokens or full e-mails in lists; mask them.

## 5. Rules that must not break

- CSP: no inline `<script>`/`style=""` the CSP doesn't allow — put JS in `app/static/js/`, CSS in `app/static/css/`.
- All three languages updated together; Tajik text uses proper letters (ҳ, ӯ, қ, ғ, ҷ, ӣ).
- Accessibility: real `<button>`/`<a>`, visible focus ring (`--focus-ring`), labels on inputs, contrast ≥ 4.5:1 in both themes.
- Tests are plain scripts (no pytest): `venv/bin/python tests/test_site_pages.py`, `tests/test_security_headers.py`,
  `tests/test_admin_analytics.py` must all pass. They write to `app/nigoh.db` — back it up and restore it after.

## 6. Check your work

Run the app locally and screenshot every changed page in both sizes:

```bash
venv/bin/python run.py   # serves on http://127.0.0.1:8080
SIZES='[[1440,900,"light"],[390,844,"dark"]]' node scripts/qa/page_qa.mjs http://127.0.0.1:8080 /tmp/qa / /features /faq
```

Then open the screenshots with Read, compare with `examples/`, and fix JS errors, CSP violations and horizontal
scroll that the script reports. Refresh `examples/` with the new screenshots once the user approves the design.

## 7. Deploy

`python3 scripts/deploy_production.py` (targets the new server 161.97.138.84, `/nigohfamily`, systemd
`nigohfamily`). Ask the user before deploying.
