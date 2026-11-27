/* Файл: манзараи 3D-и саҳифаи асосӣ — шаҳраки хурди изометрӣ (хона, мактаб, роҳ, телефон),
   ки бо scroll мисли филм пеш меравад: 1) фарзанд ба мактаб меравад, 2) телефон ва вақти экран,
   3) бозӣ маҳкам мешавад, 4) чат ва паём, 5) сипари ҳимоя тамоми оиларо мепӯшонад.
   Агар WebGL набошад ё корбар ҳаракати камро интихоб карда бошад, акси статикӣ мемонад. */
import * as THREE from '../vendor/three/three.module.min.js';
import { RoundedBoxGeometry } from '../vendor/three/RoundedBoxGeometry.js';

const root = document.querySelector('[data-story]');
const canvas = root && root.querySelector('.st-canvas');
const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
const params = new URLSearchParams(location.search);
const FILM = params.has('film');
const DEBUG = params.has('debug');

if (root && canvas && (!reduced || FILM)) start();

function start() {
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, preserveDrawingBuffer: FILM });
  } catch (e) {
    root.classList.add('st-nogl');
    return;
  }
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.outputColorSpace = THREE.SRGBColorSpace;

  const scene = new THREE.Scene();
  const camera = new THREE.OrthographicCamera(-1, 1, 1, -1, -100, 200);
  const ISO = new THREE.Vector3(1, 0.92, 1).normalize();

  /* ---------- Рангҳо (равшан / торик) ---------- */
  const PAL = {
    light: { white: 0xffffff, tile: 0xf2eff9, ground: 0xe7e2f3, roof: 0xeee9fb, glass: 0x5b6cf0, glassEm: 0x000000,
      tree: 0xa9e4c7, trunk: 0xd9c3a8, path: 0xfaf8ff, hemiSky: 0xffffff, hemiGround: 0xd8d0ee, hemi: 1.15, sun: 2.3 },
    dark: { white: 0xdfe3f6, tile: 0x262d52, ground: 0x1c2244, roof: 0x313a6a, glass: 0x8b9bff, glassEm: 0x3b4bd0,
      tree: 0x3f8f72, trunk: 0x7a6650, path: 0x343c66, hemiSky: 0x8f9cff, hemiGround: 0x141a36, hemi: .75, sun: 1.25 },
  };
  const BLUE = 0x4357e0, PINK = 0xff5fa2, TEAL = 0x19c3a6, AMBER = 0xffb547, RED = 0xff5d6c;

  const mats = {
    white: new THREE.MeshStandardMaterial({ roughness: .55 }),
    tile: new THREE.MeshStandardMaterial({ roughness: .7 }),
    ground: new THREE.MeshStandardMaterial({ roughness: .8 }),
    roof: new THREE.MeshStandardMaterial({ roughness: .5 }),
    glass: new THREE.MeshStandardMaterial({ roughness: .15, metalness: .1 }),
    tree: new THREE.MeshStandardMaterial({ roughness: .8 }),
    trunk: new THREE.MeshStandardMaterial({ roughness: .9 }),
    path: new THREE.MeshStandardMaterial({ roughness: .6 }),
    blue: new THREE.MeshStandardMaterial({ color: BLUE, roughness: .35 }),
    pink: new THREE.MeshStandardMaterial({ color: PINK, roughness: .35 }),
    teal: new THREE.MeshStandardMaterial({ color: TEAL, roughness: .4 }),
    amber: new THREE.MeshStandardMaterial({ color: AMBER, roughness: .4, emissive: AMBER, emissiveIntensity: .15 }),
    dim: new THREE.MeshStandardMaterial({ color: 0xc9c4dc, roughness: .6 }),
    navy: new THREE.MeshStandardMaterial({ color: 0x141b3d, roughness: .35, metalness: .2 }),
    fence: new THREE.MeshBasicMaterial({ color: TEAL, transparent: true, opacity: .0, depthWrite: false }),
    dome: new THREE.MeshPhysicalMaterial({ color: 0x8fa0ff, roughness: .1, transparent: true, opacity: 0,
      depthWrite: false, side: THREE.DoubleSide, clearcoat: 1 }),
  };

  const hemi = new THREE.HemisphereLight();
  scene.add(hemi);
  const sun = new THREE.DirectionalLight(0xfff3e6);
  sun.position.set(14, 24, 6);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  Object.assign(sun.shadow.camera, { left: -22, right: 22, top: 22, bottom: -22, near: 1, far: 70 });
  sun.shadow.bias = -0.0004;
  sun.shadow.radius = 6;
  scene.add(sun);

  function applyTheme() {
    const p = document.documentElement.dataset.theme === 'dark' ? PAL.dark : PAL.light;
    mats.white.color.set(p.white); mats.tile.color.set(p.tile); mats.ground.color.set(p.ground);
    mats.roof.color.set(p.roof); mats.glass.color.set(p.glass); mats.glass.emissive.set(p.glassEm);
    mats.tree.color.set(p.tree); mats.trunk.color.set(p.trunk); mats.path.color.set(p.path);
    hemi.color.set(p.hemiSky); hemi.groundColor.set(p.hemiGround); hemi.intensity = p.hemi; sun.intensity = p.sun;
    dirty = true;
  }

  /* ---------- Ёрдамчиҳо ---------- */
  const rbox = (w, h, d, r, mat, seg = 4) => {
    const m = new THREE.Mesh(new RoundedBoxGeometry(w, h, d, seg, Math.min(r, w / 2, h / 2, d / 2)), mat);
    m.castShadow = true; m.receiveShadow = true; return m;
  };
  const sphere = (r, mat) => { const m = new THREE.Mesh(new THREE.SphereGeometry(r, 32, 20), mat); m.castShadow = true; return m; };
  const at = (obj, x, y, z) => { obj.position.set(x, y, z); return obj; };
  const ss = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
  const lerp = (a, b, t) => a + (b - a) * t;

  function labelTexture(text, bg, fg, w = 512, h = 160) {
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const g = c.getContext('2d');
    g.fillStyle = bg; g.beginPath(); g.roundRect(0, 0, w, h, h * .3); g.fill();
    g.fillStyle = fg; g.font = `800 ${Math.round(h * .5)}px Inter, system-ui, sans-serif`;
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, w / 2, h / 2 + 4);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t;
  }
  const sign = (text, bg, fg, w, h) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h),
      new THREE.MeshStandardMaterial({ map: labelTexture(text, bg, fg), roughness: .4, transparent: true }));
    return m;
  };

  /* ---------- Замин: плитаҳои мудаввар мисли макет ---------- */
  const world = new THREE.Group();
  scene.add(world);
  const groundSlab = at(rbox(34, 1, 34, .5, mats.ground, 2), 0, -0.75, 0);
  groundSlab.castShadow = false;
  world.add(groundSlab);
  const tileGeo = new RoundedBoxGeometry(4.5, .5, 4.5, 3, .35);
  const N = 7, step = 4.8;
  const tiles = new THREE.InstancedMesh(tileGeo, mats.tile, N * N);
  tiles.receiveShadow = true;
  const tmp = new THREE.Object3D();
  for (let i = 0, k = 0; i < N; i++) for (let j = 0; j < N; j++, k++) {
    tmp.position.set((i - (N - 1) / 2) * step, -0.25, (j - (N - 1) / 2) * step);
    tmp.updateMatrix(); tiles.setMatrixAt(k, tmp.matrix);
  }
  world.add(tiles);

  /* ---------- Хона ---------- */
  const house = new THREE.Group();
  house.add(at(rbox(5, 4, 5, 1, mats.white, 6), 0, 2, 0));
  house.add(at(rbox(5.4, .7, 5.4, .35, mats.roof, 4), 0, 4.25, 0));
  // Тирезаи камонӣ ва дар дар рӯи пеш (+z).
  const win = rbox(1.5, 2, .2, .7, mats.glass, 6); house.add(at(win, -1.1, 2.2, 2.52));
  const door = rbox(1.3, 2.4, .2, .25, mats.blue); house.add(at(door, 1.1, 1.2, 2.52));
  // Соябон бо рахҳо.
  for (let i = 0; i < 5; i++) {
    const s = rbox(.42, .18, 1.1, .08, i % 2 ? mats.white : mats.pink);
    s.rotation.x = .45; house.add(at(s, -1.95 + i * .43 + .1, 3.45, 2.85));
  }
  const houseSign = sign('NIGOH', '#4357e0', '#ffffff', 2.6, .8);
  house.add(at(houseSign, 0.0, 4.25, 2.72));
  // Нимкат.
  const bench = new THREE.Group();
  bench.add(at(rbox(2, .18, .7, .08, mats.white), 0, .7, 0));
  bench.add(at(rbox(2, .6, .14, .07, mats.white), 0, 1.1, -.3));
  bench.add(at(rbox(.14, .7, .6, .05, mats.white), -.85, .35, 0));
  bench.add(at(rbox(.14, .7, .6, .05, mats.white), .85, .35, 0));
  house.add(at(bench, 3.6, 0, 2.6));
  at(house, -7, 0, 4.5);
  world.add(house);

  /* ---------- Мактаб ---------- */
  const school = new THREE.Group();
  school.add(at(rbox(8, 4.6, 5, .9, mats.white, 6), 0, 2.3, 0));
  school.add(at(rbox(8.4, .7, 5.4, .35, mats.roof), 0, 4.9, 0));
  for (let r = 0; r < 2; r++) for (let c = 0; c < 4; c++) {
    school.add(at(rbox(1.1, 1, .2, .25, mats.glass), -2.7 + c * 1.8, 1.6 + r * 1.7, 2.52));
  }
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(.07, .07, 3.2, 12), mats.white);
  pole.castShadow = true; school.add(at(pole, 3.2, 6.8, 1.6));
  const flag = new THREE.Mesh(new THREE.PlaneGeometry(1.6, 1, 12, 4), new THREE.MeshStandardMaterial({ color: TEAL, side: THREE.DoubleSide, roughness: .6 }));
  flag.castShadow = true; school.add(at(flag, 4.02, 7.8, 1.6));
  const flagBase = flag.geometry.attributes.position.array.slice();
  const schoolSign = sign(root.dataset.school || 'School', '#19c3a6', '#ffffff', 3.2, .8);
  school.add(at(schoolSign, 0, 4.9, 2.72));
  at(school, 6.5, 0, -6.5);
  world.add(school);
  // Ҳудуди бехатар (geofence) атрофи мактаб.
  const fence = new THREE.Mesh(new THREE.RingGeometry(6.2, 6.6, 64), mats.fence);
  fence.rotation.x = -Math.PI / 2; at(fence, 6.5, .03, -6.5); world.add(fence);

  /* ---------- Дарахтҳо ---------- */
  const tree = (x, z, s = 1) => {
    const g = new THREE.Group();
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(.18 * s, .24 * s, 1.2 * s, 10), mats.trunk);
    trunk.castShadow = true; g.add(at(trunk, 0, .6 * s, 0));
    g.add(at(sphere(1.05 * s, mats.tree), 0, 1.9 * s, 0));
    g.add(at(sphere(.75 * s, mats.tree), .55 * s, 2.5 * s, .2 * s));
    return at(g, x, 0, z);
  };
  [[-12, -3, 1], [-2, -11, .9], [12, 3, 1.1], [-12.5, 10, .8], [2.5, 12, .9], [13, -12, .8]]
    .forEach(([x, z, s]) => world.add(tree(x, z, s)));

  /* ---------- Роҳи хона → мактаб ---------- */
  const route = new THREE.CatmullRomCurve3([
    new THREE.Vector3(-5.9, .05, 7.6), new THREE.Vector3(-3, .05, 8.2), new THREE.Vector3(0, .05, 4),
    new THREE.Vector3(0.6, .05, -1), new THREE.Vector3(3.5, .05, -2.6), new THREE.Vector3(5.4, .05, -3.6),
  ]);
  const STONES = 22;
  const stones = [];
  for (let i = 0; i < STONES; i++) {
    const p = route.getPointAt(i / (STONES - 1));
    const s = rbox(.9, .14, .9, .3, mats.path.clone(), 2);
    s.castShadow = false;
    at(s, p.x, .07, p.z); world.add(s); stones.push(s);
  }

  /* ---------- Фарзанд (нишонаи ҷой) ---------- */
  const kid = new THREE.Group();
  const pinHead = sphere(.62, mats.pink); kid.add(at(pinHead, 0, 1.75, 0));
  const pinTip = new THREE.Mesh(new THREE.ConeGeometry(.42, 1.05, 24), mats.pink);
  pinTip.rotation.x = Math.PI; pinTip.castShadow = true; kid.add(at(pinTip, 0, 1.05, 0));
  kid.add(at(sphere(.26, mats.white), 0, 1.8, .45));
  const kidShadow = new THREE.Mesh(new THREE.CircleGeometry(.5, 24), new THREE.MeshBasicMaterial({ color: PINK, transparent: true, opacity: .25, depthWrite: false }));
  kidShadow.rotation.x = -Math.PI / 2; kid.add(at(kidShadow, 0, .04, 0));
  world.add(kid);

  /* ---------- Телефон бо экрани воқеии барнома ---------- */
  const phone = new THREE.Group();
  phone.add(rbox(3, 6.1, .38, .45, mats.navy, 6));
  const shot = new THREE.TextureLoader().load(root.dataset.shot || '/static/images/app/parent-home-light.webp', () => { dirty = true; });
  shot.colorSpace = THREE.SRGBColorSpace; shot.anisotropy = 8;
  const screen = new THREE.Mesh(new THREE.PlaneGeometry(2.72, 5.82), new THREE.MeshBasicMaterial({ map: shot, toneMapped: false }));
  phone.add(at(screen, 0, 0, .2));
  const phoneHolder = new THREE.Group(); phoneHolder.add(phone);
  at(phoneHolder, 1.5, -9, 6); world.add(phoneHolder);

  // Ҳалқаи вақти экран: 24 порча, ки бо scroll равшан мешаванд.
  const ring = new THREE.Group();
  const SEG = 24; const ringParts = [];
  for (let i = 0; i < SEG; i++) {
    const a = (i / SEG) * Math.PI * 2;
    const part = rbox(.5, .22, .9, .1, mats.dim, 2);
    part.position.set(Math.cos(a) * 3.3, 0, Math.sin(a) * 3.3); part.rotation.y = -a;
    ring.add(part); ringParts.push(part);
  }
  at(ring, 1.5, .2, 6); ring.scale.setScalar(0.001); world.add(ring);

  // Нишонаҳои барномаҳо ва қулф.
  const appColors = [RED, 0x3ecf8e, BLUE, 0xa970ff, AMBER, PINK];
  const apps = appColors.map((c, i) => {
    const m = rbox(1.15, 1.15, .4, .3, new THREE.MeshStandardMaterial({ color: c, roughness: .35 }));
    m.userData.base = new THREE.Color(c); m.userData.i = i; world.add(m); m.visible = false; return m;
  });
  const lock = new THREE.Group();
  lock.add(rbox(1, .8, .5, .15, mats.amber));
  const shackle = new THREE.Mesh(new THREE.TorusGeometry(.32, .09, 12, 32, Math.PI), mats.white);
  shackle.castShadow = true; lock.add(at(shackle, 0, .4, 0));
  lock.visible = false; world.add(lock);

  // Ҳубобчаҳои чат.
  const bubbles = [0, 1, 2].map((i) => {
    const g = new THREE.Group();
    g.add(rbox(1.8, 1, .45, .45, i === 1 ? mats.blue : mats.white, 4));
    for (let d = 0; d < 3; d++) g.add(at(sphere(.11, i === 1 ? mats.white : mats.blue), -.42 + d * .42, 0, .25));
    g.visible = false; world.add(g); return g;
  });

  // Гунбази сипар ва нишонаи сипар.
  const dome = new THREE.Mesh(new THREE.SphereGeometry(17, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2), mats.dome);
  dome.scale.setScalar(.001); world.add(dome);
  const shieldShape = new THREE.Shape();
  shieldShape.moveTo(0, 1.6); shieldShape.bezierCurveTo(.8, 1.25, 1.35, 1.2, 1.45, 1.15);
  shieldShape.bezierCurveTo(1.45, -.2, .9, -1.1, 0, -1.6); shieldShape.bezierCurveTo(-.9, -1.1, -1.45, -.2, -1.45, 1.15);
  shieldShape.bezierCurveTo(-1.35, 1.2, -.8, 1.25, 0, 1.6);
  const shield = new THREE.Mesh(new THREE.ExtrudeGeometry(shieldShape, { depth: .45, bevelEnabled: true, bevelSize: .14, bevelThickness: .14, bevelSegments: 6 }), mats.blue);
  shield.geometry.center(); shield.castShadow = true;
  const check = new THREE.Mesh(new THREE.TorusGeometry(.5, .14, 12, 24, Math.PI * .5), mats.white);
  const shieldGroup = new THREE.Group(); shieldGroup.add(shield);
  const tick = new THREE.Group();
  tick.add(at(rbox(.32, .9, .3, .12, mats.white), -.28, -.12, .42)); tick.children[0].rotation.z = .75;
  tick.add(at(rbox(.32, 1.5, .3, .12, mats.white), .3, .12, .42)); tick.children[1].rotation.z = -.62;
  shieldGroup.add(tick); void check;
  shieldGroup.visible = false; world.add(shieldGroup);

  /* ---------- Камера: нуқтаҳои калидӣ барои ҳар боб ---------- */
  // [P, targetX, targetY, targetZ, zoom]
  const KEYS = [
    [0, 0, 1.5, 0, .92], [1, -1, 1, 1.5, 1.12], [2, 1.2, 2.8, 5, 1.4], [3, 2.6, 3, 4.6, 1.42],
    [4, 1.2, 3.6, 5.8, 1.3], [5, 0, 2, 0, .9], [6, 0, 2, 0, .9],
  ];
  function cameraAt(P) {
    let i = 0; while (i < KEYS.length - 2 && P > KEYS[i + 1][0]) i++;
    const a = KEYS[i], b = KEYS[i + 1];
    const t = ss(a[0], b[0], P);
    return { x: lerp(a[1], b[1], t), y: lerp(a[2], b[2], t), z: lerp(a[3], b[3], t), zoom: lerp(a[4], b[4], t) };
  }

  /* ---------- Андоза ---------- */
  let W = 1, H = 1, narrow = false, dirty = true;
  function resize() {
    const r = canvas.getBoundingClientRect();
    W = Math.max(1, r.width); H = Math.max(1, r.height);
    renderer.setSize(W, H, false);
    const aspect = W / H;
    narrow = aspect < .9;
    const fh = Math.max(24, (narrow ? 26 : 34) / aspect);
    camera.left = -fh * aspect / 2; camera.right = fh * aspect / 2; camera.top = fh / 2; camera.bottom = -fh / 2;
    // Дар компютер матн дар чап аст — манзара ба рост; дар телефон матн дар боло — манзара ба поён.
    if (narrow) camera.setViewOffset(W, H, 0, -H * .2, W, H);
    else camera.setViewOffset(W, H, -W * .2, 0, W, H);
    camera.updateProjectionMatrix();
    dirty = true;
  }

  /* ---------- Scroll → пешравии филм ---------- */
  const caps = [...root.querySelectorAll('[data-ch]')];
  const dots = [...root.querySelectorAll('.st-dots i')];
  let target = 0, P = 0, chapter = -1;
  function readScroll() {
    const r = root.getBoundingClientRect();
    const span = r.height - innerHeight;
    const p = span > 0 ? Math.min(1, Math.max(0, -r.top / span)) : 0;
    target = p * 6;
  }
  function setChapter(c) {
    if (c === chapter) return; chapter = c;
    caps.forEach((el) => el.classList.toggle('is-on', +el.dataset.ch === c));
    dots.forEach((el, i) => el.classList.toggle('is-on', i <= c));
    root.dataset.chapter = c;
  }

  /* ---------- Кадр ---------- */
  const clock = new THREE.Clock();
  const R = new THREE.Vector3(1, 0, -1).normalize();   // рости экран
  const F = new THREE.Vector3(1, 0, 1).normalize();    // сӯи камера
  const v = new THREE.Vector3();
  const grey = new THREE.Color(0xb9b6c8);
  function frame(now) {
    const dt = Math.min(.05, clock.getDelta());
    const time = clock.elapsedTime;
    if (!FILM) P += (target - P) * Math.min(1, dt * 5);
    const c = Math.min(5, Math.floor(P + .35));
    setChapter(c);

    // Камера.
    const cam = cameraAt(P);
    const tgt = v.set(cam.x, cam.y, cam.z);
    camera.position.copy(tgt).addScaledVector(ISO, 60);
    camera.lookAt(tgt);
    camera.zoom = cam.zoom * (narrow ? .95 : 1);
    camera.updateProjectionMatrix();

    // 1) Фарзанд ба мактаб меравад.
    const walk = ss(.55, 1.7, P);
    const kp = route.getPointAt(walk);
    kid.position.set(kp.x, Math.abs(Math.sin(time * 6)) * .12 * (walk > 0 && walk < 1 ? 1 : .3), kp.z);
    if (walk > 0 && walk < 1) { const tg = route.getTangentAt(walk); kid.rotation.y = Math.atan2(tg.x, tg.z); }
    stones.forEach((s, i) => {
      const lit = i / (STONES - 1) <= walk;
      s.material.color.set(lit ? PINK : mats.path.color);
      s.material.emissive.set(lit ? PINK : 0x000000); s.material.emissiveIntensity = lit ? .15 : 0;
    });
    const arrived = ss(1.55, 1.85, P);
    mats.fence.opacity = arrived * (.35 + .25 * Math.sin(time * 3)) * (1 - ss(4.6, 5, P) * .6);
    fence.scale.setScalar(.6 + .4 * arrived);

    // 2) Телефон мебарояд, ҳалқаи вақти экран пур мешавад.
    const rise = ss(1.75, 2.45, P);
    phoneHolder.position.y = lerp(-9, 3.6, rise) + Math.sin(time * 1.4) * .12 * rise;
    phoneHolder.rotation.y = lerp(-1.2, .78, rise) + Math.sin(time * .7) * .05;
    phone.rotation.x = -.08;
    phoneHolder.visible = rise > 0.001;
    const ringIn = ss(2.0, 2.5, P);
    ring.scale.setScalar(Math.max(.001, ringIn));
    ring.rotation.y = time * .15;
    const lit = Math.round(SEG * .72 * ss(2.25, 2.95, P));
    ringParts.forEach((p, i) => { p.material = i < lit ? mats.amber : mats.dim; });

    // 3) Барномаҳо берун меоянд, бозӣ маҳкам мешавад.
    const out = ss(2.7, 3.2, P) * (1 - ss(3.75, 4.15, P));
    const locked = ss(3.2, 3.6, P);
    const base = phoneHolder.position;
    apps.forEach((m, i) => {
      m.visible = out > .001;
      const col = i % 2, row = Math.floor(i / 2);
      // Аз пушти телефон ба тарафи рост ҷудо мешаванд (R = рости камера, F = сӯи камера).
      const k = ss(0, 1, out * 1.2 - i * .04);
      m.position.copy(base)
        .addScaledVector(R, lerp(0, 2.9 + col * 1.65, k))
        .addScaledVector(F, lerp(-.5, 1.2, k));
      m.position.y += lerp(0, 1.65 - row * 1.65, k) + Math.sin(time * 2 + i) * .08;
      m.rotation.set(0, .785, Math.sin(time + i) * .06);
      m.scale.setScalar(Math.max(.001, k * 1.25));
      if (i === 0) m.material.color.copy(m.userData.base).lerp(grey, locked);
    });
    lock.visible = out > .001 && locked > 0.001;
    lock.position.copy(apps[0].position).addScaledVector(F, .45);
    lock.position.y += lerp(6, .15, locked);
    lock.rotation.set(0, .785, 0);
    lock.scale.setScalar(Math.max(.001, out * 1.15));

    // 4) Паёмҳо аз хона ба телефон.
    bubbles.forEach((b, i) => {
      const t = ss(3.85 + i * .18, 4.45 + i * .18, P) * (1 - ss(4.85, 5.2, P));
      b.visible = t > .001;
      const s = new THREE.Vector3(-6.5, 3.5, 7.2);
      const e = phoneHolder.position.clone().addScaledVector(R, -2.9 - (i % 2) * .5).addScaledVector(F, 1.2);
      e.y += 2 - i * 1.55;
      b.position.lerpVectors(s, e, t); b.position.y += Math.sin(t * Math.PI) * 2.5 + Math.sin(time * 2 + i) * .08;
      b.rotation.set(0, .785, 0); b.scale.setScalar(Math.max(.001, Math.min(1.45, t * 4)));
    });

    // 5) Сипар тамоми шаҳракро мепӯшонад.
    const guard = ss(4.65, 5.35, P);
    dome.scale.setScalar(Math.max(.001, guard));
    mats.dome.opacity = guard * .16;
    shieldGroup.visible = guard > .001;
    shieldGroup.position.set(0, lerp(4, 14.5, guard) + Math.sin(time * 1.5) * .25, 0);
    shieldGroup.rotation.y = .78 + Math.sin(time * .8) * .25;
    shieldGroup.scale.setScalar(Math.max(.001, guard * 1.6));

    // Байрақ меларзад.
    const pos = flag.geometry.attributes.position;
    for (let i = 0; i < pos.count; i++) {
      const x = flagBase[i * 3];
      pos.array[i * 3 + 2] = Math.sin(x * 3 + time * 4) * .12 * (x + .8);
    }
    pos.needsUpdate = true;

    if (DEBUG) root.dataset.p = P.toFixed(2);
    renderer.render(scene, camera);
    if (!root.classList.contains('st-ready')) root.classList.add('st-ready');
    dirty = false;
    if (running) raf = requestAnimationFrame(frame);
  }

  /* ---------- Танҳо вақте ки дида мешавад, кашида мешавад ---------- */
  let running = false, raf = 0;
  const run = (on) => {
    if (on === running) return; running = on;
    if (on) { clock.getDelta(); raf = requestAnimationFrame(frame); } else cancelAnimationFrame(raf);
  };
  new IntersectionObserver((e) => run(e[0].isIntersecting)).observe(root);
  addEventListener('scroll', readScroll, { passive: true });
  addEventListener('resize', () => { resize(); readScroll(); });
  new MutationObserver(applyTheme).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
  applyTheme(); resize(); readScroll(); P = target;

  // Режими «филм» барои сабти видео: window.__story(P) як кадрро мекашад.
  if (FILM) {
    run(false);
    document.documentElement.classList.add('st-film');
    if (params.has('clean')) document.documentElement.classList.add('st-film-clean');
    window.__story = (p, t) => { P = p; clock.elapsedTime = t || 0; clock.getDelta(); running = false; frame(); return true; };
    window.__storyReady = true;
  }
}
