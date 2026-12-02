/* Файл: демои интерактивии барнома дар телефони сарлавҳаи саҳифаи асосӣ.
   Меҳмон худаш пахш мекунад: Оила → Барномаҳо (маҳкам кардан) → Харита (ҷои бехатар) → Чат (фарзанди demo ҷавоб
   медиҳад) → Занг → Дастгоҳҳо. Агар касе пахш накунад, сайри худкор бо «ангушт» мегузарад; баъди пахши
   корбар сайр меистад ва пас аз 30 сонияи бекорӣ аз нав оғоз мешавад. Ҳеҷ чиз ба сервер фиристода намешавад. */
(function () {
  'use strict';

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var tour = document.querySelector('[data-tour]');
    var dataEl = document.getElementById('tour-data');
    if (!tour || !dataEl) return;
    var D;
    try { D = JSON.parse(dataEl.textContent); } catch (e) { return; }
    var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;

    var $ = function (sel, root) { return (root || tour).querySelector(sel); };
    var $$ = function (sel, root) { return Array.prototype.slice.call((root || tour).querySelectorAll(sel)); };
    var scenes = $$('.tour-scene');
    var finger = $('.tour-finger');
    var toast = $('.tour-toast');
    tour.appendChild(toast); // паёми кӯтоҳ дар ҳамаи экранҳо
    var route = $('.tour-route');
    var routeLen = route ? route.getTotalLength() : 0;
    var pin0 = $('.tour-pin-0');

    var state = {
      scene: 'home', kid: 0,
      locks: D.apps.map(function (list) { return list.map(function (a) { return !!a[3]; }); }),
      chats: D.kids.map(function () { return []; }),
    };

    /* ---------- Ёрдамчиҳо ---------- */
    var toastTimer = 0;
    function say(text) {
      $('[data-toast]').textContent = text;
      tour.classList.add('is-toast');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(function () { tour.classList.remove('is-toast'); }, 1800);
    }
    function fmt(min) {
      var h = Math.floor(min / 60), m = min % 60;
      return (h ? h + ' ' + D.units[0] + ' ' : '') + m + ' ' + D.units[1];
    }
    function kid() { return D.kids[state.kid]; }

    /* ---------- Экранҳо ---------- */
    function go(name) {
      state.scene = name;
      tour.dataset.scene = name;
      scenes.forEach(function (s) {
        var on = s.dataset.name === name;
        if (on) s.removeAttribute('inert'); else s.setAttribute('inert', '');
      });
      $$('.tour-nav [data-go]').forEach(function (b) {
        var on = b.dataset.go === name;
        b.classList.toggle('on', on);
        if (on) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
      });
      if (name !== 'map') tour.classList.remove('is-sheet');
      if (name === 'apps') renderApps();
      if (name === 'chat') renderChat();
      if (name === 'map') renderMap();
    }

    function selectKid(i) {
      state.kid = i;
      $$('[data-act="kid"]').forEach(function (b) {
        var on = +b.dataset.kid === i;
        b.classList.toggle('on', on);
        b.setAttribute('aria-pressed', on ? 'true' : 'false');
      });
      if (state.scene === 'apps') renderApps();
      if (state.scene === 'map') renderMap();
    }

    function renderApps() {
      var apps = D.apps[state.kid], locks = state.locks[state.kid];
      var total = apps.reduce(function (s, a, i) { return s + (locks[i] ? 0 : a[1]); }, 0) + 20 + state.kid * 7;
      $('[data-total]').textContent = fmt(total);
      $$('.tour-bars i').forEach(function (bar, i) { bar.style.height = (D.bars[state.kid][i] * .9) + '%'; });
      var box = $('[data-apps]');
      box.textContent = '';
      apps.forEach(function (a, i) {
        var row = document.createElement('div');
        row.className = 'tour-app' + (locks[i] ? ' is-locked' : '');
        var ico = document.createElement('i'); ico.className = 'tour-ico'; ico.style.setProperty('--c', a[2]); ico.textContent = a[0][0];
        var mid = document.createElement('span');
        var b = document.createElement('b'); b.textContent = a[0];
        var bar = document.createElement('em'); var fill = document.createElement('i'); fill.style.setProperty('--w', Math.min(100, a[1] * 2) + '%'); bar.appendChild(fill);
        mid.appendChild(b); mid.appendChild(bar);
        var mins = document.createElement('small'); mins.textContent = a[1] + ' ' + D.units[1];
        var lock = document.createElement('button');
        lock.type = 'button'; lock.className = 'tour-lock'; lock.dataset.act = 'lock'; lock.dataset.app = i;
        lock.setAttribute('aria-pressed', locks[i] ? 'true' : 'false');
        lock.setAttribute('aria-label', a[0]);
        lock.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>';
        row.appendChild(ico); row.appendChild(mid); row.appendChild(mins); row.appendChild(lock);
        box.appendChild(row);
      });
    }

    function toggleLock(i) {
      var locks = state.locks[state.kid];
      locks[i] = !locks[i];
      var name = D.apps[state.kid][i][0];
      renderApps();
      say((locks[i] ? D.locked : D.unlocked).replace('{app}', name));
    }

    function renderMap() {
      var k = kid();
      $('[data-info-av]').textContent = k[0][0];
      $('[data-info-av]').className = 'tour-av tour-av-' + state.kid;
      $('[data-info-name]').textContent = k[0];
      $('[data-info-place]').textContent = k[5] + ' · ' + k[6] + ' · ' + k[3] + '%';
      $$('.tour-pin').forEach(function (p) { p.classList.toggle('on', +p.dataset.pin === state.kid); });
    }

    /* Алиҷон ҳамеша дар роҳи мактаб аст: нишонааш оҳиста ҳаракат мекунад. */
    var walkT = .35;
    function walkLoop() {
      if (state.scene === 'map' && !document.hidden && !reduced) {
        walkT += .0009; if (walkT > 1) walkT = .35;
      }
      if (routeLen && pin0) {
        var pt = route.getPointAtLength(routeLen * walkT);
        pin0.setAttribute('transform', 'translate(' + pt.x.toFixed(1) + ' ' + pt.y.toFixed(1) + ')');
        tour.style.setProperty('--route', walkT.toFixed(3));
      }
      requestAnimationFrame(walkLoop);
    }
    requestAnimationFrame(walkLoop);

    /* ---------- Чат ---------- */
    function bubble(dir, text) {
      var m = document.createElement('div');
      m.className = 'tour-m ' + dir;
      m.textContent = text;
      return m;
    }
    function renderChat() {
      var k = kid();
      $('[data-chat-name]').textContent = k[0];
      var av = $('[data-chat-av]'); av.textContent = k[0][0]; av.className = 'tour-av tour-av-' + state.kid;
      var box = $('[data-msgs]');
      box.textContent = '';
      state.chats[state.kid].slice(-5).forEach(function (m) { box.appendChild(bubble(m[0], m[1])); });
    }
    function reply(text) {
      var t = text.toLowerCase();
      for (var i = 0; i < D.replies.length; i++) {
        if (t.indexOf(D.replies[i][0]) !== -1) return D.replies[i][1].replace('{place}', kid()[6]);
      }
      return D.default;
    }
    function send(text) {
      text = (text || '').trim();
      if (!text) return;
      var who = state.kid, chat = state.chats[who];
      chat.push(['out', text]);
      renderChat();
      var box = $('[data-msgs]');
      setTimeout(function () {
        if (state.scene !== 'chat' || state.kid !== who) { chat.push(['in', reply(text)]); return; }
        var typing = document.createElement('div');
        typing.className = 'tour-m in tour-typing';
        typing.innerHTML = '<i></i><i></i><i></i>';
        box.appendChild(typing);
        setTimeout(function () { chat.push(['in', reply(text)]); if (state.scene === 'chat' && state.kid === who) renderChat(); }, 900);
      }, 350);
    }

    /* ---------- Занг ---------- */
    var callTimer = 0;
    function call() {
      var k = kid();
      $('[data-call-name]').textContent = k[0];
      $('[data-call-av]').textContent = k[0][0];
      var t = $('[data-calltime]'); t.textContent = D.calling;
      var back = state.scene === 'call' ? 'chat' : state.scene;
      tour.dataset.back = back;
      go('call');
      clearInterval(callTimer);
      var sec = -2;
      callTimer = setInterval(function () {
        sec++;
        if (sec > 0) t.textContent = '00:' + (sec < 10 ? '0' : '') + sec;
      }, 1000);
    }
    function endCall() { clearInterval(callTimer); go(tour.dataset.back || 'chat'); }

    /* ---------- Пахши корбар ---------- */
    tour.addEventListener('click', function (e) {
      var el = e.target.closest('[data-act]');
      if (!el || !tour.contains(el)) return;
      var act = el.dataset.act;
      if (act === 'go') go(el.dataset.go);
      else if (act === 'kid') selectKid(+el.dataset.kid);
      else if (act === 'kid-map') { selectKid(+el.dataset.kid); go('map'); }
      else if (act === 'lock') toggleLock(+el.dataset.app);
      else if (act === 'chat') go('chat');
      else if (act === 'call') call();
      else if (act === 'end') endCall();
      else if (act === 'say') { send(el.textContent); }
      else if (act === 'sheet') { tour.classList.toggle('is-sheet'); }
      else if (act === 'radius') {
        $$('[data-act="radius"]').forEach(function (b) { b.classList.toggle('on', b === el); });
        tour.style.setProperty('--fr', { '100 м': .7, '200 м': 1, '300 м': 1.3 }[el.textContent] || 1);
      } else if (act === 'req') { tour.classList.add('is-granted'); say(D.granted); }
    });
    $('[data-compose]').addEventListener('submit', function (e) {
      e.preventDefault();
      var input = e.target.elements.msg;
      send(input.value); input.value = '';
    });
    $('[data-sheet]').addEventListener('submit', function (e) {
      e.preventDefault();
      var input = e.target.elements.place;
      var name = input.value.trim() || D.place;
      tour.classList.remove('is-sheet');
      tour.classList.add('is-fenced');
      say(D.saved.replace('{name}', name));
      input.value = '';
    });

    /* ---------- Сайри худкор ---------- */
    var auto = false, lastUser = 0;
    function stopAuto() { auto = false; tour.classList.remove('is-auto'); lastUser = Date.now(); }
    ['pointerdown', 'keydown', 'wheel'].forEach(function (type) {
      tour.addEventListener(type, function (e) { if (e.isTrusted) stopAuto(); }, { passive: true });
    });
    var visible = true;
    if ('IntersectionObserver' in window) new IntersectionObserver(function (e) { visible = e[0].isIntersecting; }).observe(tour);

    function wait(ms) {
      return new Promise(function (resolve, reject) {
        var left = ms, last = performance.now();
        (function tick(now) {
          if (!auto) return reject(new Error('stop'));
          if (visible && !document.hidden) left -= now - last;
          last = now;
          if (left <= 0) resolve(); else requestAnimationFrame(tick);
        })(last);
      });
    }
    function offset(el) {
      var x = el.offsetWidth / 2, y = el.offsetHeight / 2;
      while (el && el !== tour) { x += el.offsetLeft; y += el.offsetTop; el = el.offsetParent; }
      return { x: x, y: y };
    }
    async function tap(el) {
      var p = offset(el);
      finger.style.setProperty('--fx', p.x + 'px');
      finger.style.setProperty('--fy', p.y + 'px');
      await wait(480);
      finger.classList.remove('tap'); void finger.offsetWidth; finger.classList.add('tap');
      await wait(200);
      el.click();
    }
    async function typeInto(input, text) {
      input.value = '';
      for (var i = 0; i < text.length; i++) { input.value += text[i]; await wait(38); }
    }
    var nav = function (name) { return $('.tour-nav [data-go="' + name + '"]'); };

    async function script() {
      go('home'); selectKid(0);
      await wait(1300);
      await tap($('.tour-kidcard[data-kid="0"]'));                 // Алиҷон → харита
      await wait(1100);
      await tap($('[data-act="sheet"]'));
      await wait(300);
      await typeInto($('[data-sheet] input'), D.place);
      await tap($('[data-sheet] .tour-btn'));
      await wait(1300);
      await tap($('.tour-map [data-act="kid"][data-kid="1"]'));    // Мадина дар мактаб
      await wait(900);
      await tap($('.tour-map [data-act="chat"]'));
      await wait(500);
      await typeInto($('[data-compose] input'), $('.tour-suggest button:nth-child(2)').textContent);
      await tap($('.tour-send'));
      await wait(2000);
      await tap($('.tour-chat [data-act="call"]'));
      await wait(2600);
      await tap($('[data-act="end"]'));
      await wait(400);
      await tap(nav('apps'));
      await wait(800);
      await tap($('.tour-stats [data-act="kid"][data-kid="0"]'));
      await wait(600);
      var game = $('.tour-stats [data-act="lock"][data-app="1"]');
      if (game && game.getAttribute('aria-pressed') !== 'true') await tap(game);
      await wait(1400);
      await tap(nav('devices'));
      await wait(1800);
      await tap(nav('home'));
      await wait(800);
    }

    async function runAuto() {
      if (reduced) return;
      while (true) {
        if (!auto && Date.now() - lastUser > 30000 && visible && !document.hidden) {
          auto = true; tour.classList.add('is-auto');
          tour.classList.remove('is-fenced', 'is-granted');
        }
        if (auto) {
          try { await script(); } catch (e) { /* корбар пахш кард — сайр меистад */ }
        } else {
          await new Promise(function (r) { setTimeout(r, 1000); });
        }
      }
    }

    go('home'); selectKid(0);
    lastUser = Date.now() - 31000;
    runAuto();
  });
})();
