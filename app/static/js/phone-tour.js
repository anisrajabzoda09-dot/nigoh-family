/* Файл: «сайри барнома» дар телефони сарлавҳаи саҳифаи асосӣ. Даврӣ ва худкор:
   экрани Оила → Харита (фарзанд ба мактаб меравад) → «+ Ҷой»: Мактаби №1 ҳамчун ҳудуди бехатар →
   Чат бо писар → Занг → Вақти экран ва маҳкам кардани бозӣ → бозгашт ба Оила.
   Ангушт нишон медиҳад, ки куҷо пахш мешавад. Вақте телефон дида намешавад, сайр меистад. */
(function () {
  'use strict';
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var tour = document.querySelector('[data-tour]');
    if (!tour) return;
    var $ = function (sel) { return tour.querySelector(sel); };
    var finger = $('.tour-finger');
    var tabs = tour.querySelectorAll('.tour-nav [data-tab]');
    var steps = document.querySelectorAll('.tour-steps [data-step]');
    var route = $('.tour-route');
    var kid = $('.tour-kid');
    var routeLen = route ? route.getTotalLength() : 0;
    var callTime = $('.tour-calltime');
    var visible = true;

    if ('IntersectionObserver' in window) {
      new IntersectionObserver(function (e) { visible = e[0].isIntersecting; }).observe(tour);
    }

    // Интизорӣ, ки ҳангоми пинҳон будани телефон ё ҷадвал вақтро намешуморад.
    function wait(ms) {
      return new Promise(function (resolve) {
        var left = ms, last = performance.now();
        (function tick(now) {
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
      tour.classList.add('is-finger');
      finger.style.setProperty('--fx', p.x + 'px');
      finger.style.setProperty('--fy', p.y + 'px');
      await wait(760);
      finger.classList.remove('tap'); void finger.offsetWidth; finger.classList.add('tap');
      await wait(320);
    }

    async function type(el, text, speed) {
      el.textContent = '';
      for (var i = 0; i < text.length; i++) { el.textContent += text[i]; await wait(speed || 70); }
    }

    function scene(name, tab) {
      tour.dataset.scene = name;
      tabs.forEach(function (t, i) { t.classList.toggle('on', i === tab); });
    }
    function step(n) { steps.forEach(function (s, i) { s.classList.toggle('on', i === n - 1); }); }
    function flag(name, on) { tour.classList.toggle(name, on); }

    function setRoute(p) {
      tour.style.setProperty('--route', p.toFixed(3));
      if (kid && routeLen) {
        var pt = route.getPointAtLength(routeLen * p);
        kid.setAttribute('transform', 'translate(' + pt.x.toFixed(1) + ' ' + pt.y.toFixed(1) + ')');
      }
    }
    async function walk(from, to, ms) {
      var t0 = performance.now();
      while (true) {
        await wait(16);
        var k = Math.min(1, (performance.now() - t0) / ms);
        setRoute(from + (to - from) * (1 - Math.pow(1 - k, 2)));
        if (k >= 1) break;
      }
    }

    function reset() {
      ['is-sheet', 'is-toast', 'is-fenced', 'is-bars', 'is-locked', 'is-finger'].forEach(function (c) { flag(c, false); });
      tour.dataset.msgs = '0';
      tour.querySelectorAll('.tour-type').forEach(function (el) { el.textContent = ''; });
      callTime.textContent = callTime.dataset.calling;
      setRoute(.35);
    }

    async function run() {
      while (true) {
        reset(); scene('home', 0); step(0);
        await wait(2400);

        // 1. Харита: фарзанд дар роҳи мактаб.
        await tap(tabs[2]); scene('map', 2); step(1);
        await walk(.35, .8, 2200);

        // 2. Ҷои бехатар: «Мактаби №1», радиуси 200 м.
        await tap($('[data-t="fab"]')); flag('is-sheet', true); step(2);
        await wait(450);
        await type($('.tour-sheet .tour-type'), $('.tour-sheet .tour-type').dataset.type, 75);
        await wait(300);
        await tap($('[data-t="save"]')); flag('is-sheet', false);
        await wait(300); flag('is-fenced', true); flag('is-toast', true);
        await walk(.8, 1, 1400);
        await wait(900); flag('is-toast', false);

        // 3. Чат бо писар.
        await tap(tabs[3]); scene('chat', 3); step(3);
        await wait(500);
        var msg = $('.tour-compose .tour-type');
        await type(msg, msg.dataset.type, 65);
        await tap($('[data-t="send"]')); msg.textContent = ''; tour.dataset.msgs = '1';
        await wait(900); tour.dataset.msgs = '2';
        await wait(1500); tour.dataset.msgs = '3';
        await wait(1400);

        // 4. Занг.
        await tap($('[data-t="call"]')); scene('call', -1); step(4); flag('is-finger', false);
        await wait(1500);
        for (var s = 1; s <= 4; s++) { callTime.textContent = '00:0' + s; await wait(1000); }
        await tap($('[data-t="end"]'));
        scene('chat', 3);
        await wait(700);

        // 5. Вақти экран ва маҳкам кардани бозӣ.
        await tap(tabs[1]); scene('stats', 1); step(5);
        await wait(250); flag('is-bars', true);
        await wait(1700);
        await tap($('[data-t="lock"]')); flag('is-locked', true);
        await wait(2400);

        await tap(tabs[0]); flag('is-finger', false); scene('home', 0);
        await wait(600);
      }
    }
    run();
  });
})();
