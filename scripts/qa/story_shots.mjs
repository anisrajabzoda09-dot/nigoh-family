// Файл: скриншотҳои саҳифаи асосии «филм» дар нуқтаҳои гуногуни scroll (бо WebGL дар Chrome headless).
//
// Истифода: node scripts/qa/story_shots.mjs http://127.0.0.1:8080/ /tmp/out 1440 900 light 0,0.1,0.25,0.4,0.55,0.7,0.85,1
// Рақамҳо — ҳиссаи scroll-и бахши .st (0..1); "map", "gallery", "video", "end" — scroll ба он бахш.
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync } from 'node:fs';

const [URL, OUT, W = '1440', H = '900', THEME = 'light', STOPS = '0,0.5,1'] = process.argv.slice(2);
mkdirSync(OUT, { recursive: true });
const PORT = 9400 + (process.pid % 200);
const chrome = spawn('google-chrome', ['--headless=new', '--no-sandbox', '--hide-scrollbars', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', `--remote-debugging-port=${PORT}`,
  `--user-data-dir=/tmp/storyqa_${process.pid}`, 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let ws_url;
for (let i = 0; i < 60 && !ws_url; i++) {
  try { ws_url = (await (await fetch(`http://127.0.0.1:${PORT}/json`)).json()).find((t) => t.type === 'page')?.webSocketDebuggerUrl; } catch {}
  await sleep(200);
}
const ws = new WebSocket(ws_url);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0; const pending = new Map(); const errs = [];
ws.addEventListener('message', (m) => {
  const x = JSON.parse(m.data);
  if (x.id && pending.has(x.id)) { pending.get(x.id)(x); pending.delete(x.id); return; }
  if (x.method === 'Runtime.exceptionThrown') errs.push(x.params.exceptionDetails.exception?.description?.split('\n')[0] || x.params.exceptionDetails.text);
  if (x.method === 'Log.entryAdded' && x.params.entry.level === 'error') errs.push('LOG ' + x.params.entry.text + ' ' + (x.params.entry.url || ''));
  if (x.method === 'Runtime.consoleAPICalled' && x.params.type === 'error') errs.push('CONSOLE ' + x.params.args.map((a) => a.value || a.description).join(' '));
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const evaluate = async (expr) => (await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;

await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable');
await send('Emulation.setDeviceMetricsOverride', { width: +W, height: +H, deviceScaleFactor: 1, mobile: +W < 600 });
await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: THEME }] });
await send('Page.addScriptToEvaluateOnNewDocument', { source: `try{localStorage.setItem('theme','${THEME}');sessionStorage.setItem('nx-intro','1')}catch(e){}` });
await send('Page.navigate', { url: URL });
await sleep(+(process.env.WAIT||4000));
console.log('ready:', await evaluate(`document.querySelector('.st')?.className`));
if (process.env.EVAL) console.log('eval:', JSON.stringify(await evaluate(process.env.EVAL)));

for (const stop of STOPS.split(',')) {
  const sel = { map: '.mp', gallery: '.gl', video: '.vd', end: '.family-final' }[stop];
  if (sel) {
    await evaluate(`(()=>{const e=document.querySelector('${sel}');scrollTo(0, e.getBoundingClientRect().top+scrollY + (${'gallery' === stop} ? e.offsetHeight*0.45 : 0))})()`);
  } else {
    await evaluate(`(()=>{const e=document.querySelector('.st');scrollTo(0,(e.offsetTop)+(e.offsetHeight-innerHeight)*${+stop})})()`);
  }
  await sleep(1800);
  const shot = await send('Page.captureScreenshot', { format: 'jpeg', quality: 82 });
  const name = `${OUT}/story_${W}_${THEME}_${stop}.jpg`;
  writeFileSync(name, Buffer.from(shot.result.data, 'base64'));
  const ox = await evaluate('document.documentElement.scrollWidth - innerWidth');
  console.log('shot', name, 'overflowX=' + ox);
}
console.log('errors:', errs.length ? errs.join('\n') : 'none');
ws.close(); chrome.kill();
process.exit(0);
