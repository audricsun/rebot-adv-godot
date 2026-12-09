/**
 * Drive the LPC generator UI with Playwright and save each character's PNG +
 * credits. Requires LPC_GENERATOR to point at the cloned generator (with its
 * node_modules installed and `npm run dev` already on :5173).
 *
 *   LPC_GENERATOR=/path/to/generator node export_samples.mjs
 */
import { createRequire } from "node:module";
import fs from "node:fs";
import path from "node:path";

const HERE = path.dirname(new URL(import.meta.url).pathname);
const OUT = process.env.OUT_DIR || path.join(HERE, "..");
const generator = process.env.LPC_GENERATOR;
if (!generator) throw new Error("set LPC_GENERATOR to the generator clone path");
const requireFromGen = createRequire(path.join(generator, "package.json"));
const { chromium } = requireFromGen("playwright");
const BASE = "http://localhost:5173/";
const chars = JSON.parse(fs.readFileSync(path.join(HERE, "..", "characters.json"), "utf8"));
const only = process.env.ONLY ? process.env.ONLY.split(",") : Object.keys(chars);

const browser = await chromium.launch();
const ctx = await browser.newContext({ acceptDownloads: true, viewport: { width: 1600, height: 1000 } });
await ctx.grantPermissions(["clipboard-read", "clipboard-write"], { origin: BASE });

const report = {};
for (const slug of only) {
  const cfg = chars[slug];
  const t0 = Date.now();
  const page = await ctx.newPage();
  const errors = [];
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  page.on("pageerror", (e) => errors.push(String(e)));
  await page.addInitScript(() => { window.__DISABLE_PREVIEW_ANIMATION__ = true; });
  await page.goto(BASE + "#" + cfg.hash, { waitUntil: "domcontentloaded" });

  // Wait for offscreen sheet canvas to be initialised and drawn, then for the
  // render to go quiet (canvas size + opaque pixel count stable).
  await page.waitForFunction(() => !!(window.canvasRenderer?.canvas && window.canvasRenderer.drawCalls?.length > 0), null, { timeout: 120000 });
  await page.waitForTimeout(800);
  let prev = "";
  for (let i = 0; i < 20; i++) {
    const sig = await page.evaluate(() => {
      const c = window.canvasRenderer.canvas;
      const t = document.createElement("canvas"); t.width = c.width; t.height = c.height;
      const g = t.getContext("2d"); g.drawImage(c, 0, 0);
      const d = g.getImageData(0, 0, c.width, c.height).data;
      let n = 0; for (let i = 3; i < d.length; i += 4 * 37) if (d[i]) n++;
      return `${c.width}x${c.height}:${n}`;
    });
    if (sig === prev && !sig.endsWith(":0")) break;
    prev = sig;
    await page.waitForTimeout(400);
  }

  const dir = path.join(OUT, slug);
  fs.mkdirSync(dir, { recursive: true });

  // Validate what the app actually selected
  let exported = null;
  try {
    await page.getByRole("button", { name: "Export to Clipboard (JSON)" }).click();
    exported = await page.evaluate(() => navigator.clipboard.readText());
    fs.writeFileSync(path.join(dir, "selections.json"), exported);
  } catch (e) { errors.push("clipboard export: " + e.message); }

  const tReady = Date.now();
  async function grab(button, filename) {
    const [dl] = await Promise.all([
      page.waitForEvent("download", { timeout: 60000 }),
      page.getByRole("button", { name: button, exact: true }).click(),
    ]);
    await dl.saveAs(path.join(dir, filename));
    return dl.suggestedFilename();
  }
  const png = await grab("Spritesheet (PNG)", "spritesheet.png");
  const csv = await grab("Credits (CSV)", "credits.csv");
  const txt = await grab("Credits (TXT)", "credits.txt");
  const t1 = Date.now();

  let parsed = null;
  try { parsed = JSON.parse(exported); } catch {}
  report[slug] = {
    label: cfg.label, attack_row: cfg.attack_row,
    ms_load_render: tReady - t0, ms_export: t1 - tReady, ms_total: t1 - t0,
    files: { png, csv, txt },
    selections: parsed?.selections ? Object.fromEntries(Object.entries(parsed.selections).map(([k, v]) => [k, v.name + " [" + v.itemId + "]"]) ) : parsed,
    bodyType: parsed?.bodyType,
    errors,
  };
  console.log(slug, JSON.stringify(report[slug], null, 1));
  await page.close();
}
fs.writeFileSync(path.join(OUT, "_export-report.json"), JSON.stringify(report, null, 1));
await browser.close();
