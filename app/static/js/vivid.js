/* Файл: пайдоиши нарм ва пайдарпайи кортҳо ҳангоми scroll. Бе JS ё бо ҳаракати кам ҳама чиз
   фавран намоён аст (синфи `vv` танҳо дар ин ҳолат гузошта мешавад). */
(function () {
  'use strict';
  if (matchMedia('(prefers-reduced-motion: reduce)').matches || !('IntersectionObserver' in window)) return;

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var selector = '.card, .family-feature, .family-showcase-points li, .faq details, .release-card, .family-steps li, .city-stats > div, .grid-3 > *, .grid-2 > *';
    var items = Array.prototype.slice.call(document.querySelectorAll(selector)).filter(function (el) {
      // Он чизе, ки аллакай аз ҷониби motion.js ё демо идора мешавад, дахл намекунем.
      return !el.closest('.hx-stage, [data-tour], .site-header, .motion-reveal');
    });
    if (!items.length) return;
    var seen = new Set();
    items.forEach(function (el) {
      if (seen.has(el)) return;
      seen.add(el);
      var siblings = Array.prototype.filter.call(el.parentElement ? el.parentElement.children : [], function (n) { return seen.has(n) || items.indexOf(n) !== -1; });
      el.style.setProperty('--vv-delay', Math.min(siblings.indexOf(el), 6) * 70 + 'ms');
      el.classList.add('vv-reveal');
    });
    document.documentElement.classList.add('vv');
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add('vv-in');
          io.unobserve(entry.target);
        }
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: .08 });
    items.forEach(function (el) {
      // Он чизе, ки ҳоло дар экран аст, фавран нишон дода мешавад.
      if (el.getBoundingClientRect().top < innerHeight) el.classList.add('vv-in');
      else io.observe(el);
    });
  });
})();
