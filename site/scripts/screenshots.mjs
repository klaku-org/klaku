// Takes the screenshots in src/img/ again, from the apps' web builds: the
// desktop in a browser, and Files at a phone's size, each in light and dark,
// at twice the size they are shown. Run with `npm run screenshots` in the
// flake's shell, which has Flutter and the browser.
import { spawnSync } from "node:child_process";
import { createReadStream } from "node:fs";
import { mkdtemp, rm, stat, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { extname, join, normalize, resolve } from "node:path";
import { chromium } from "playwright-core";

const site = resolve(import.meta.dirname, "..");
const root = resolve(site, "..");
const out = join(site, "src", "img");

// An app's web build, from an empty folder: a build over an old one can
// leave files out.
function build(app, dir) {
  const run = spawnSync(
    "flutter",
    ["build", "web", "--release", "--no-web-resources-cdn", "--pwa-strategy=none", "-t", "lib/main_web.dart", "-o", dir],
    { cwd: join(root, "apps", app), stdio: "inherit" },
  );
  if (run.status !== 0) throw new Error(`flutter build web failed in apps/${app}`);
}

const types = {
  ".html": "text/html",
  ".js": "text/javascript",
  ".mjs": "text/javascript",
  ".json": "application/json",
  ".wasm": "application/wasm",
  ".css": "text/css",
  ".png": "image/png",
  ".ttf": "font/ttf",
  ".otf": "font/otf",
};

// Serves a folder on a free port of this machine.
function serve(dir) {
  const server = createServer(async (request, response) => {
    let file = join(dir, normalize(decodeURIComponent(new URL(request.url, "http://localhost").pathname)));
    try {
      if ((await stat(file)).isDirectory()) file = join(file, "index.html");
      await stat(file);
    } catch {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, { "content-type": types[extname(file)] ?? "application/octet-stream" });
    createReadStream(file).pipe(response);
  });
  return new Promise((ready) =>
    server.listen(0, "127.0.0.1", () => ready({ server, url: `http://127.0.0.1:${server.address().port}/` })),
  );
}

// Flutter draws on a canvas. Its accessibility tree, turned on here, names
// what there is to press, as a screen reader finds it, so a scene presses
// by name and not by where things happen to be.
async function open(page, url) {
  await page.goto(url);
  await page.waitForSelector("flt-semantics-placeholder", { state: "attached" });
  await page.evaluate(() => document.querySelector("flt-semantics-placeholder").click());
}

async function find(page, role, name) {
  const node = page.getByRole(role, { name, exact: true }).first();
  await node.waitFor();
  return node.boundingBox();
}

const middle = (box) => ({ x: box.x + box.width / 2, y: box.y + box.height / 2 });

// The desktop: Files, and the Calculator moved aside by its bar, having
// worked out a sum.
async function desktop(browser, url, colorScheme) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 810 }, deviceScaleFactor: 2, colorScheme });
  const page = await context.newPage();
  await open(page, url);
  // The Calculator opens over Files. Its bar, left of its first button, is
  // what moves it.
  const copy = await find(page, "button", "Copy answer");
  const start = { x: copy.x - 150, y: copy.y + copy.height / 2 };
  await page.mouse.move(start.x, start.y);
  await page.mouse.down();
  for (let step = 1; step <= 20; step++) {
    await page.mouse.move(start.x + step * 45, start.y + step * 3);
    await page.waitForTimeout(16);
  }
  await page.mouse.up();
  await page.waitForTimeout(300);
  for (const key of ["1", "2", "8", "4", "Divide", "3", "Equals"]) {
    const { x, y } = middle(await find(page, "button", key));
    await page.mouse.click(x, y);
    await page.waitForTimeout(100);
  }
  // The pointer over the empty desk, so nothing shows as hovered.
  await page.mouse.move(700, 720);
  await page.waitForTimeout(600);
  const shot = await page.screenshot();
  await context.close();
  return shot;
}

// Files on a phone, a folder shown as tiles.
async function phone(browser, url, colorScheme) {
  const context = await browser.newContext({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2,
    isMobile: true,
    hasTouch: true,
    colorScheme,
  });
  const page = await context.newPage();
  await open(page, url);
  for (const [role, name] of [["button", "View"], ["checkbox", "Tiles"]]) {
    const { x, y } = middle(await find(page, role, name));
    await page.touchscreen.tap(x, y);
  }
  await page.getByRole("checkbox", { name: "Tiles", exact: true }).waitFor({ state: "detached" });
  await page.waitForTimeout(600);
  const shot = await page.screenshot();
  await context.close();
  return shot;
}

// A PNG as WebP, encoded by the browser, so nothing else is needed for it.
async function webp(browser, png) {
  const page = await browser.newPage();
  const url = await page.evaluate(async (base64) => {
    const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${base64}`)).blob());
    const canvas = new OffscreenCanvas(bitmap.width, bitmap.height);
    canvas.getContext("2d").drawImage(bitmap, 0, 0);
    const blob = await canvas.convertToBlob({ type: "image/webp", quality: 0.86 });
    return new Promise((done) => {
      const reader = new FileReader();
      reader.onload = () => done(reader.result);
      reader.readAsDataURL(blob);
    });
  }, png.toString("base64"));
  await page.close();
  if (!url.startsWith("data:image/webp;base64,")) throw new Error("the browser did not encode WebP");
  return Buffer.from(url.slice(url.indexOf(",") + 1), "base64");
}

const work = await mkdtemp(join(tmpdir(), "klaku-screenshots-"));
try {
  build("desktop", join(work, "desktop"));
  build("files", join(work, "files"));
  const desk = await serve(join(work, "desktop"));
  const files = await serve(join(work, "files"));
  const browser = await chromium.launch();
  try {
    for (const scheme of ["light", "dark"]) {
      for (const [name, take, url] of [["desktop", desktop, desk.url], ["phone", phone, files.url]]) {
        const file = join(out, `${name}-${scheme}.webp`);
        await writeFile(file, await webp(browser, await take(browser, url, scheme)));
        console.log(`wrote ${file}`);
      }
    }
  } finally {
    await browser.close();
    desk.server.close();
    files.server.close();
  }
} finally {
  await rm(work, { recursive: true, force: true });
}
