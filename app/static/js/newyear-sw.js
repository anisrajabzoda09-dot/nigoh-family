/* Файл: Service Worker-и саҳифаи Соли нави 2027 — кэши офлайн ва огоҳиномаи нимашабӣ. */

var CACHE = 'nigoh-newyear-v1';
var CORE = [
  '/newyear',
  '/newyear/',
  '/static/css/fonts.css',
  '/static/css/newyear.css',
  '/static/js/newyear.js',
  '/static/images/nigoh_logo-128.png',
  '/static/fonts/inter-cyrillic-ext.woff2',
  '/static/fonts/inter-cyrillic.woff2',
  '/static/fonts/inter-latin-ext.woff2',
  '/static/fonts/inter-latin.woff2'
];
var midnightTimer = null;

self.addEventListener('install', function (event) {
  event.waitUntil(
    caches.open(CACHE).then(function (cache) {
      return Promise.all(CORE.map(function (url) {
        return cache.add(new Request(url, { cache: 'reload' })).catch(function () { return null; });
      }));
    }).then(function () { return self.skipWaiting(); })
  );
});

self.addEventListener('activate', function (event) {
  event.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.filter(function (key) {
        return key.indexOf('nigoh-newyear-') === 0 && key !== CACHE;
      }).map(function (key) { return caches.delete(key); }));
    }).then(function () { return self.clients.claim(); })
  );
});

function notifOptions(data) {
  return {
    body: data.body || 'Соли нави 2027 муборак, Оилаи Раҷабзодаҳо! ✨ Аз номи Мунис Раҷабзода!',
    icon: data.icon || '/static/images/nigoh_logo-128.png',
    badge: data.badge || '/static/images/nigoh_logo-128.png',
    tag: data.tag || 'nigoh-newyear-2027',
    renotify: true,
    silent: false,
    vibrate: [200, 100, 200, 100, 320],
    lang: 'tg',
    data: { url: '/newyear' }
  };
}

function showFestive(title, options) {
  return self.registration.showNotification(title || 'Соли нави 2027 муборак!', options);
}

function scheduleMidnight(data) {
  if (midnightTimer) {
    clearTimeout(midnightTimer);
    midnightTimer = null;
  }
  var at = Number(data.at) || 0;
  var delay = at - Date.now();
  if (delay <= 0) return Promise.resolve();

  // Notification Triggers API — агар браузер дастгирӣ кунад, огоҳӣ ҳатто пас аз бастани барнома кор мекунад.
  try {
    if (typeof TimestampTrigger !== 'undefined' && 'showTrigger' in Notification.prototype) {
      var opts = notifOptions(data);
      opts.showTrigger = new TimestampTrigger(at);
      return showFestive(data.title, opts).catch(function () {});
    }
  } catch (e) {}

  if (delay < 2147483647) {
    midnightTimer = setTimeout(function () {
      midnightTimer = null;
      showFestive(data.title, notifOptions(data));
    }, delay);
  }
  return Promise.resolve();
}

self.addEventListener('message', function (event) {
  var data = (event && event.data) || {};
  if (data.type === 'SCHEDULE_NEWYEAR') {
    event.waitUntil(scheduleMidnight(data));
  } else if (data.type === 'TEST_NOTIFICATION') {
    event.waitUntil(showFestive(data.title, notifOptions(data)));
  } else if (data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  }
});

self.addEventListener('notificationclick', function (event) {
  event.notification.close();
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (list) {
      for (var i = 0; i < list.length; i++) {
        if (list[i].url.indexOf('/newyear') !== -1) {
          return list[i].focus();
        }
      }
      return self.clients.openWindow('/newyear');
    })
  );
});

self.addEventListener('fetch', function (event) {
  var req = event.request;
  if (req.method !== 'GET') return;
  var url;
  try { url = new URL(req.url); } catch (e) { return; }
  if (url.origin !== self.location.origin) return;

  var isPage = url.pathname === '/newyear' || url.pathname === '/newyear/' || url.pathname === '/newyear/sw.js';
  var isAsset = url.pathname === '/static/css/newyear.css' ||
    url.pathname === '/static/js/newyear.js' ||
    url.pathname === '/static/css/fonts.css' ||
    url.pathname.indexOf('/static/fonts/') === 0 ||
    url.pathname === '/static/images/nigoh_logo-128.png';
  if (!isPage && !isAsset) return;

  if (isPage) {
    // Network-first барои саҳифа: ҳамеша нусхаи нав, дар набудани шабака аз кэш.
    event.respondWith(
      fetch(req).then(function (res) {
        if (res && res.ok) {
          var copy = res.clone();
          caches.open(CACHE).then(function (cache) { cache.put(req, copy); }).catch(function () {});
        }
        return res;
      }).catch(function () {
        return caches.match(req, { ignoreSearch: true }).then(function (hit) {
          return hit || caches.match('/newyear');
        });
      })
    );
  } else {
    // Аввал нусхаи дақиқ (бо ?v=…); агар набошад — аз шабака гирифта кэш мекунем,
    // ва танҳо дар набудани шабака ба кэши бе query (CORE) бармегардем.
    event.respondWith(
      caches.match(req).then(function (exact) {
        if (exact) return exact;
        return fetch(req).then(function (res) {
          if (res && res.ok) {
            var copy = res.clone();
            caches.open(CACHE).then(function (cache) { cache.put(req, copy); }).catch(function () {});
          }
          return res;
        }).catch(function () {
          return caches.match(req, { ignoreSearch: true }).then(function (hit) {
            return hit || Response.error();
          });
        });
      })
    );
  }
});
