// Renders both parts of "In this town" from scene.js, words1/2.json and narration1/2.wav (run voice.py first).
//   node render.js NODE_MODULES          whole film, ending on the end screen (needs three@0.160 and esbuild there)
//   node render.js NODE_MODULES stills     a contact sheet's worth of stills into stills/
const fs = require("fs"), path = require("path"), cp = require("child_process");
const { chromium } = require("playwright");
const addEnd = require("../../art/video/endcard.js");
const here = __dirname, FPS = 30, WORKERS = 4;
const read = (p) => JSON.parse(fs.readFileSync(path.join(here, `words${p}.json`), "utf8"));
let scenes = read(1);
const font = fs.readFileSync(path.join(here, "../../art/node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")).toString("base64");
const css = `@font-face{font-family:L;src:url(data:font/woff2;base64,${font})}*{margin:0}body{width:576px;height:1024px;overflow:hidden}
#cap{position:absolute;left:50%;top:645px;white-space:nowrap;font:54px L,sans-serif;color:#ffee00;-webkit-text-stroke:11px #000;paint-order:stroke fill}`;

const bundle = require(path.resolve(process.argv[2], "esbuild")).buildSync({ entryPoints: [path.join(here, "gfx.js")], bundle: true, write: false, format: "iife", nodePaths: [path.resolve(process.argv[2])] }).outputFiles[0].text;

async function open() {
  const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
  const page = await browser.newPage({ viewport: { width: 576, height: 1024 } });
  page.on("pageerror", (e) => { console.error(e.message); process.exit(1); });
  await page.setContent(`<style>${css}</style><body></body>`);
  await page.evaluate(() => Promise.all([document.fonts.load("54px L"), document.fonts.ready]));
  await page.addScriptTag({ content: bundle });
  await page.evaluate((s) => (window.SCENES = s), scenes);
  await page.addScriptTag({ path: path.join(here, "scene.js") });
  return { browser, page };
}
const shoot = async (page, t) => { await page.evaluate((x) => void window.draw(x), t); return page.screenshot({ type: "jpeg", quality: 90 }); };

async function part(n, first, last, out) {
  const { browser, page } = await open();
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "21", out], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  for (let f = first; f < last; f++) if (!ff.stdin.write(await shoot(page, f / FPS))) await new Promise((ok) => ff.stdin.once("drain", ok));
  ff.stdin.end();
  await done;
  await browser.close();
}

(async () => {
  for (const p of [1, 2]) {
    scenes = read(p);
    await film(p);
  }
})().catch((e) => { console.error(e); process.exit(1); });

// after Part 1: the last picture, dimmed, with the promise of more
async function soon(video) {
  const still = path.join(here, "last.jpg"), card = path.join(here, "soon.mp4"), joined = path.join(here, "joined.mp4"), list = path.join(here, "soon.txt");
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-sseof", "-0.1", "-i", video, "-frames:v", "1", "-update", "1", still]);
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 576, height: 1024 } });
  await page.setContent(`<style>${css}body{background:url(data:image/jpeg;base64,${fs.readFileSync(still).toString("base64")});font-family:L}
div{position:absolute;inset:0;background:rgba(10,6,24,.66);display:flex;flex-direction:column;align-items:center;justify-content:center;color:#fff;gap:14px}
b{font:92px L;color:#ffee00;-webkit-text-stroke:12px #000;paint-order:stroke fill}span{font:52px L;font-weight:normal}</style><div><b>PART 2</b><span>coming soon</span></div>`);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: still, type: "jpeg", quality: 92 });
  await browser.close();
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-loop", "1", "-framerate", String(FPS), "-t", "2.2", "-i", still, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "21", card]);
  fs.writeFileSync(list, `file '${video}'\nfile '${card}'`);
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", list, "-c", "copy", joined]);
  fs.renameSync(joined, video);
  [still, card, list].forEach((f) => fs.unlinkSync(f));
}

async function film(p) {
  const total = scenes[scenes.length - 1].end;
  if (process.argv[3] === "stills") {
    fs.mkdirSync(path.join(here, "stills"), { recursive: true });
    const { browser, page } = await open();
    let n = 0;
    for (const s of scenes) for (const u of [0.25, 0.8]) fs.writeFileSync(path.join(here, "stills", p + "-" + String(n++).padStart(2, "0") + ".jpg"), await shoot(page, s.start + (s.end - s.start) * u));
    return browser.close();
  }
  const frames = Math.ceil(total * FPS), size = Math.ceil(frames / WORKERS);
  const parts = [...Array(WORKERS).keys()].map((i) => path.join(here, `part${i}.mp4`));
  await Promise.all(parts.map((out, i) => part(i, i * size, Math.min(frames, (i + 1) * size), out)));
  const list = path.join(here, "parts.txt"), silent = path.join(here, "silent.mp4"), out = path.join(here, `in-this-town-part${p}.mp4`);
  fs.writeFileSync(list, parts.map((p) => `file '${p}'`).join("\n"));
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", list, "-c", "copy", silent]);
  if (p === 1) await soon(silent);
  await addEnd(silent, silent);
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", silent, "-i", path.join(here, `narration${p}.wav`), "-af", "loudnorm=I=-15:TP=-1.5,apad", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k", "-shortest", "-movflags", "+faststart", out]);
  [...parts, list, silent].forEach((f) => fs.unlinkSync(f));
  console.log(out);
}
