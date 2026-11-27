// Файл: сабти видеои «NIGOH дар 20 сония» аз манзараи 3D-и саҳифаи асосӣ (режими ?film).
// Ҳар кадр бо window.__story(P, t) кашида ва бо CDP сурат гирифта мешавад, баъд ffmpeg mp4 месозад.
//
// Истифода: node scripts/qa/story_film.mjs http://127.0.0.1:8080 tg app/static/video/nigoh-story-tg.mp4 [poster.webp] [town.webp]
import { spawn, execFileSync } from 'node:child_process';
import { writeFileSync, mkdirSync, rmSync } from 'node:fs';

const [BASE, LANG, OUT, POSTER, TOWN] = process.argv.slice(2);
const W = 1280, H = 720, FPS = 25, SECONDS = 20;
const prefix = LANG === 'tg' ? '' : `/${LANG}`;
const tmp = `/tmp/storyfilm_${process.pid}`;
mkdirSync(tmp, { recursive: true });
const PORT = 9600 + (process.pid % 200);
const chrome = spawn('google-chrome', ['--headless=new', '--no-sandbox', '--hide-scrollbars', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', `--remote-debugging-port=${PORT}`,
  `--user-data-dir=${tmp}/prof`, 'about:blank'], { stdio: 'ignore' });
const toWebp = (src, dst, q) => execFileSync('python3', ['-c',
  'import sys; from PIL import Image; Image.open(sys.argv[1]).convert("RGB").save(sys.argv[2], "WEBP", quality=int(sys.argv[3]), method=6)',
  src, dst, String(q)]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let wsUrl;
for (let i = 0; i < 60 && !wsUrl; i++) {
  try { wsUrl = (await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find((t) => t.type === 'page')?.webSocketDebuggerUrl; } catch {}
  await sleep(200);
}
const ws = new WebSocket(wsUrl);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const pending = new Map();
ws.addEventListener('message', (m) => { const x = JSON.parse(m.data); if (x.id && pending.has(x.id)) { pending.get(x.id)(x); pending.delete(x.id); } });
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const evaluate = async (expr) => (await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;
const shot = async (file, format = 'png') => {
  const r = await send('Page.captureScreenshot', { format, quality: format === 'png' ? undefined : 90 });
  writeFileSync(file, Buffer.from(r.result.data, 'base64'));
};
const open = async (query) => {
  await send('Page.navigate', { url: `${BASE}${prefix}/?${query}` });
  for (let i = 0; i < 80; i++) { if (await evaluate('!!window.__storyReady')) break; await sleep(250); }
  await sleep(1500); // текстураи экрани телефон ва ҳуруф бор шаванд
};

await send('Page.enable'); await send('Runtime.enable');
await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
await send('Page.addScriptToEvaluateOnNewDocument', { source: "try{localStorage.setItem('theme','light');sessionStorage.setItem('nx-intro','1')}catch(e){}" });

// Акси пешакии манзара (бе матн) барои ҳолати то бор шудани WebGL.
if (TOWN) {
  await send('Emulation.setDeviceMetricsOverride', { width: 1600, height: 1000, deviceScaleFactor: 1, mobile: false });
  await open('film&clean');
  await evaluate('window.__story(0, 1)');
  await sleep(300);
  await shot(`${tmp}/town.png`);
  toWebp(`${tmp}/town.png`, TOWN, 80);
  console.log('town ->', TOWN);
  await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
}

await open('film');
const total = FPS * SECONDS;
for (let f = 0; f < total; f++) {
  const t = f / FPS;
  // 1 сония истгоҳ дар аввал ва 1.5 сония дар охир, дар мобайн ҳар боб ~3.5 сония.
  const P = Math.min(6, Math.max(0, (t - 1) / (SECONDS - 2.5) * 5.6));
  await evaluate(`window.__story(${P.toFixed(4)}, ${t.toFixed(3)})`);
  if (f % 6 === 0) await sleep(40); // гузариши CSS-и матн
  await shot(`${tmp}/f${String(f).padStart(4, '0')}.jpg`, 'jpeg');
  if (f % 100 === 0) console.log('frame', f, '/', total);
}
if (POSTER) {
  await evaluate('window.__story(5.3, 3)'); await sleep(900);
  await shot(`${tmp}/poster.png`);
  toWebp(`${tmp}/poster.png`, POSTER, 78);
  console.log('poster ->', POSTER);
}
ws.close(); chrome.kill();

execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', `${tmp}/f%04d.jpg`,
  '-c:v', 'libx264', '-preset', 'slow', '-crf', '26', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-an', OUT]);
console.log('video ->', OUT);
rmSync(tmp, { recursive: true, force: true });
process.exit(0);
