/* Файл: ҳаракатҳои саҳифаи асосӣ — хами телефон, прожектори кортҳо, пайдоиш ҳангоми scroll
   ва пуршавии хати қадамҳо. Бо prefers-reduced-motion ҳеҷ чиз ҳаракат намекунад. */
(function () {
  'use strict';
  var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var finePointer = matchMedia('(hover: hover) and (pointer: fine)').matches;

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var visuals = document.querySelectorAll('.bx-visual');
    if (reduced || !('IntersectionObserver' in window)) {
      visuals.forEach(function (v) { v.classList.add('bx-in-view'); });
      return;
    }
    document.documentElement.classList.add('js-motion');

    /* Телефон дар hero ба ҳаракати муш каме хам мешавад. */
    var stage = document.querySelector('.hx-stage');
    var tilt = stage && stage.querySelector('.hx-tilt');
    if (stage && tilt && finePointer) {
      var hero = document.querySelector('.hx');
      var queued = false, rx = 0, ry = 0;
      var paint = function () {
        tilt.style.setProperty('--rx', rx.toFixed(2) + 'deg');
        tilt.style.setProperty('--ry', ry.toFixed(2) + 'deg');
        queued = false;
      };
      hero.addEventListener('pointermove', function (e) {
        var box = stage.getBoundingClientRect();
        ry = ((e.clientX - box.left) / box.width - .5) * 14;
        rx = (.5 - (e.clientY - box.top) / box.height) * 10;
        if (!queued) { queued = true; requestAnimationFrame(paint); }
      }, { passive: true });
      hero.addEventListener('pointerleave', function () {
        rx = 0; ry = 0;
        if (!queued) { queued = true; requestAnimationFrame(paint); }
      }, { passive: true });
    }

    /* Прожектор: дурахш аз паси муш дар кортҳои Bento. */
    if (finePointer) {
      document.querySelectorAll('.family-feature').forEach(function (card) {
        card.addEventListener('pointermove', function (e) {
          var r = card.getBoundingClientRect();
          card.style.setProperty('--mx', (e.clientX - r.left) + 'px');
          card.style.setProperty('--my', (e.clientY - r.top) + 'px');
        }, { passive: true });
      });
    }

    /* Пайдоиши нарм ҳангоми scroll (ҳар унсур як бор). */
    var groups = [
      '.family-section-head > *', '.family-feature', '.family-showcase-grid > *', '.family-showcase-points li',
      '.family-setup-grid > div', '.family-steps li', '.family-privacy-grid > *', '.family-update-inner',
      '.family-review', '.hx-final > :not(.hx-aurora)', '.city-inner > *', '.city-stats > div'
    ];
    var items = [];
    groups.forEach(function (selector) {
      document.querySelectorAll('.family-home ' + selector).forEach(function (el, i) {
        if (el.classList.contains('hm-rv')) return;
        el.classList.add('hm-rv');
        el.style.setProperty('--d', Math.min(i * 90, 360) + 'ms');
        items.push(el);
      });
    });
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        entry.target.classList.add(entry.target.classList.contains('bx-visual') ? 'bx-in-view' : 'hm-in');
        /* Харита: Алиҷон аз хона бо масири воқеӣ ба сӯи мактаб меравад. */
        var walk = entry.target.querySelector && entry.target.querySelector('#bx-kid-walk');
        if (walk && walk.beginElement) {
          walk.parentNode.removeAttribute('transform');
          walk.beginElement();
        }
        io.unobserve(entry.target);
      });
    }, { rootMargin: '0px 0px -12% 0px', threshold: 0.12 });
    items.forEach(function (el) { io.observe(el); });
    visuals.forEach(function (el) { io.observe(el); });

    /* Parallax-и акси Душанбе: акс аз матн оҳистатар ҳаракат мекунад. */
    var city = document.querySelector('.family-city');
    var cityPhoto = city && city.querySelector('.city-photo');
    if (cityPhoto) {
      var cityQueued = false;
      var paintCity = function () {
        var r = city.getBoundingClientRect();
        if (r.bottom > 0 && r.top < innerHeight) {
          var offset = (r.top + r.height / 2 - innerHeight / 2) * -0.12;
          cityPhoto.style.setProperty('--py', offset.toFixed(1) + 'px');
        }
        cityQueued = false;
      };
      addEventListener('scroll', function () {
        if (!cityQueued) { cityQueued = true; requestAnimationFrame(paintCity); }
      }, { passive: true });
      paintCity();
    }

    /* Хати қадамҳо ҳангоми scroll пур мешавад. */
    var steps = document.querySelector('.family-steps');
    if (steps) {
      var stepQueued = false;
      var paintSteps = function () {
        var r = steps.getBoundingClientRect();
        var progress = (innerHeight * .75 - r.top) / r.height;
        steps.style.setProperty('--fill', Math.max(0, Math.min(1, progress)).toFixed(3));
        stepQueued = false;
      };
      addEventListener('scroll', function () {
        if (!stepQueued) { stepQueued = true; requestAnimationFrame(paintSteps); }
      }, { passive: true });
      paintSteps();
    }
  });
})();
