// The YouTube channel banner, 2560x1440. Everything sits in the middle strip that every screen shows.
//   node docs/art/yt-banner.js
const fs = require("fs"), path = require("path");
const { chromium } = require("playwright");
const art = require("./store-art.js");
(async () => {
  const browser = await chromium.launch();
  const tab = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  const [w, h, body] = art.out.icon;
  await tab.setContent(art.page(w, h, body));
  await tab.evaluate(() => document.fonts.ready);
  const icon = (await tab.screenshot()).toString("base64");
  const font = fs.readFileSync(path.join(__dirname, "node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2")).toString("base64");
  await tab.setViewportSize({ width: 2560, height: 1440 });
  await tab.setContent(`<style>@font-face{font-family:L;src:url(data:font/woff2;base64,${font})}
body{margin:0;width:2560px;height:1440px;background:#e4dcfb;color:#231545;font-family:L;display:flex;align-items:center;justify-content:center;gap:56px}
img{width:320px;border-radius:22%;box-shadow:0 18px 40px rgba(35,21,69,.3)}h1{margin:0;font:400 116px/1.1 L}p{margin:14px 0 0;font:400 56px L;color:#5b34c9}</style>
<img src="data:image/png;base64,${icon}"><div><h1>Quick Play Games</h1><p>1v1 games on Roblox. Start in seconds.</p></div>`);
  await tab.evaluate(() => Promise.all([document.fonts.ready, ...[...document.images].map((i) => i.decode())]));
  await tab.screenshot({ path: path.join(__dirname, "youtube-banner.png") });
  await browser.close();
})();
