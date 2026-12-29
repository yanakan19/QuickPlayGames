// The end screen every video finishes on: the game's icon and name, "Play Now", "Link in Bio".
//   node docs/art/video/endcard.js in.mp4 out.mp4      (any size; silent)
const fs = require("fs"), path = require("path"), os = require("os"), cp = require("child_process");
const { chromium } = require("playwright");
const art = require("../store-art.js"); // { out, page }
const SECONDS = 2.8, FADE = 0.6, FPS = 30;
const data = (buf, type) => `data:${type};base64,` + buf.toString("base64");

async function card(browser, W, H, out, dark) {
  const tab = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  const [w, h, body] = art.out.icon;
  await tab.setContent(art.page(w, h, body));
  await tab.evaluate(() => document.fonts.ready);
  const icon = data(await tab.screenshot(), "image/png");
  const font = data(fs.readFileSync(path.join(__dirname, "../node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")), "font/woff2");
  const u = Math.min(W, H) / 1080;
  await tab.setViewportSize({ width: W, height: H });
  await tab.setContent(`<style>@font-face{font-family:L;src:url(${font})}
body{margin:0;width:${W}px;height:${H}px;overflow:hidden;background:${dark ? "radial-gradient(circle at 50% 35%,#4a2a9c,#140c2e 70%)" : "#e4dcfb"};color:${dark ? "#fff" : "#231545"};font-family:L;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center}
div{margin-top:${36 * u}px}img{width:${(H > W ? 560 : 440) * u}px;border-radius:22%;box-shadow:0 ${18 * u}px ${40 * u}px rgba(35,21,69,.3)}</style>
<img id="a" src="${icon}"><div id="b" style="font-size:${104 * u}px">Quick Play Games</div>
<div id="c" style="font-size:${88 * u}px;background:${dark ? "#ffd84d" : "#5b34c9"};color:${dark ? "#231545" : "#fff"};padding:${18 * u}px ${70 * u}px;border-radius:${80 * u}px">Play Now</div>
<div id="d" style="font-size:${62 * u}px;color:${dark ? "#b9a3ff" : "#5b34c9"}">Link in Bio</div>`);
  await tab.evaluate(() => Promise.all([document.fonts.ready, ...[...document.images].map((i) => i.decode())]));
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-",
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", out], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  for (let f = 0; f < SECONDS * FPS; f++) {
    await tab.evaluate((t) => ["a", "b", "c", "d"].forEach((id, n) => {
      const k = Math.min(1, Math.max(0, (t - 0.12 * n) / 0.35)), e = document.getElementById(id);
      e.style.opacity = k;
      e.style.transform = `scale(${0.85 + 0.15 * (1 - (1 - k) ** 3)})`;
    }), f / FPS);
    ff.stdin.write(await tab.screenshot({ type: "jpeg", quality: 95 }));
  }
  ff.stdin.end();
  await done;
  await tab.close();
}

async function addEnd(input, output, dark) {
  const info = cp.execFileSync("ffprobe", ["-v", "error", "-select_streams", "v", "-show_entries",
    "stream=width,height:format=duration", "-of", "json", input]).toString();
  const { streams: [{ width, height }], format } = JSON.parse(info);
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "end-"));
  const end = path.join(tmp, "end.mp4"), joined = path.join(tmp, "out.mp4");
  const browser = await chromium.launch();
  await card(browser, width, height, end, dark);
  await browser.close();
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", input, "-i", end, "-filter_complex",
    `[0:v]fps=${FPS},settb=AVTB,format=yuv420p[a];[1:v]fps=${FPS},settb=AVTB,format=yuv420p[b];[a][b]xfade=transition=fade:duration=${FADE}:offset=${(Number(format.duration) - FADE).toFixed(3)}[v]`,
    "-map", "[v]", "-an", "-c:v", "libx264", "-crf", "19", "-movflags", "+faststart", joined]);
  fs.copyFileSync(joined, output);
}
module.exports = addEnd;
if (require.main === module) addEnd(process.argv[2], process.argv[3]).catch((e) => { console.error(e); process.exit(1); });
