/* Файл: табрики интерактивии Соли нави 2027 барои Оилаи Раҷабзодаҳо.
   Ҳама матнҳо тоҷикӣ; мусиқӣ ва садоҳо бо Web Audio API сохта мешаванд;
   барф, ситораҳо ва салют дар HTML5 Canvas кашида мешаванд. */
(function () {
  'use strict';

  /* 1 январи 2027, 00:00:00 бо вақти Тоҷикистон (UTC+5) = 31 декабри 2026, 19:00 UTC */
  var TARGET_MS = Date.UTC(2026, 11, 31, 19, 0, 0);
  var NOTIF = {
    title: 'Соли нави 2027 муборак!',
    body: 'Соли нави 2027 муборак, Оилаи Раҷабзодаҳо! ✨ Аз номи Мунис Раҷабзода!',
    tag: 'nigoh-newyear-2027',
    icon: '/static/images/nigoh_logo-128.png',
    badge: '/static/images/nigoh_logo-128.png'
  };
  var SHARE_URL = 'https://nigoh.family.tj/newyear';
  var REDUCED = !!(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  function $(id) { return document.getElementById(id); }

  var snowCanvas = $('ny-snow');
  var fxCanvas = $('ny-fx');
  var welcomeEl = $('ny-welcome');
  var introEl = $('ny-intro');
  var transitionEl = $('ny-transition');
  var mainEl = $('ny-main');
  var muteBtn = $('ny-mute');
  var startBtn = $('ny-start');
  var testNotifBtn = $('ny-test-notif');
  var skipBtn = $('ny-skip');
  var fireworksBtn = $('ny-fireworks');
  var shareBtn = $('ny-share');
  var toastEl = $('ny-toast');
  var previewEl = $('ny-notif-preview');
  var year2026 = $('ny-2026');
  var year2027 = $('ny-2027');
  var transCaption = $('ny-trans-caption');
  var midnightMsg = $('ny-midnight-msg');
  var daysEl = $('ny-days');
  var hoursEl = $('ny-hours');
  var minsEl = $('ny-mins');
  var secsEl = $('ny-secs');
  var phrases = Array.prototype.slice.call(document.querySelectorAll('.ny-phrase'));

  var state = 'welcome';
  var viewW = window.innerWidth || 390;
  var viewH = window.innerHeight || 844;
  var dpr = Math.min(window.devicePixelRatio || 1, 2);
  var TAU = Math.PI * 2;

  /* ============================================================
     Web Audio API — мусиқии ҷашнӣ, зангҳо ва садои салют
     ============================================================ */
  var Sound = {
    ctx: null,
    master: null,
    musicBus: null,
    sfxBus: null,
    reverb: null,
    noise: null,
    muted: false,
    musicOn: false,
    schedTimer: 0,
    nextTime: 0,
    step: 0,
    lastBoom: 0,

    init: function () {
      if (this.ctx) return true;
      var AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return false;
      var ctx;
      try { ctx = new AC(); } catch (e) { return false; }
      this.ctx = ctx;
      var master = ctx.createGain();
      master.gain.value = this.muted ? 0.0001 : 0.9;
      master.connect(ctx.destination);
      this.master = master;

      // Ревербератсияи нарм бо импулси тасодуфӣ
      var rate = ctx.sampleRate;
      var len = Math.max(1, Math.floor(rate * 2.8));
      var impulse = ctx.createBuffer(2, len, rate);
      for (var c = 0; c < 2; c++) {
        var data = impulse.getChannelData(c);
        for (var i = 0; i < len; i++) {
          data[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 2.6);
        }
      }
      var conv = ctx.createConvolver();
      conv.buffer = impulse;
      var wet = ctx.createGain();
      wet.gain.value = 0.26;
      conv.connect(wet);
      wet.connect(master);
      this.reverb = conv;

      var musicBus = ctx.createGain();
      musicBus.gain.value = 0.55;
      musicBus.connect(master);
      musicBus.connect(conv);
      this.musicBus = musicBus;

      var sfxBus = ctx.createGain();
      sfxBus.gain.value = 0.8;
      sfxBus.connect(master);
      sfxBus.connect(conv);
      this.sfxBus = sfxBus;

      // Буфери садои сафед барои салют ва шикастан
      var nlen = Math.floor(rate * 1.2);
      var noise = ctx.createBuffer(1, nlen, rate);
      var nd = noise.getChannelData(0);
      for (var j = 0; j < nlen; j++) nd[j] = Math.random() * 2 - 1;
      this.noise = noise;
      return true;
    },

    resume: function () {
      if (!this.ctx) return;
      if (this.ctx.state === 'suspended') {
        try { this.ctx.resume(); } catch (e) {}
      }
    },

    setMuted: function (muted) {
      this.muted = !!muted;
      if (!this.ctx) return;
      var t = this.ctx.currentTime;
      this.master.gain.cancelScheduledValues(t);
      this.master.gain.setTargetAtTime(this.muted ? 0.0001 : 0.9, t, 0.06);
    },

    osc: function (dest, type, freq, start, dur, peak, attack, endFreq) {
      if (!this.ctx) return null;
      var ctx = this.ctx;
      var o = ctx.createOscillator();
      var g = ctx.createGain();
      o.type = type;
      o.frequency.setValueAtTime(Math.max(20, freq), start);
      if (endFreq) {
        o.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), start + dur);
      }
      var a = Math.min(Math.max(0.004, attack || 0.01), Math.max(0.005, dur * 0.5));
      g.gain.setValueAtTime(0.0001, start);
      g.gain.linearRampToValueAtTime(Math.max(0.0002, peak), start + a);
      g.gain.exponentialRampToValueAtTime(0.0001, start + dur);
      o.connect(g);
      g.connect(dest);
      o.start(start);
      o.stop(start + dur + 0.06);
      return o;
    },

    bell: function (dest, freq, start, dur, peak) {
      if (!this.ctx || !dest) return;
      this.osc(dest, 'sine', freq, start, dur || 1.6, peak || 0.1, 0.012);
      this.osc(dest, 'triangle', freq * 2.004, start, (dur || 1.6) * 0.52, (peak || 0.1) * 0.24, 0.008);
      this.osc(dest, 'sine', freq * 3.01, start, (dur || 1.6) * 0.28, (peak || 0.1) * 0.09, 0.006);
    },

    padChord: function (dest, freqs, start, dur, peak) {
      if (!this.ctx || !dest) return;
      for (var i = 0; i < freqs.length; i++) {
        this.osc(dest, 'triangle', freqs[i], start, dur, peak * (i === 0 ? 1.15 : 0.85), 0.7);
        this.osc(dest, 'sine', freqs[i] * 1.004, start, dur, peak * 0.55, 0.9);
      }
    },

    noiseBurst: function (start, dur, peak, f1, f2) {
      if (!this.ctx || !this.noise || !this.sfxBus) return;
      var ctx = this.ctx;
      var src = ctx.createBufferSource();
      src.buffer = this.noise;
      var filt = ctx.createBiquadFilter();
      filt.type = 'lowpass';
      filt.frequency.setValueAtTime(Math.max(80, f1), start);
      filt.frequency.exponentialRampToValueAtTime(Math.max(60, f2), start + dur);
      var g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, start);
      g.gain.linearRampToValueAtTime(Math.max(0.0002, peak), start + 0.012);
      g.gain.exponentialRampToValueAtTime(0.0001, start + dur);
      src.connect(filt);
      filt.connect(g);
      g.connect(this.sfxBus);
      src.start(start);
      src.stop(start + dur + 0.03);
    },

    startMusic: function () {
      if (!this.init()) return;
      if (this.musicOn) return;
      var self = this;
      var begin = function () {
        if (self.musicOn) return;
        self.musicOn = true;
        self.step = 0;
        self.nextTime = self.ctx.currentTime + 0.16;
        self.schedTimer = setInterval(function () { self.schedule(); }, 140);
        self.schedule();
      };
      if (this.ctx.state === 'suspended') {
        try { this.ctx.resume().then(begin).catch(begin); } catch (e) { begin(); }
      } else {
        begin();
      }
    },

    schedule: function () {
      if (!this.ctx || !this.musicOn) return;
      var horizon = this.ctx.currentTime + 0.7;
      var guard = 0;
      while (this.nextTime < horizon && guard < 16) {
        this.scheduleStep(this.step, this.nextTime);
        this.nextTime += STEP_DUR;
        this.step = (this.step + 1) % 32;
        guard++;
      }
    },

    scheduleStep: function (step, time) {
      var note = MELODY[step];
      if (note && NOTE[note]) this.bell(this.musicBus, NOTE[note], time, 1.55, 0.095);
      if (step % 8 === 0) {
        var bar = (step / 8) % CHORDS.length;
        this.padChord(this.musicBus, CHORDS[bar], time, 3.9, 0.032);
        this.osc(this.musicBus, 'sine', CHORDS[bar][0] / 2, time, 2.7, 0.065, 0.18);
      }
      if (step % 8 === 4) {
        this.bell(this.musicBus, NOTE.G6, time + 0.2, 1.0, 0.022);
      }
    },

    playChime: function (big) {
      if (!this.init()) return;
      this.resume();
      var t = this.ctx.currentTime + 0.02;
      var seq = big
        ? [NOTE.C5, NOTE.E5, NOTE.G5, NOTE.C6, NOTE.E6, NOTE.G6, NOTE.C6 * 2]
        : [NOTE.G5, NOTE.C6, NOTE.E6, NOTE.G6];
      for (var i = 0; i < seq.length; i++) {
        this.bell(this.sfxBus, seq[i], t + i * 0.09, 1.9, 0.145);
      }
      for (var j = 0; j < 5; j++) {
        this.bell(this.sfxBus, 2093 + Math.random() * 700, t + 0.28 + j * 0.075, 0.8, 0.024);
      }
    },

    playShatter: function () {
      if (!this.init()) return;
      this.resume();
      var t = this.ctx.currentTime;
      for (var i = 0; i < 16; i++) {
        this.osc(
          this.sfxBus, 'triangle',
          1000 + i * 130 + Math.random() * 150,
          t + i * 0.022, 0.65,
          0.042, 0.006,
          280 + Math.random() * 180
        );
      }
      this.osc(this.sfxBus, 'sine', 190, t, 0.85, 0.26, 0.01, 44);
      this.noiseBurst(t, 0.45, 0.22, 1600, 200);
    },

    playBoom: function (vol) {
      if (!this.ctx) return;
      var now = this.ctx.currentTime;
      if (now - this.lastBoom < 0.14) return;
      this.lastBoom = now;
      var v = (vol === undefined ? 0.55 : vol);
      this.noiseBurst(now, 0.55, 0.26 * v, 1700, 170);
      this.osc(this.sfxBus, 'sine', 128, now, 0.55, 0.22 * v, 0.008, 42);
      this.bell(this.sfxBus, 1567.98, now + 0.07, 1.0, 0.02 * v);
    }
  };

  var NOTE = {
    F2: 87.31, G2: 98.00, A2: 110.00, C3: 130.81, D3: 146.83, E3: 164.81, F3: 174.61,
    G3: 196.00, A3: 220.00, B3: 246.94, C4: 261.63, D4: 293.66, E4: 329.63, F4: 349.23,
    G4: 392.00, A4: 440.00, B4: 493.88, C5: 523.25, D5: 587.33, E5: 659.25, F5: 698.46,
    G5: 783.99, A5: 880.00, B5: 987.77, C6: 1046.50, D6: 1174.66, E6: 1318.51, G6: 1567.98
  };
  var STEP_DUR = 0.44;
  var MELODY = [
    'E5', null, 'G5', null, 'C6', null, 'B5', 'G5',
    'D5', null, 'G5', null, 'B5', null, 'A5', 'G5',
    'A5', 'G5', 'E5', null, 'F5', null, 'E5', 'D5',
    'C5', null, 'E5', 'G5', 'C6', null, 'G5', null
  ];
  var CHORDS = [
    [NOTE.C3, NOTE.G3, NOTE.C4, NOTE.E4],
    [NOTE.G2, NOTE.D3, NOTE.G3, NOTE.B3],
    [NOTE.A2, NOTE.E3, NOTE.A3, NOTE.C4],
    [NOTE.F2, NOTE.C3, NOTE.F3, NOTE.A3]
  ];

  /* ============================================================
     HTML5 Canvas — ситораҳо ва барфи афтанда
     ============================================================ */
  var snowCtx = snowCanvas ? snowCanvas.getContext('2d') : null;
  var fxCtx = fxCanvas ? fxCanvas.getContext('2d') : null;
  var flakes = [];
  var stars = [];

  function setupCanvases() {
    viewW = window.innerWidth || 390;
    viewH = window.innerHeight || 844;
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    [snowCanvas, fxCanvas].forEach(function (cv) {
      if (!cv) return;
      cv.width = Math.max(1, Math.round(viewW * dpr));
      cv.height = Math.max(1, Math.round(viewH * dpr));
    });
    if (snowCtx) snowCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    if (fxCtx) fxCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    buildSnow();
  }

  function buildSnow() {
    flakes = [];
    stars = [];
    var count = Math.max(46, Math.min(150, Math.round(viewW / 9)));
    if (REDUCED) count = Math.round(count * 0.45);
    for (var i = 0; i < count; i++) {
      var r = 0.9 + Math.random() * 2.3;
      flakes.push({
        x: Math.random() * viewW,
        y: Math.random() * viewH,
        r: r,
        vy: (REDUCED ? 9 : 18) + Math.random() * (REDUCED ? 10 : 30) + r * 3,
        drift: 6 + Math.random() * 16,
        phase: Math.random() * TAU,
        sway: 0.4 + Math.random() * 1.2,
        alpha: 0.24 + Math.random() * 0.56,
        color: Math.random() < 0.28 ? '#d9f3ff' : (Math.random() < 0.22 ? '#fff1bf' : '#f3f8ff')
      });
    }
    var starCount = Math.max(38, Math.min(90, Math.round(viewW / 16)));
    for (var j = 0; j < starCount; j++) {
      stars.push({
        x: Math.random() * viewW,
        y: Math.random() * viewH * 0.85,
        r: 0.6 + Math.random() * 1.35,
        phase: Math.random() * TAU,
        speed: 0.5 + Math.random() * 1.5,
        color: Math.random() < 0.22 ? '#ffe9a8' : (Math.random() < 0.18 ? '#a9efff' : '#ffffff')
      });
    }
  }

  function drawStars(t) {
    if (!snowCtx) return;
    for (var i = 0; i < stars.length; i++) {
      var s = stars[i];
      var tw = 0.22 + 0.62 * Math.abs(Math.sin(t * s.speed + s.phase));
      snowCtx.globalAlpha = tw;
      snowCtx.fillStyle = s.color;
      snowCtx.beginPath();
      snowCtx.arc(s.x, s.y, s.r, 0, TAU);
      snowCtx.fill();
    }
    snowCtx.globalAlpha = 1;
  }

  function drawFlakes(t, dt) {
    if (!snowCtx) return;
    for (var i = 0; i < flakes.length; i++) {
      var f = flakes[i];
      if (dt > 0) {
        f.x += (Math.sin(t * f.sway + f.phase) * f.drift + 5) * dt;
        f.y += f.vy * dt;
        if (f.y > viewH + 12) { f.y = -12; f.x = Math.random() * viewW; }
        if (f.x > viewW + 14) f.x = -14;
        if (f.x < -14) f.x = viewW + 14;
      }
      snowCtx.globalAlpha = f.alpha;
      snowCtx.fillStyle = f.color;
      snowCtx.beginPath();
      snowCtx.arc(f.x, f.y, f.r, 0, TAU);
      snowCtx.fill();
      if (f.r > 2.2) {
        snowCtx.globalAlpha = f.alpha * 0.28;
        snowCtx.beginPath();
        snowCtx.arc(f.x, f.y, f.r * 2.1, 0, TAU);
        snowCtx.fill();
      }
    }
    snowCtx.globalAlpha = 1;
  }

  var snowRaf = 0;
  var snowLast = 0;
  function snowFrame(now) {
    var dt = Math.min((now - snowLast) / 1000, 0.05);
    if (dt < 0) dt = 0.016;
    snowLast = now;
    if (snowCtx) {
      snowCtx.clearRect(0, 0, viewW, viewH);
      drawStars(now / 1000);
      drawFlakes(now / 1000, dt);
    }
    snowRaf = requestAnimationFrame(snowFrame);
  }

  function startSnow() {
    if (!snowCtx) return;
    if (REDUCED) {
      snowCtx.clearRect(0, 0, viewW, viewH);
      drawStars(0.6);
      drawFlakes(0, 0);
      return;
    }
    if (!snowRaf) {
      snowLast = performance.now();
      snowRaf = requestAnimationFrame(snowFrame);
    }
  }

  /* ============================================================
     HTML5 Canvas — оташи салют, ғубори тиллоӣ ва шикасти 2026
     ============================================================ */
  var fxParticles = [];
  var rockets = [];
  var fxRaf = 0;
  var fxLast = 0;
  var MAX_FX = 1150;

  var PALETTES = [
    ['#ffd700', '#fff3b0', '#ffb300', '#ffe066'],
    ['#8ce8ff', '#d9f8ff', '#3fc8ff', '#b3f1ff'],
    ['#ff8ad8', '#ffd0f0', '#ff4fb8', '#ffe3f6'],
    ['#b79bff', '#e6dcff', '#8a6bff', '#f0eaff'],
    ['#fff8e1', '#ffd700', '#8ce8ff', '#ffffff'],
    ['#7cffc4', '#d6ffee', '#2fe39b', '#ffd700']
  ];
  var GOLD_PALETTES = [
    PALETTES[0],
    PALETTES[4],
    ['#ffcf40', '#fff6cc', '#ffae00', '#ffffff'],
    ['#ffe98a', '#ffd700', '#8ce8ff', '#fff8e1']
  ];

  function addParticle(p) {
    if (fxParticles.length >= MAX_FX) return;
    if (!p.px) p.px = p.x;
    if (!p.py) p.py = p.y;
    if (!p.drag) p.drag = 0.98;
    if (!p.gravity) p.gravity = 0;
    fxParticles.push(p);
    ensureFx();
  }

  function ensureFx() {
    if (fxRaf || !fxCtx) return;
    fxLast = performance.now();
    fxRaf = requestAnimationFrame(fxFrame);
  }

  function pickPalette(goldOnly) {
    var list = goldOnly ? GOLD_PALETTES : PALETTES;
    return list[Math.floor(Math.random() * list.length)];
  }

  function explode(x, y, palette, count) {
    if (!fxCtx) return;
    var mobile = viewW < 600;
    var n = count || (mobile ? 48 : 82);
    if (REDUCED) n = Math.round(n * 0.65);
    var maxSpeed = mobile ? 230 : 340;
    for (var i = 0; i < n; i++) {
      var angle = Math.random() * TAU;
      var sp = (0.16 + Math.pow(Math.random(), 0.55)) * maxSpeed;
      var life = 0.85 + Math.random() * 0.9;
      addParticle({
        type: 'spark',
        x: x, y: y,
        px: x - Math.cos(angle) * sp * 0.018,
        py: y - Math.sin(angle) * sp * 0.018,
        vx: Math.cos(angle) * sp,
        vy: Math.sin(angle) * sp,
        life: life,
        maxLife: life,
        color: palette[i % palette.length],
        size: 1.2 + Math.random() * 1.9,
        gravity: 115,
        drag: 0.969
      });
    }
    for (var j = 0; j < 9; j++) {
      var a2 = Math.random() * TAU;
      var s2 = 30 + Math.random() * 120;
      addParticle({
        type: 'spark',
        x: x, y: y,
        vx: Math.cos(a2) * s2,
        vy: Math.sin(a2) * s2,
        life: 0.45 + Math.random() * 0.3,
        maxLife: 0.75,
        color: '#ffffff',
        size: 2.1,
        gravity: 30,
        drag: 0.95
      });
    }
  }

  function launchRocket(tx, ty, palette) {
    if (!fxCtx) return;
    var pal = palette || pickPalette(false);
    var sx = Math.max(24, Math.min(viewW - 24, tx + (Math.random() - 0.5) * Math.min(200, viewW * 0.2)));
    rockets.push({
      sx: sx, sy: viewH + 10,
      x: sx, y: viewH + 10,
      tx: tx, ty: ty,
      t: 0,
      dur: 0.5 + Math.random() * 0.16,
      palette: pal
    });
    ensureFx();
  }

  function updateRockets(dt) {
    if (!fxCtx) return;
    for (var i = rockets.length - 1; i >= 0; i--) {
      var r = rockets[i];
      var ox = r.x, oy = r.y;
      r.t += dt;
      var k = Math.min(1, r.t / r.dur);
      var e = 1 - Math.pow(1 - k, 2.2);
      r.x = r.sx + (r.tx - r.sx) * e;
      r.y = r.sy + (r.ty - r.sy) * e;
      fxCtx.globalAlpha = 0.9;
      fxCtx.strokeStyle = r.palette[(i + 1) % r.palette.length];
      fxCtx.lineWidth = 2.2;
      fxCtx.lineCap = 'round';
      fxCtx.beginPath();
      fxCtx.moveTo(ox, oy);
      fxCtx.lineTo(r.x, r.y);
      fxCtx.stroke();
      // Думи тиллоӣ
      if (fxParticles.length < MAX_FX - 20) {
        fxParticles.push({
          type: 'spark', x: r.x, y: r.y, px: ox, py: oy,
          vx: (Math.random() - 0.5) * 22, vy: 28 + Math.random() * 46,
          life: 0.35, maxLife: 0.35,
          color: r.palette[0], size: 1.35, gravity: 15, drag: 0.96
        });
      }
      if (k >= 1) {
        explode(r.tx, r.ty, r.palette);
        if (Math.random() < 0.7) Sound.playBoom(0.55);
        rockets.splice(i, 1);
      }
    }
  }

  function fxFrame(now) {
    var dt = Math.min((now - fxLast) / 1000, 0.05);
    if (dt < 0) dt = 0.016;
    fxLast = now;
    if (fxCtx) {
      fxCtx.clearRect(0, 0, viewW, viewH);
      fxCtx.globalCompositeOperation = 'lighter';
      updateRockets(dt);
      for (var i = fxParticles.length - 1; i >= 0; i--) {
        var p = fxParticles[i];
        p.px = p.x;
        p.py = p.y;
        p.life -= dt;
        if (p.life <= 0) { fxParticles.splice(i, 1); continue; }
        var damp = Math.pow(p.drag, dt * 60);
        p.vx *= damp;
        p.vy = p.vy * damp + p.gravity * dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        var alpha = Math.max(0, Math.min(1, p.life / p.maxLife));
        if (p.type === 'dust') {
          fxCtx.globalAlpha = alpha * 0.55;
          fxCtx.fillStyle = p.color;
          fxCtx.beginPath();
          fxCtx.arc(p.x, p.y, p.size, 0, TAU);
          fxCtx.fill();
        } else {
          fxCtx.globalAlpha = Math.min(1, alpha * 1.25);
          fxCtx.strokeStyle = p.color;
          fxCtx.lineWidth = Math.max(0.6, p.size * (0.45 + 0.55 * alpha));
          fxCtx.lineCap = 'round';
          fxCtx.beginPath();
          fxCtx.moveTo(p.px, p.py);
          fxCtx.lineTo(p.x, p.y);
          fxCtx.stroke();
          if (p.size > 2) {
            fxCtx.globalAlpha = alpha * 0.55;
            fxCtx.fillStyle = p.color;
            fxCtx.beginPath();
            fxCtx.arc(p.x, p.y, p.size * 0.75, 0, TAU);
            fxCtx.fill();
          }
        }
      }
      fxCtx.globalAlpha = 1;
      fxCtx.globalCompositeOperation = 'source-over';
    }
    if (fxParticles.length || rockets.length) fxRaf = requestAnimationFrame(fxFrame);
    else fxRaf = 0;
  }

  function shatterYear(el) {
    if (!el || !fxCtx) return;
    var rect = el.getBoundingClientRect();
    var style = window.getComputedStyle(el);
    var w = Math.max(20, Math.round(rect.width));
    var h = Math.max(20, Math.round(rect.height));
    var off = document.createElement('canvas');
    off.width = Math.min(1200, w);
    off.height = Math.min(600, h);
    var octx = off.getContext('2d', { willReadFrequently: true });
    if (!octx) return;
    var fontSize = parseFloat(style.fontSize) || 160;
    try {
      if ('letterSpacing' in octx) octx.letterSpacing = style.letterSpacing || '0px';
    } catch (e) {}
    octx.font = '900 ' + fontSize + 'px Inter, system-ui, -apple-system, sans-serif';
    octx.textAlign = 'center';
    octx.textBaseline = 'middle';
    octx.fillStyle = '#ffffff';
    octx.fillText(el.textContent.trim(), off.width / 2, off.height / 2);
    var img;
    try { img = octx.getImageData(0, 0, off.width, off.height).data; } catch (e) { return; }
    var step = off.width > 560 ? 6 : 4;
    var cx = rect.left + w / 2;
    var cy = rect.top + h / 2;
    var colors = ['#ffd700', '#fff0a8', '#ffb627', '#fff8dc', '#8ce8ff', '#ffe066'];
    var count = 0;
    var maxParticles = REDUCED ? 420 : 1350;
    for (var y = 0; y < off.height; y += step) {
      for (var x = 0; x < off.width; x += step) {
        var idx = (y * off.width + x) * 4;
        if (img[idx + 3] > 100 && count < maxParticles) {
          var px = rect.left + x * (w / off.width);
          var py = rect.top + y * (h / off.height);
          var dx = px - cx;
          var dy = py - cy;
          var dist = Math.sqrt(dx * dx + dy * dy) || 1;
          var ang = Math.atan2(dy, dx) + (Math.random() - 0.5) * 0.5;
          var speed = 80 + Math.random() * 280 + (dist < 70 ? 170 : 0);
          count++;
          addParticle({
            type: 'spark',
            x: px, y: py,
            px: px, py: py,
            vx: Math.cos(ang) * speed + (Math.random() - 0.5) * 40,
            vy: Math.sin(ang) * speed - 50 - Math.random() * 130,
            life: 1.1 + Math.random() * 1.1,
            maxLife: 2.2,
            color: colors[Math.floor(Math.random() * colors.length)],
            size: 1.15 + Math.random() * 2.1,
            gravity: 250,
            drag: 0.982
          });
        }
      }
    }
  }

  var dustTimer = 0;
  function startIntroDust() {
    if (REDUCED) return;
    stopIntroDust();
    dustTimer = setInterval(function () {
      if (state !== 'intro' || !fxCtx) return;
      addParticle({
        type: 'dust',
        x: Math.random() * viewW,
        y: viewH + 10,
        vx: (Math.random() - 0.5) * 14,
        vy: -16 - Math.random() * 26,
        life: 3.4 + Math.random() * 1.8,
        maxLife: 5.2,
        color: Math.random() < 0.65 ? '#ffd700' : '#8ce8ff',
        size: 0.9 + Math.random() * 1.8,
        gravity: -3,
        drag: 0.999
      });
    }, 170);
  }
  function stopIntroDust() {
    if (dustTimer) { clearInterval(dustTimer); dustTimer = 0; }
  }

  function launchShow(count, goldOnly, sound) {
    for (var i = 0; i < count; i++) {
      (function (idx) {
        setTimeout(function () {
          if (state !== 'transition' && state !== 'main') return;
          var x = viewW * (0.12 + Math.random() * 0.76);
          var y = viewH * (0.13 + Math.random() * 0.48);
          launchRocket(x, y, pickPalette(goldOnly));
          if (sound && Math.random() < 0.55) Sound.playBoom(0.5);
        }, idx * 170 + Math.random() * 70);
      })(i);
    }
  }

  /* ============================================================
     Огоҳиномаҳо ва Service Worker
     ============================================================ */
  var swPromise = null;
  var midnightNoticeSent = false;
  var triggerScheduled = false;
  var pageMidnightTimer = 0;

  function scheduleTrigger(reg) {
    if (!reg || triggerScheduled) return false;
    try {
      if (typeof window.TimestampTrigger === 'undefined') return false;
      if (!('showTrigger' in Notification.prototype)) return false;
      reg.showNotification(NOTIF.title, {
        body: NOTIF.body,
        icon: NOTIF.icon,
        badge: NOTIF.badge,
        tag: NOTIF.tag,
        renotify: true,
        silent: false,
        vibrate: [200, 100, 200, 100, 320],
        lang: 'tg',
        data: { url: '/newyear' },
        showTrigger: new window.TimestampTrigger(TARGET_MS)
      });
      triggerScheduled = true;
      return true;
    } catch (e) {
      return false;
    }
  }

  function askNotificationPermission() {
    if (!('Notification' in window)) return Promise.resolve('unsupported');
    try {
      if (Notification.permission === 'default') {
        return Notification.requestPermission().catch(function () { return Notification.permission || 'denied'; });
      }
      return Promise.resolve(Notification.permission);
    } catch (e) {
      return Promise.resolve('unsupported');
    }
  }

  function ensureSW() {
    if (!('serviceWorker' in navigator)) return Promise.resolve(null);
    if (!swPromise) {
      swPromise = navigator.serviceWorker
        .register('/newyear/sw.js', { scope: '/newyear' })
        .then(function () { return navigator.serviceWorker.ready; })
        .catch(function () { return null; });
    }
    return swPromise;
  }

  function notifyNow(title, body, tag) {
    if (!('Notification' in window) || Notification.permission !== 'granted') {
      return Promise.resolve(false);
    }
    var opts = {
      body: body,
      icon: NOTIF.icon,
      badge: NOTIF.badge,
      tag: tag || NOTIF.tag,
      renotify: true,
      silent: false,
      vibrate: [200, 100, 200, 100, 320],
      lang: 'tg'
    };
    return ensureSW().then(function (reg) {
      if (reg && typeof reg.showNotification === 'function') {
        return reg.showNotification(title, opts).then(function () { return true; }).catch(function () { return fallbackNotify(title, opts); });
      }
      return fallbackNotify(title, opts);
    }).catch(function () { return fallbackNotify(title, opts); });
  }

  function fallbackNotify(title, opts) {
    try {
      var n = new Notification(title, opts);
      n.onclick = function () { try { window.focus(); n.close(); } catch (e) {} };
      return true;
    } catch (e) {
      return false;
    }
  }

  function schedulePageMidnight() {
    if (pageMidnightTimer) {
      clearTimeout(pageMidnightTimer);
      pageMidnightTimer = 0;
    }
    var delay = TARGET_MS - Date.now();
    if (delay <= 0) return;
    if (delay > 2147483647) delay = 2147483647;
    pageMidnightTimer = setTimeout(function () {
      pageMidnightTimer = 0;
      if (Date.now() >= TARGET_MS - 50) enterMidnight();
      else schedulePageMidnight();
    }, Math.min(delay + 120, 2147483647));
  }

  function scheduleMidnightNotification() {
    if (!('Notification' in window) || Notification.permission !== 'granted') return;
    ensureSW().then(function (reg) {
      if (!reg) return;
      if (scheduleTrigger(reg)) return;
      var worker = reg.active || navigator.serviceWorker.controller;
      if (worker) {
        worker.postMessage({
          type: 'SCHEDULE_NEWYEAR',
          at: TARGET_MS,
          title: NOTIF.title,
          body: NOTIF.body,
          tag: NOTIF.tag,
          icon: NOTIF.icon,
          badge: NOTIF.badge
        });
      }
    });
    schedulePageMidnight();
  }

  function sendMidnightNotification() {
    if (midnightNoticeSent) return;
    midnightNoticeSent = true;
    if (triggerScheduled) return;
    if (!('Notification' in window) || Notification.permission !== 'granted') return;
    var already = false;
    try { already = localStorage.getItem('ny_2027_notified') === '1'; } catch (e) {}
    if (already) return;
    try { localStorage.setItem('ny_2027_notified', '1'); } catch (e) {}
    notifyNow(NOTIF.title, NOTIF.body, NOTIF.tag);
  }

  /* ============================================================
     Паёмҳои кӯтоҳ ва намуди огоҳинома
     ============================================================ */
  var toastTimer = 0;
  function showToast(msg) {
    if (!toastEl) return;
    toastEl.textContent = msg;
    toastEl.classList.add('is-on');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { toastEl.classList.remove('is-on'); }, 2800);
  }

  var previewTimer = 0;
  var previewHideTimer = 0;
  function showPreview() {
    if (!previewEl) return;
    clearTimeout(previewTimer);
    clearTimeout(previewHideTimer);
    previewEl.hidden = false;
    // Барои оғози аниматсияи CSS
    void previewEl.offsetWidth;
    previewEl.classList.add('is-on');
    previewTimer = setTimeout(function () {
      previewEl.classList.remove('is-on');
      previewHideTimer = setTimeout(function () { previewEl.hidden = true; }, 420);
    }, 6800);
  }

  /* ============================================================
     Таймер ва ҷашни нимашабӣ
     ============================================================ */
  var countdownTimer = 0;
  var midnightCelebrated = false;
  var midnightLoopTimer = 0;

  function pad2(n) { return n < 10 ? '0' + n : '' + n; }

  function setTimeText(el, val) {
    if (el && el.textContent !== val) el.textContent = val;
  }

  function updateCountdown() {
    var diff = TARGET_MS - Date.now();
    if (diff < 0) diff = 0;
    var days = Math.floor(diff / 86400000);
    var hours = Math.floor((diff % 86400000) / 3600000);
    var mins = Math.floor((diff % 3600000) / 60000);
    var secs = Math.floor((diff % 60000) / 1000);
    setTimeText(daysEl, pad2(days));
    setTimeText(hoursEl, pad2(hours));
    setTimeText(minsEl, pad2(mins));
    setTimeText(secsEl, pad2(secs));
    if (diff <= 0) enterMidnight();
  }

  function startCountdown() {
    if (!countdownTimer) countdownTimer = setInterval(updateCountdown, 250);
    updateCountdown();
  }

  function midnightLoop() {
    if (!midnightCelebrated) return;
    if (!document.hidden) {
      var x = viewW * (0.1 + Math.random() * 0.8);
      var y = viewH * (0.12 + Math.random() * 0.5);
      launchRocket(x, y, pickPalette(true));
      if (Math.random() < 0.4) Sound.playBoom(0.35);
      if (Math.random() < 0.45) {
        setTimeout(function () {
          if (!midnightCelebrated) return;
          launchRocket(viewW * (0.1 + Math.random() * 0.8), viewH * (0.12 + Math.random() * 0.5), pickPalette(true));
        }, 200);
      }
    }
    midnightLoopTimer = setTimeout(midnightLoop, 430 + Math.random() * 420);
  }

  function enterMidnight() {
    if (midnightCelebrated) return;
    midnightCelebrated = true;
    document.body.classList.add('is-midnight');
    if (midnightMsg) midnightMsg.hidden = false;
    setTimeText(daysEl, '00');
    setTimeText(hoursEl, '00');
    setTimeText(minsEl, '00');
    setTimeText(secsEl, '00');
    Sound.playChime(true);
    // Салютҳои фаврии тиллоӣ дар тамоми экран
    explode(viewW * 0.5, viewH * 0.38, GOLD_PALETTES[0]);
    explode(viewW * 0.22, viewH * 0.42, GOLD_PALETTES[1]);
    explode(viewW * 0.78, viewH * 0.4, GOLD_PALETTES[2]);
    Sound.playBoom(0.65);
    launchShow(5, true, true);
    midnightLoop();
    sendMidnightNotification();
  }

  /* ============================================================
     Ҷараёни асосӣ: хуш омадед → муқаддима → гузариш → асосӣ
     ============================================================ */
  var introTimers = [];
  var transTimers = [];
  var phraseMs = REDUCED ? 1900 : 3100;

  function playIntro() {
    introEl.hidden = false;
    introEl.classList.remove('is-leaving');
    introEl.classList.add('is-playing');
    introTimers.forEach(clearTimeout);
    introTimers = [];
    phrases.forEach(function (p) { p.classList.remove('is-active', 'is-leaving'); });
    startIntroDust();

    function show(index) {
      if (state !== 'intro') return;
      phrases.forEach(function (p, idx) {
        p.classList.toggle('is-active', idx === index);
        p.classList.toggle('is-leaving', idx === index - 1);
      });
      if (index < phrases.length - 1) {
        introTimers.push(setTimeout(function () { show(index + 1); }, phraseMs));
      } else {
        introTimers.push(setTimeout(function () { goTransition(); }, phraseMs));
      }
    }
    show(0);
  }

  function skipIntro() {
    if (state !== 'intro') return;
    introTimers.forEach(clearTimeout);
    introTimers = [];
    stopIntroDust();
    goTransition();
  }

  function goTransition() {
    if (state !== 'intro') return;
    state = 'transition';
    introTimers.forEach(clearTimeout);
    introTimers = [];
    stopIntroDust();
    phrases.forEach(function (p) { p.classList.remove('is-active', 'is-leaving'); });
    introEl.classList.add('is-leaving');
    setTimeout(function () {
      introEl.hidden = true;
      introEl.classList.remove('is-leaving', 'is-playing');
    }, REDUCED ? 10 : 520);

    currentTransition();
  }

  function currentTransition() {
    transTimers.forEach(clearTimeout);
    transTimers = [];
    year2026.classList.remove('is-shattering');
    year2027.classList.remove('is-arriving');
    transCaption.classList.remove('is-arriving');
    transitionEl.hidden = false;
    transitionEl.classList.remove('is-leaving');

    var tShatter = REDUCED ? 380 : 1250;
    var t2027 = REDUCED ? 520 : 1600;
    var tFinish = REDUCED ? 1200 : 3700;

    transTimers.push(setTimeout(function () {
      if (state !== 'transition') return;
      shatterYear(year2026);
      year2026.classList.add('is-shattering');
      Sound.playShatter();
    }, tShatter));

    transTimers.push(setTimeout(function () {
      if (state !== 'transition') return;
      year2027.classList.add('is-arriving');
      transCaption.classList.add('is-arriving');
      Sound.playChime(false);
      // Салют дар тамоми экран
      explode(viewW * 0.5, viewH * 0.44, GOLD_PALETTES[0], REDUCED ? 60 : 100);
      Sound.playBoom(0.7);
      launchShow(5, false, true);
    }, t2027));

    transTimers.push(setTimeout(function () {
      finishTransition();
    }, tFinish));
  }

  function finishTransition() {
    if (state !== 'transition') return;
    state = 'main';
    transTimers.forEach(clearTimeout);
    transTimers = [];
    transitionEl.classList.add('is-leaving');
    setTimeout(function () {
      transitionEl.hidden = true;
      transitionEl.classList.remove('is-leaving');
      year2027.classList.remove('is-arriving');
      year2026.classList.remove('is-shattering');
      transCaption.classList.remove('is-arriving');
    }, REDUCED ? 10 : 520);

    mainEl.hidden = false;
    mainEl.classList.remove('is-entering');
    void mainEl.offsetWidth;
    mainEl.classList.add('is-entering');
    window.scrollTo(0, 0);
    startCountdown();
    schedulePageMidnight();

    if (!REDUCED) {
      setTimeout(function () {
        if (state !== 'main') return;
        launchShow(4, false, true);
      }, 220);
    }
    setTimeout(function () { mainEl.classList.remove('is-entering'); }, 1200);
  }

  function handleStart() {
    if (state !== 'welcome') return;
    state = 'intro';
    document.body.classList.add('is-started');

    // Мусиқӣ ва садо фавран дар дохили пахши корбар оғоз мешаванд
    Sound.init();
    Sound.resume();
    Sound.startMusic();

    // Дархости иҷозати огоҳинома ҳангоми ҳамон пахш
    var permPromise = askNotificationPermission();
    ensureSW().then(function () { return permPromise; }).then(function (perm) {
      if (perm === 'granted') scheduleMidnightNotification();
    }).catch(function () {});
    schedulePageMidnight();

    welcomeEl.classList.add('is-leaving');
    setTimeout(function () {
      welcomeEl.hidden = true;
      welcomeEl.classList.remove('is-leaving');
      if (state === 'intro') playIntro();
    }, REDUCED ? 20 : 560);
  }

  /* ============================================================
     Тугмаҳо ва ҳодисаҳо
     ============================================================ */
  function handleTestNotif() {
    Sound.init();
    Sound.resume();
    Sound.playChime(false);
    showPreview();
    ensureSW();
    askNotificationPermission().then(function (perm) {
      if (perm === 'granted') {
        return notifyNow(NOTIF.title, NOTIF.body, 'nigoh-newyear-test').then(function (ok) {
          showToast(ok ? 'Огоҳиномаи намунавӣ фиристода шуд' : 'Намуди огоҳинома дар саҳифа нишон дода шуд');
        });
      }
      showToast('Намуди огоҳинома дар саҳифа нишон дода шуд');
    }).catch(function () {
      showToast('Намуди огоҳинома дар саҳифа нишон дода шуд');
    });
  }

  function toggleMute() {
    var muted = !Sound.muted;
    Sound.setMuted(muted);
    muteBtn.setAttribute('aria-pressed', muted ? 'true' : 'false');
    var label = muted ? 'Даргиронидани мусиқӣ' : 'Хомӯш кардани мусиқӣ';
    muteBtn.setAttribute('aria-label', label);
    muteBtn.setAttribute('title', label);
  }

  function launchFireworksShow() {
    Sound.init();
    Sound.resume();
    explode(viewW * 0.5, viewH * 0.34, pickPalette(false));
    Sound.playBoom(0.65);
    launchShow(5, false, true);
  }

  function copyLinkFallback() {
    var ta = document.createElement('textarea');
    ta.value = SHARE_URL;
    ta.setAttribute('readonly', '');
    ta.className = 'ny-copy-helper';
    document.body.appendChild(ta);
    ta.select();
    var ok = false;
    try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
    document.body.removeChild(ta);
    return ok;
  }

  function handleShare() {
    var done = function (ok) {
      showToast(ok ? 'Пайванд нусхабардорӣ шуд!' : 'Пайванд: ' + SHARE_URL);
    };
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(SHARE_URL).then(function () { done(true); }).catch(function () {
        done(copyLinkFallback());
      });
    } else {
      done(copyLinkFallback());
    }
  }

  function handleMainClick(e) {
    if (state !== 'main') return;
    if (e.target && e.target.closest && e.target.closest('button, a')) return;
    Sound.init();
    Sound.resume();
    var x = e.clientX || viewW / 2;
    var y = e.clientY || viewH / 2;
    explode(x, y, pickPalette(false));
    Sound.playBoom(0.55);
  }

  function init() {
    setupCanvases();
    startSnow();
    var resizeTimer = 0;
    window.addEventListener('resize', function () {
      clearTimeout(resizeTimer);
      resizeTimer = setTimeout(function () {
        setupCanvases();
        if (REDUCED) startSnow();
      }, 120);
    });

    startBtn.addEventListener('click', handleStart);
    skipBtn.addEventListener('click', skipIntro);
    muteBtn.addEventListener('click', toggleMute);
    testNotifBtn.addEventListener('click', handleTestNotif);
    fireworksBtn.addEventListener('click', launchFireworksShow);
    shareBtn.addEventListener('click', handleShare);
    mainEl.addEventListener('click', handleMainClick);

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && state === 'intro') skipIntro();
    });
    document.addEventListener('pointerdown', function () {
      if (Sound.ctx && Sound.ctx.state === 'suspended') Sound.resume();
    }, { passive: true });
    document.addEventListener('visibilitychange', function () {
      if (!document.hidden && state === 'main') updateCountdown();
    });
  }

  init();
})();
