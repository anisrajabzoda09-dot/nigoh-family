/* Файл: ҳаракатҳои scroll-и саҳифаи асосӣ (ғайр аз 3D): роҳ дар харита кашида мешавад ва
   фарзанд аз хона то мактаб мегузарад, галереяи аксҳо ба тараф меравад, видео худ оғоз мешавад.
   Бо prefers-reduced-motion ҳама чиз дар ҳолати ниҳоӣ ва беҳаракат мемонад. */
(function () {
  'use strict';
  var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var clamp = function (x) { return x < 0 ? 0 : x > 1 ? 1 : x; };

  function ready(fn) {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fn);
    else fn();
  }

  ready(function () {
    var map = document.querySelector('[data-map]');
    var gallery = document.querySelector('[data-gallery]');
    var video = document.querySelector('.vd video[data-autoplay]');
    var route = map && map.querySelector('.mp-done');
    var kid = map && map.querySelector('.mp-kid');
    var track = gallery && gallery.querySelector('.gl-track');
    var total = route ? route.getTotalLength() : 0;

    function paintMap(p) {
      if (!map) return;
      map.style.setProperty('--route', p.toFixed(4));
      map.style.setProperty('--arrive', clamp((p - .92) / .08).toFixed(3));
      if (kid && total) {
        var pt = route.getPointAtLength(total * p);
        kid.setAttribute('transform', 'translate(' + pt.x.toFixed(1) + ' ' + pt.y.toFixed(1) + ')');
      }
    }

    if (reduced) {
      paintMap(1);
      return;
    }
    if (gallery) gallery.classList.add('gl-js');

    var queued = false;
    function update() {
      queued = false;
      var vh = innerHeight;
      if (map) {
        var r = map.getBoundingClientRect();
        // Корт аз поён хобида меояд ва рост мешавад; роҳ ҳангоми гузаштан аз мобайни экран кашида мешавад.
        var enter = clamp((vh - r.top) / (vh * .7));
        map.style.setProperty('--tilt', ((1 - enter) * 18).toFixed(2) + 'deg');
        map.style.setProperty('--zoom', (.9 + enter * .1).toFixed(3));
        paintMap(clamp((vh * .85 - r.top) / (r.height + vh * .35)));
      }
      if (gallery && track) {
        var g = gallery.getBoundingClientRect();
        var span = g.height - vh;
        var p = span > 0 ? clamp(-g.top / span) : 0;
        var max = Math.max(0, track.scrollWidth - document.documentElement.clientWidth);
        track.style.transform = 'translate3d(' + (-p * max).toFixed(1) + 'px,0,0)';
        var items = track.children;
        for (var i = 0; i < items.length; i++) {
          var b = items[i].getBoundingClientRect();
          var off = (b.left + b.width / 2) / innerWidth - .5;
          items[i].style.setProperty('--px', (off * -24).toFixed(1) + 'px');
        }
      }
    }
    function onScroll() { if (!queued) { queued = true; requestAnimationFrame(update); } }
    addEventListener('scroll', onScroll, { passive: true });
    addEventListener('resize', onScroll);
    update();

    // Видео танҳо вақте ки дида мешавад, бесадо худ ба худ мегузарад.
    if (video && 'IntersectionObserver' in window) {
      new IntersectionObserver(function (entries) {
        var e = entries[0];
        if (e.isIntersecting && e.intersectionRatio > .5) {
          if (video.preload === 'none') video.preload = 'auto';
          var play = video.play();
          if (play && play.catch) play.catch(function () {});
        } else if (!video.paused) video.pause();
      }, { threshold: [0, .5, 1] }).observe(video);
    }
  });
})();
