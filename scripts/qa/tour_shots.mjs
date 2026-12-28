// Файл: суратҳои пай дар пайи «сайри барнома» дар телефони сарлавҳаи саҳифаи асосӣ.
//
// Истифода: node scripts/qa/tour_shots.mjs http://127.0.0.1:8080/ /tmp/out [light|dark] [сония] [қадам_мс] [бар]
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync } from 'node:fs';

const [URL, OUT, THEME = 'light', SECONDS = '44', STEP = '1600', WIDTH = '1440'] = process.argv.slice(2);
mkdirSync(OUT, { recursive: true });
const PORT = 9800 + (process.pid % 150);
const chrome = spawn('google-chrome', ['--headless=new', '--no-sandbox', '--hide-scrollbars', `--remote-debugging-port=${PORT}`,
  `--user-data-dir=/tmp/tourqa_${process.pid}`, 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let wsUrl;
for (let i = 0; i < 60 && !wsUrl; i++) {
  try { wsUrl = (await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find((t) => t.type === 'page')?.webSocketDebuggerUrl; } catch {}
  await sleep(200);
}
const ws = new WebSocket(wsUrl);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const pending = new Map(); const errs = [];
ws.addEventListener('message', (m) => {
  const x = JSON.parse(m.data);
  if (x.id && pending.has(x.id)) { pending.get(x.id)(x); pending.delete(x.id); return; }
  if (x.method === 'Runtime.exceptionThrown') errs.push(x.params.exceptionDetails.exception?.description?.split('\n')[0]);
  if (x.method === 'Log.entryAdded' && x.params.entry.level === 'error') errs.push('LOG ' + x.params.entry.text);
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const evaluate = async (e) => (await send('Runtime.evaluate', { expression: e, returnByValue: true })).result?.result?.value;
await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable');
const W = +WIDTH, H = W < 600 ? 844 : 900;
await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 2, mobile: W < 600 });
await send('Page.addScriptToEvaluateOnNewDocument', { source: `try{localStorage.setItem('nigoh-theme','${THEME}');sessionStorage.setItem('nx-intro','1')}catch(e){}` });
await send('Page.navigate', { url: URL });
await sleep(+(process.env.WAIT || 2500));
const box = await evaluate(`(()=>{const d=document.querySelector('.device');d.scrollIntoView({block:'center'});const r=d.getBoundingClientRect();return {x:r.left-20,y:r.top-20,w:r.width+40,h:r.height+120}})()`);
await sleep(300);
if (process.env.EVAL) console.log('eval:', JSON.stringify(await evaluate(process.env.EVAL)));
const n = Math.floor(+SECONDS * 1000 / +STEP);
for (let i = 0; i < n; i++) {
  const r = await send('Page.captureScreenshot', { format: 'jpeg', quality: 80, clip: { x: box.x, y: box.y, width: box.w, height: box.h, scale: 1 } });
  writeFileSync(`${OUT}/t${String(i).padStart(2, '0')}.jpg`, Buffer.from(r.result.data, 'base64'));
  await sleep(+STEP);
}
console.log('frames', n, 'errors:', errs.length ? errs.join(' | ') : 'none');
ws.close(); chrome.kill(); process.exit(0);
