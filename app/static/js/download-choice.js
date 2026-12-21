/* Файл: тирезаи интихоби APK — ҳангоми пахши ҳар тугмаи «Боргирӣ» мепурсад: версияи сабук
   (телефонҳои 64-битӣ, ду баробар хурдтар), сабуки 32-бита (телефонҳои кӯҳна ва арзон) ё версияи
   пурра (барои ҳамаи телефонҳо). Агар версияи сабук дар сервер набошад, мисли пештара бевосита зеркашӣ мекунад. */
(function () {
  'use strict';
  var cfg = window.NIGOH_DL || {};
  if (!cfg.light) return;

  var lang = (document.documentElement.lang || 'tg').slice(0, 2);
  var T = {
    tg: {
      title: 'Кадом версияро боргирӣ мекунед?',
      lead: 'Барнома ва функсияҳо дар ҳарду якхелаанд. Фарқ танҳо дар андоза аст.',
      light: 'Сабук', lightHint: 'Тавсия. Барои Samsung A-series, Redmi ва қариб ҳамаи телефонҳои солҳои 2018 ба баъд. Трафик 2 баробар кам.',
      light32: 'Сабук 32-бит', light32Hint: 'Барои телефонҳои кӯҳна ва арзон (32-бита), агар «Сабук» насб нашавад ё «несовместимо» гӯяд.',
      full: 'Пурра', fullHint: 'Барои ҳамаи телефонҳо, 64 ва 32 бит. Агар намедонед кадомаш — инро гиред.',
      badge: 'Тавсия', close: 'Пӯшидан',
      tip: 'Пеш аз насб файлҳои кӯҳнаи NIGOH-ро аз «Загрузки» нест кунед.'
    },
    ru: {
      title: 'Какую версию скачать?',
      lead: 'Приложение и функции одинаковые. Отличается только размер.',
      light: 'Лёгкая', lightHint: 'Рекомендуем. Для Samsung A-серии, Redmi и почти всех телефонов с 2018 года. Трафика в 2 раза меньше.',
      light32: 'Лёгкая 32-бит', light32Hint: 'Для старых и недорогих телефонов (32-бит), если «Лёгкая» не ставится или пишет «несовместимо».',
      full: 'Полная', fullHint: 'Для всех телефонов, 64 и 32 бит. Если не знаете, какую выбрать, — берите эту.',
      badge: 'Рекомендуем', close: 'Закрыть',
      tip: 'Перед установкой удалите старые файлы NIGOH из «Загрузок».'
    },
    en: {
      title: 'Which version to download?',
      lead: 'The app and features are the same. Only the size differs.',
      light: 'Light', lightHint: 'Recommended. For Samsung A-series, Redmi and almost every phone from 2018 on. Half the data.',
      light32: 'Light 32-bit', light32Hint: 'For older and budget phones (32-bit), if “Light” won’t install or says “not compatible”.',
      full: 'Full', fullHint: 'For every phone, 64- and 32-bit. If you’re not sure which one, take this.',
      badge: 'Recommended', close: 'Close',
      tip: 'Before installing, delete old NIGOH files from Downloads.'
    }
  }[lang] || null;
  if (!T) return;

  var css = '' +
    '.dlc-back{position:fixed;inset:0;z-index:9999;background:rgba(10,14,30,.55);display:flex;align-items:flex-end;justify-content:center;padding:16px;opacity:0;transition:opacity .2s}' +
    '.dlc-back.on{opacity:1}' +
    '@media(min-width:640px){.dlc-back{align-items:center}}' +
    '.dlc{width:100%;max-width:440px;background:var(--surface,#fff);color:var(--ink,#141826);border-radius:24px;padding:22px 20px 18px;box-shadow:0 24px 60px rgba(0,0,0,.3);transform:translateY(16px);transition:transform .25s}' +
    '.dlc-back.on .dlc{transform:none}' +
    '.dlc h3{margin:0 0 6px;font-size:1.2rem;font-weight:800}' +
    '.dlc p{margin:0 0 14px;color:var(--muted,#6b7286);font-size:.92rem;line-height:1.45}' +
    '.dlc a.dlc-opt{display:flex;gap:12px;align-items:flex-start;padding:14px;border-radius:18px;border:1.5px solid var(--line,#e4e6f0);text-decoration:none;color:inherit;margin-bottom:10px;transition:border-color .15s,transform .15s}' +
    '.dlc a.dlc-opt:hover,.dlc a.dlc-opt:focus-visible{border-color:var(--blue,#4357e0);transform:translateY(-1px);outline:none}' +
    '.dlc a.dlc-opt.rec{border-color:var(--blue,#4357e0);background:color-mix(in srgb,var(--blue,#4357e0) 7%,transparent)}' +
    '.dlc .ic{flex:none;width:42px;height:42px;border-radius:14px;display:grid;place-items:center;background:var(--blue,#4357e0);color:#fff;font-weight:900}' +
    '.dlc .full .ic{background:var(--muted,#6b7286)}' +
    '.dlc .l32 .ic{background:#19b88a;font-size:.8rem}' +
    '.dlc .tx{flex:1;min-width:0}' +
    '.dlc .tx b{display:flex;align-items:center;gap:8px;font-size:1rem;flex-wrap:wrap}' +
    '.dlc .tx small{display:block;color:var(--muted,#6b7286);font-size:.82rem;line-height:1.4;margin-top:3px}' +
    '.dlc .sz{font-weight:800;color:var(--blue,#4357e0);white-space:nowrap}' +
    '.dlc .bd{font-size:.68rem;font-weight:800;padding:2px 8px;border-radius:99px;background:var(--blue,#4357e0);color:#fff;letter-spacing:.02em}' +
    '.dlc .tip{font-size:.8rem;color:var(--muted,#6b7286);margin:4px 2px 10px}' +
    '.dlc button{width:100%;padding:11px;border-radius:14px;border:0;background:transparent;color:var(--muted,#6b7286);font:inherit;font-weight:700;cursor:pointer}' +
    '@media(prefers-reduced-motion:reduce){.dlc-back,.dlc,.dlc a.dlc-opt{transition:none}}';

  function open(fullHref) {
    if (!document.getElementById('dlc-css')) {
      var st = document.createElement('style');
      st.id = 'dlc-css';
      st.textContent = css;
      document.head.appendChild(st);
    }
    var back = document.createElement('div');
    back.className = 'dlc-back';
    back.setAttribute('role', 'dialog');
    back.setAttribute('aria-modal', 'true');
    back.setAttribute('aria-label', T.title);
    back.innerHTML =
      '<div class="dlc">' +
      '<h3></h3><p class="ld"></p>' +
      '<a class="dlc-opt rec" data-kind="light"><span class="ic">44</span><span class="tx"><b><span class="nm"></span><span class="sz"></span><span class="bd"></span></b><small></small></span></a>' +
      (cfg.light32 ? '<a class="dlc-opt l32" data-kind="light32"><span class="ic">32</span><span class="tx"><b><span class="nm"></span><span class="sz"></span></b><small></small></span></a>' : '') +
      '<a class="dlc-opt full" data-kind="full"><span class="ic">96</span><span class="tx"><b><span class="nm"></span><span class="sz"></span></b><small></small></span></a>' +
      '<div class="tip"></div><button type="button"></button></div>';
    back.querySelector('h3').textContent = T.title;
    back.querySelector('.ld').textContent = T.lead;
    var light = back.querySelector('[data-kind="light"]');
    var full = back.querySelector('[data-kind="full"]');
    var l32 = back.querySelector('[data-kind="light32"]');
    if (l32) {
      l32.href = '/download/android/light32';
      l32.querySelector('.nm').textContent = T.light32 + ' ·';
      l32.querySelector('.sz').textContent = cfg.light32;
      l32.querySelector('small').textContent = T.light32Hint;
    }
    light.href = '/download/android/light';
    full.href = fullHref || '/download/android';
    light.querySelector('.nm').textContent = T.light + ' ·';
    light.querySelector('.sz').textContent = cfg.light;
    light.querySelector('.bd').textContent = T.badge;
    light.querySelector('small').textContent = T.lightHint;
    light.querySelector('.ic').textContent = String(Math.round(parseFloat(cfg.light) || 44));
    full.querySelector('.nm').textContent = T.full + ' ·';
    full.querySelector('.sz').textContent = cfg.full || '';
    full.querySelector('small').textContent = T.fullHint;
    full.querySelector('.ic').textContent = String(Math.round(parseFloat(cfg.full) || 96));
    back.querySelector('.tip').textContent = T.tip;
    var btn = back.querySelector('button');
    btn.textContent = T.close;

    var last = document.activeElement;
    function close() {
      back.classList.remove('on');
      document.removeEventListener('keydown', onKey);
      setTimeout(function () { back.remove(); }, 200);
      if (last && last.focus) last.focus();
    }
    function onKey(e) { if (e.key === 'Escape') close(); }
    btn.addEventListener('click', close);
    back.addEventListener('click', function (e) { if (e.target === back) close(); });
    [light, l32, full].filter(Boolean).forEach(function (a) { a.addEventListener('click', function () { setTimeout(close, 300); }); });
    document.addEventListener('keydown', onKey);
    document.body.appendChild(back);
    requestAnimationFrame(function () { back.classList.add('on'); light.focus(); });
  }

  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a[href]');
    if (!a || a.closest('.dlc')) return;
    var href = a.getAttribute('href') || '';
    if (!/\/download\/android\/?$|\/(apk|install|nigoh\.apk|app\.apk)$/.test(href)) return;
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.button !== 0) return;
    e.preventDefault();
    open(href);
  });
})();
