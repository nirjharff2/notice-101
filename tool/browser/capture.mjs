import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { chromium } from 'playwright';

const project = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const build = path.resolve(project, process.env.APP_BUILD ?? 'build/demo');
const shots = path.join(project, 'docs/screenshots');
const demo = path.join(project, 'docs/demo');
const reports = path.join(project, 'docs/verification');
for (const directory of [shots, demo, reports]) fs.mkdirSync(directory, { recursive: true });
assert(fs.existsSync(path.join(build, 'index.html')), 'Build the demo web app first.');
const mime = { '.html': 'text/html', '.js': 'application/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.ttf': 'font/ttf', '.otf': 'font/otf', '.png': 'image/png', '.svg': 'image/svg+xml' };
const server = http.createServer((request, response) => {
  let file = path.resolve(build, `.${decodeURIComponent(request.url.split('?')[0])}`);
  if (file !== build && !file.startsWith(`${build}${path.sep}`)) {
    response.writeHead(403).end();
    return;
  }
  if (fs.existsSync(file) && fs.statSync(file).isDirectory()) file = path.join(file, 'index.html');
  if (!fs.existsSync(file)) {
    response.writeHead(404).end();
    return;
  }
  response.setHeader('Content-Type', mime[path.extname(file)] ?? 'application/octet-stream');
  response.setHeader('Cache-Control', 'no-store');
  fs.createReadStream(file).pipe(response);
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
const origin = `http://127.0.0.1:${server.address().port}`;
const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : {}) });
const viewport = { width: 390, height: 844 };
const errors = [];
const externalRequests = new Set();
const checks = [];
const pass = (name, detail) => {
  checks.push({ name, passed: true, detail });
  console.log(`PASS ${name}${detail ? `: ${detail}` : ''}`);
};
const pause = milliseconds => new Promise(resolve => setTimeout(resolve, milliseconds));

async function newPhone() {
  const context = await browser.newContext({ viewport, deviceScaleFactor: 2, isMobile: true, hasTouch: true, locale: 'en-US', colorScheme: 'light' });
  const page = await context.newPage();
  page.setDefaultTimeout(15000);
  page.on('pageerror', error => errors.push(error.message));
  page.on('request', request => {
    if (!request.url().startsWith(origin) && !request.url().startsWith('data:') && !request.url().startsWith('blob:')) externalRequests.add(request.url());
  });
  await page.goto(origin);
  await semantics(page);
  return { context, page };
}
async function semantics(page) {
  const placeholder = page.locator('flt-semantics-placeholder');
  await placeholder.waitFor({ state: 'attached' });
  // Flutter exposes this official accessibility opt-in as a one-pixel control.
  await placeholder.evaluate(element => element.click());
}
async function textVisible(page, text) {
  await page.waitForFunction(value => document.body.innerText.includes(value) || [...document.querySelectorAll('[aria-label]')].some(element => element.getAttribute('aria-label')?.includes(value)), text);
}
async function top(page) {
  await page.mouse.wheel(0, -4000);
  await pause(250);
}
async function shot(page, name) {
  await page.mouse.move(389, 843);
  await pause(650);
  await page.screenshot({ path: path.join(shots, `${name}.png`) });
}
const button = (page, name) => page.getByRole('button', { name, exact: typeof name === 'string' });
async function tap(page, name) {
  await button(page, name).tap();
  // Wait for Flutter's canvas and semantics to agree after a layout change.
  await pause(300);
}
async function controls(page) {
  await top(page);
  await tap(page, 'Demo controls');
  await button(page, 'Done').waitFor();
}
async function setSwitch(page, name, checked) {
  const control = page.getByRole('switch', { name: new RegExp(`^${name}`) });
  if ((await control.getAttribute('aria-checked')) !== String(checked)) {
    await control.tap();
    await pause(300);
  }
  // Flutter publishes the updated semantics on its next frame.
  await page.waitForFunction(({ name, checked }) => [...document.querySelectorAll('[role="switch"]')].find(element => element.getAttribute('aria-label')?.startsWith(name))?.getAttribute('aria-checked') === String(checked), { name, checked });
}
async function flags(page) {
  return page.evaluate(() => {
    const value = JSON.parse(localStorage.getItem('flutter.notice_101.read_flags.v1') ?? 'null');
    return typeof value === 'string' ? JSON.parse(value) : value;
  });
}
async function persisted(page, id, value) {
  await page.waitForFunction(({ id, value }) => {
    const stored = JSON.parse(localStorage.getItem('flutter.notice_101.read_flags.v1') ?? 'null');
    const state = typeof stored === 'string' ? JSON.parse(stored) : stored;
    return state?.[id] === value;
  }, { id, value });
}
async function refreshFromControls(page) {
  await controls(page);
  await tap(page, 'Apply and refresh');
}

async function captureStates() {
  const { context, page } = await newPhone();
  await textVisible(page, 'Loading notices. Please wait.');
  await shot(page, '01-loading');
  await button(page, /^Class rescheduled/).waitFor();
  await shot(page, '02-notices');
  pass('loading and list', 'Five-second behavior is also asserted at 4.9 seconds in widget tests.');

  await tap(page, /^Class rescheduled/);
  await persisted(page, 'n_001', true);
  await textVisible(page, "Tomorrow's Math class moves from 4 PM to 5 PM.");
  await shot(page, '03-expanded');
  pass('inline open and successful save');

  await page.reload();
  await semantics(page);
  await button(page, /^Class rescheduled.*Read\./).waitFor();
  assert.equal((await flags(page)).n_001, true);
  pass('read status survives browser app restart');

  await controls(page);
  await setSwitch(page, 'Fail the next save', true);
  await tap(page, 'Done');
  await tap(page, 'Exams');
  await tap(page, /^Exam reminder/);
  await textVisible(page, "Couldn't mark as read. Your notice is still unread.");
  assert.notEqual((await flags(page)).n_003, true);
  await top(page);
  await shot(page, '04-save-rollback');
  await tap(page, 'Retry');
  await persisted(page, 'n_003', true);
  pass('save failure rolls back and Retry succeeds');

  await context.setOffline(true);
  assert.equal(await page.evaluate(() => navigator.onLine), false);
  await refreshFromControls(page);
  await textVisible(page, "Let's try that again");
  await top(page);
  await shot(page, '05-load-error');
  await context.setOffline(false);
  await tap(page, 'Retry');
  await button(page, /^Exam reminder/).waitFor();
  pass('actual browser offline and reconnect recovery', 'Network emulation changed navigator.onLine; the debug offline switch was not used.');

  await controls(page);
  await setSwitch(page, 'Empty notice board', true);
  await tap(page, 'Apply and refresh');
  await textVisible(page, 'A little quiet, for now');
  await shot(page, '06-empty');
  await controls(page);
  await setSwitch(page, 'Empty notice board', false);
  await tap(page, 'Apply and refresh');
  await button(page, /^Exam reminder/).waitFor();
  pass('empty API response and recovery');

  await tap(page, 'Mark all read');
  await page.waitForFunction(() => {
    const raw = JSON.parse(localStorage.getItem('flutter.notice_101.read_flags.v1') ?? 'null');
    const data = typeof raw === 'string' ? JSON.parse(raw) : raw;
    return data && Object.keys(data).length === 12 && Object.values(data).every(value => value === true);
  });
  await tap(page, /^Unread/);
  await textVisible(page, "You're all caught up");
  await shot(page, '07-caught-up');
  pass('global bulk read and caught-up state');

  await tap(page, 'All notices');
  await tap(page, 'Everything');
  await top(page);
  await tap(page, 'বাংলায় দেখুন');
  await textVisible(page, 'নোটিশ বোর্ড');
  await shot(page, '08-bangla');
  await tap(page, /^View in English/);
  await tap(page, 'Switch to dark mode');
  await shot(page, '09-dark');
  await tap(page, 'বাংলায় দেখুন');
  await shot(page, '10-bangla-dark');
  pass('English, Bangla, light and dark rendering');
  await page.reload();
  await semantics(page);
  await textVisible(page, '০টি অপঠিত নোটিশ');
  assert(Object.values(await flags(page)).every(value => value === true));
  pass('bulk read, language and theme survive browser restart');
  await context.close();
}

async function recordJourney() {
  const { context, page } = await newPhone();
  await textVisible(page, 'Loading notices. Please wait.');
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'notice101-recording-'));
  const cdp = await context.newCDPSession(page);
  const frames = [];
  const initial = path.join(directory, '000000.jpg');
  await page.screenshot({ path: initial, type: 'jpeg', quality: 90 });
  const started = performance.now();
  frames.push({ file: initial, time: 0 });
  cdp.on('Page.screencastFrame', event => {
    const elapsed = (performance.now() - started) / 1000;
    if (elapsed < 30) {
      const file = path.join(directory, `${String(frames.length).padStart(6, '0')}.jpg`);
      fs.writeFileSync(file, Buffer.from(event.data, 'base64'));
      frames.push({ file, time: elapsed });
    }
    cdp.send('Page.screencastFrameAck', { sessionId: event.sessionId }).catch(() => {});
  });
  await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 90, maxWidth: 780, maxHeight: 1688, everyNthFrame: 1 });
  const at = async seconds => pause(Math.max(0, started + seconds * 1000 - performance.now()));
  await button(page, /^Class rescheduled/).waitFor();
  await at(5.5);
  await tap(page, /^Class rescheduled/);
  await persisted(page, 'n_001', true);
  await at(8);
  await controls(page);
  await setSwitch(page, 'Fail the next save', true);
  await at(10);
  await tap(page, 'Done');
  await tap(page, 'Close notice');
  await tap(page, 'Exams');
  await tap(page, /^Exam reminder/);
  await textVisible(page, "Couldn't mark as read. Your notice is still unread.");
  await at(14);
  await tap(page, 'Retry');
  await persisted(page, 'n_003', true);
  await at(17);
  await top(page);
  await tap(page, /^Unread/);
  await at(20);
  await tap(page, 'Mark all read');
  await textVisible(page, "You're all caught up");
  await at(25);
  await tap(page, 'Switch to dark mode');
  await at(30);
  await cdp.send('Page.stopScreencast');
  await cdp.detach();
  await context.close();
  let list = '';
  for (let i = 0; i < frames.length; i++) {
    const end = i + 1 < frames.length ? frames[i + 1].time : 30;
    list += `file '${frames[i].file}'\nduration ${Math.max(0.001, end - frames[i].time).toFixed(6)}\n`;
  }
  list += `file '${frames.at(-1).file}'\n`;
  const concat = path.join(directory, 'frames.txt');
  fs.writeFileSync(concat, list);
  const result = spawnSync(process.env.FFMPEG_BIN ?? 'ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', concat, '-vf', 'scale=780:1688:flags=lanczos,fps=30,format=yuv420p', '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-t', '30', '-movflags', '+faststart', path.join(demo, 'notice101-30s.mp4')], { encoding: 'utf8' });
  assert.equal(result.status, 0, result.stderr || 'FFmpeg failed');
  fs.rmSync(directory, { recursive: true, force: true });
  pass('30-second real-time browser recording', `${frames.length} captured frames, encoded as a 30 fps MP4.`);
}

try {
  await captureStates();
  await recordJourney();
  assert.deepEqual(errors, [], `Unexpected browser runtime errors: ${errors.join('; ')}`);
  assert.deepEqual([...externalRequests], [], 'The app should load all assets locally and never contact an external API.');
  pass('no JavaScript runtime errors or external app requests');
  const report = { verifiedAt: new Date().toISOString(), browser: browser.version(), viewport, deviceScaleFactor: 2, platform: 'Flutter web, mobile browser viewport emulation; no native-device claim', checks, screenshotCount: 10, recording: 'docs/demo/notice101-30s.mp4' };
  fs.writeFileSync(path.join(reports, 'browser.json'), `${JSON.stringify(report, null, 2)}\n`);
} catch (error) {
  const page = browser.contexts().flatMap(context => context.pages()).at(-1);
  if (page) {
    const debug = path.join(project, 'build/reports');
    fs.mkdirSync(debug, { recursive: true });
    await page.screenshot({ path: path.join(debug, 'capture-failure.png') }).catch(() => {});
    fs.writeFileSync(path.join(debug, 'capture-failure.html'), await page.content());
  }
  throw error;
} finally {
  await browser.close();
  server.close();
}
