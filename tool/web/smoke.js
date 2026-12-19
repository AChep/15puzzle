import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { resolve, sep } from 'node:path';
import { chromium } from 'playwright-core';

// Intercept every request so the release must boot entirely from its Pages
// bundle. No server, live site, external link or system clipboard is involved.
const site = new URL('https://example.test/15puzzle/');
const project = resolve(import.meta.dirname, '../..');
const bundle = resolve(project, 'build/web');
const read = file => readFileSync(file, 'utf8');
const version = JSON.parse(read(resolve(bundle, 'version.json')));
const expected = read(resolve(project, 'pubspec.yaml')).match(/^version:\s*(\S+)/m)[1];
assert.equal(version.version + '+' + version.build_number, expected);
const files = new Set();
const failures = [];
const browser = await chromium.launch({
  ...(process.env.CHROME_EXECUTABLE
    ? { executablePath: process.env.CHROME_EXECUTABLE }
    : { channel: 'chrome' }),
  args: ['--disable-background-networking', '--enable-unsafe-swiftshader'],
});

async function load(preferences = {}) {
  const localStorage = Object.entries(preferences).map(([key, value]) => ({
    name: 'flutter.' + key, value: JSON.stringify(value),
  }));
  const context = await browser.newContext({
    reducedMotion: 'reduce', serviceWorkers: 'block',
    storageState: { cookies: [], origins: [{ origin: site.origin, localStorage }] },
  });
  context.setDefaultTimeout(15000);
  await context.route('**/*', async route => {
    const url = new URL(route.request().url());
    if (url.href.startsWith(site.href)) {
      const name = decodeURIComponent(url.pathname.slice(site.pathname.length)) || 'index.html';
      const path = resolve(bundle, name);
      if (path.startsWith(bundle + sep)) {
        files.add(name);
        return route.fulfill({ path });
      }
    }
    failures.push(url.href);
    return route.abort();
  });
  await context.addInitScript(() => {
    window.opened = [];
    window.open = url => window.opened.push(String(url));
    Object.defineProperties(navigator, {
      canShare: { value: () => false },
      share: { value: undefined },
      clipboard: { value: { writeText: async value => { window.copied = value; } } },
    });
  });
  const page = await context.newPage();
  page.on('pageerror', error => failures.push(error.message));
  page.on('console', message => {
    if (message.type() === 'error') failures.push(message.text());
  });
  await page.goto(site.href);
  await enableSemantics(page);
  return page;
}

async function enableSemantics(page) {
  await page.locator('flt-semantics-placeholder').first().evaluate(el => el.click());
  await button(page, 'Settings').waitFor();
  await page.waitForFunction(() => localStorage.getItem('fifteen.migrated.v1') === 'true');
}

function button(page, name) {
  return page.getByRole('button', { name, exact: true });
}

async function expectBoard(page, tiles) {
  await page.waitForFunction(expected => {
    const raw = localStorage.getItem('fifteen.save.v1');
    return raw && JSON.stringify(JSON.parse(JSON.parse(raw)).tiles) === JSON.stringify(expected);
  }, tiles);
  return page.evaluate(() => JSON.parse(JSON.parse(localStorage.getItem('fifteen.save.v1'))));
}

const solved = Array.from({ length: 16 }, (_, i) => (i + 1) % 16);
try {
  const fresh = await load();
  await expectBoard(fresh, solved);
  for (const weight of ['regular', 'bold']) {
    assert(files.has('assets/fonts/ManRope/manrope-' + weight + '.ttf'));
  }
  const swapped = [...solved.slice(0, 14), 0, 15];
  await button(fresh, 'Tile 15, row 4, column 3, in place').click();
  await expectBoard(fresh, swapped);
  await fresh.reload();
  await enableSemantics(fresh);
  await button(fresh, 'Tile 15, row 4, column 4').waitFor();
  await fresh.keyboard.press('ArrowLeft');
  await expectBoard(fresh, solved);
  await button(fresh, 'Settings').click();
  await button(fresh, 'Info').click();
  const label = 'Game of Fifteen v' + version.version + '-' + version.build_number;
  await fresh.getByText(label).or(fresh.locator('[aria-label*="' + label + '"]')).first().waitFor();
  assert(files.has('version.json'));
  await button(fresh, 'Join development').click();
  await fresh.waitForFunction(() => window.opened.length === 1);
  assert.deepEqual(await fresh.evaluate(() => window.opened), ['https://github.com/AChep/15puzzle']);
  await fresh.context().close();

  const fixtures = JSON.parse(read(resolve(project, 'test/fixtures/v2.json')));
  const { preferences } = fixtures.find(f => f.size === 4 && f.timed);
  const old = await load(preferences);
  const board = [...solved.slice(0, 12), 0, 13, 14, 15];
  const migrated = await expectBoard(old, board);
  assert.equal(migrated.startedAt, 1650000000000);
  assert.equal(migrated.steps, 7);
  assert.equal(migrated.dark, true);
  assert.equal(migrated.speedRun, true);
  const original = await old.evaluate(() => Object.fromEntries(Object.entries(localStorage)
    .filter(([key]) => key.startsWith('flutter.'))
    .map(([key, value]) => [key.slice(8), JSON.parse(value)])));
  assert.deepEqual(original, preferences);
  for (let i = 12; i < 15; i++) {
    [board[i], board[i + 1]] = [board[i + 1], board[i]];
    await old.keyboard.press('ArrowLeft');
    await expectBoard(old, board);
  }
  await button(old, 'Share').click();
  await button(old, 'Copy').click();
  await old.waitForFunction(() => typeof window.copied === 'string');
  const result = await old.evaluate(() => ({ copied: window.copied, opened: window.opened }));
  assert.match(result.copied, /^I solved the 4×4 puzzle in [\d:.]+ with 10 steps!/);
  assert.deepEqual(result.opened, []);
  assert.deepEqual(failures, []);
  console.log('Web release passed cold start, reload, migration, keyboard, victory and copy checks.');
} finally {
  await browser.close();
}
