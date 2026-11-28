// Renders design/icon.svg to a 1024 px PNG with headless Edge (Windows), then strip alpha:
//   node design/render-icon.mjs design/icon.svg <out.png> 1024
//   ffmpeg -i <out.png> -pix_fmt rgb24 iOSApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png
// and copy the result to WatchApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png.
import { spawn } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import path from 'node:path';

const [svgPath, outPath, sizeArg] = process.argv.slice(2);
const size = Number(sizeArg || 1024);
const dir = path.dirname(outPath);
const html = path.join(dir, 'page.html');
const svg = readFileSync(svgPath, 'utf8');
writeFileSync(html, `<!doctype html><html><head><style>html,body{margin:0;padding:0;background:#0B0E0C;overflow:hidden}svg{display:block;width:${size}px;height:${size}px}</style></head><body>${svg}</body></html>`);
const profile = path.join(dir, 'profile');
mkdirSync(profile, { recursive: true });
const port = 9333;
const edge = spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', [
  '--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, '--hide-scrollbars', '--no-first-run', 'about:blank'
], { stdio: 'ignore' });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let targets;
for (let i = 0; i < 50; i++) {
  try { targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json(); if (targets.some(t => t.type === 'page')) break; } catch {}
  await sleep(200);
}
const page = targets.find(t => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r));
let id = 0;
const pending = new Map();
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); } });
const send = (method, params = {}) => new Promise((r) => { const n = ++id; pending.set(n, r); ws.send(JSON.stringify({ id: n, method, params })); });
await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride', { width: size, height: size, deviceScaleFactor: 1, mobile: false });
await send('Page.navigate', { url: pathToFileURL(html).href });
await sleep(1500);
const shot = await send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: size, height: size, scale: 1 } });
writeFileSync(outPath, Buffer.from(shot.result.data, 'base64'));
ws.close();
edge.kill();
console.log('wrote', outPath);
