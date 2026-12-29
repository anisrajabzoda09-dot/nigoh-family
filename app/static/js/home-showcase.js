/* Файл: Demo Showcase-и саҳифаи асосӣ — телефони sticky ва 7 демои scroll-driven.
   Ҳангоми ҳаракат ба ҳар як қадам экрани телефон ба функсияи мувофиқ иваз мешавад.
   Маълумот намунавӣ аст; ҳеҷ чиз ба сервер фиристода намешавад. */
(function () {
  'use strict';

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var showcase = document.querySelector('[data-showcase]');
    if (!showcase) return;
    var steps = Array.prototype.slice.call(showcase.querySelectorAll('.hx-step'));
    if (!steps.length) return;

    var stage = showcase.querySelector('.hx-stage-col');
    var mobileMq = matchMedia('(max-width: 900px)');
    var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
    var api = window.NigohTour;
    var activeStep = steps[0];
    var activeDemo = steps[0].dataset.demo;
    var switchTimer = 0;
    var lockStep = null, lockTimer = 0;
    var queued = false;

    function focusLine(vh) {
      if (mobileMq.matches && stage) {
        var r = stage.getBoundingClientRect();
        var header = 64;
        var bottom = Math.min(vh * 0.72, Math.max(header, r.bottom));
        return bottom + Math.max(0, vh - bottom) * 0.42;
      }
      return vh * 0.48;
    }

    function activate(step, force) {
      if (!step) return;
      if (step === activeStep && !force) return;
      var demo = step.dataset.demo;
      var changedStep = step !== activeStep;
      activeStep = step;
      steps.forEach(function (s) {
        var on = s === step;
        s.classList.toggle('is-active', on);
        if (on) s.setAttribute('aria-current', 'step');
        else s.removeAttribute('aria-current');
      });
      if (demo === activeDemo && !force) return;
      activeDemo = demo;
      showcase.dataset.active = demo;
      if (changedStep || force) {
        showcase.classList.add('is-switching');
        clearTimeout(switchTimer);
        switchTimer = setTimeout(function () { showcase.classList.remove('is-switching'); }, 640);
      }
      if (!api) return;
      if (demo === 'map' || demo === 'chat' || demo === 'apps') api.selectKid(1);
      api.go(demo);
    }

    function update() {
      queued = false;
      if (lockStep) return;
      var vh = window.innerHeight;
      var focus = focusLine(vh);
      var best = null;
      var bestDist = Infinity;
      steps.forEach(function (step) {
        var r = step.getBoundingClientRect();
        if (r.bottom < -vh * 0.15 || r.top > vh * 1.15) return;
        var c = r.top + Math.min(r.height, vh * 0.82) / 2;
        var d = Math.abs(c - focus);
        if (d < bestDist) { bestDist = d; best = step; }
      });
      if (best) activate(best);
    }

    function schedule() {
      if (queued) return;
      queued = true;
      requestAnimationFrame(update);
    }

    /* Ҳангоми scroll-и smooth ба қадами интихобшуда ивазшавии қадамҳои байниро қулф мекунем. */
    var settleTimer = 0;
    function onScroll() {
      if (lockStep) {
        clearTimeout(settleTimer);
        settleTimer = setTimeout(function () {
          lockStep = null;
          clearTimeout(lockTimer);
          schedule();
        }, 180);
        return;
      }
      schedule();
    }
    addEventListener('scroll', onScroll, { passive: true });
    addEventListener('resize', schedule);
    if (mobileMq.addEventListener) mobileMq.addEventListener('change', schedule);

    /* Чипҳои функсияҳое, ки қадами худ доранд: ба он қадам ҳаракат мекунанд. */
    var featMap = {
      map: 'map', chat: 'chat', apps: 'apps',
      lock: 'block', block: 'block', study: 'study', web: 'web', limits: 'limits'
    };
    function scrollToStep(step) {
      var rect = step.getBoundingClientRect();
      var top = rect.top + window.pageYOffset;
      var y;
      if (mobileMq.matches && stage) {
        y = top - 64 - stage.offsetHeight - 12;
      } else {
        y = top - Math.max((window.innerHeight - rect.height) / 2, 76);
      }
      y = Math.max(0, y);
      lockStep = step;
      clearTimeout(lockTimer);
      clearTimeout(settleTimer);
      activate(step, true);
      if (reduced) {
        lockStep = null;
        window.scrollTo(0, y);
        return;
      }
      window.scrollTo({ top: y, behavior: 'smooth' });
      /* Эҳтиёти 2-юм: агар scroll-и smooth оғоз нашавад, қулф кушода мешавад. */
      lockTimer = setTimeout(function () {
        if (lockStep !== step) return;
        lockStep = null;
        schedule();
      }, 2200);
    }
    showcase.querySelectorAll('.tour-feat').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var target = featMap[btn.dataset.feat];
        if (!target) return;
        var step = steps.filter(function (s) { return s.dataset.demo === target; })[0];
        if (step) scrollToStep(step);
      });
    });

    if (activeStep) {
      activeStep.classList.add('is-active');
      activeStep.setAttribute('aria-current', 'step');
      showcase.dataset.active = activeDemo;
    }
    requestAnimationFrame(update);
    addEventListener('load', schedule, { once: true });
  });
})();
