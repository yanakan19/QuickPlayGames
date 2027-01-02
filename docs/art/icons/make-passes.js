// Draws the pass and product icons (512 x 512) into passes/<key>.png. The keys are
// those of src/shared/Shop.luau. Roblox crops them to a circle, so all is kept inside.
//   node make-passes.js
const { chromium } = require('playwright');
const K = '#241640';
const o = (w = 7) => `stroke="${K}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
const C = (x, y, r, f, w = 6) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${o(w)}/>`;
const R = (x, y, w, h, r, f, s = 6) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" ${o(s)}/>`;
const P = (d, f, w = 6) => `<path d="${d}" fill="${f}" ${o(w)}/>`;
const G = (t, s) => `<g transform="${t}">${s}</g>`;
const shine = (x, y, r) => `<ellipse cx="${x - r * .35}" cy="${y - r * .42}" rx="${r * .3}" ry="${r * .18}" transform="rotate(-35 ${x - r * .35} ${y - r * .42})" fill="#fff" opacity=".7"/>`;
const heart = (f) => P('M100 160 C40 122 28 96 28 72 C28 50 45 36 64 36 C80 36 93 46 100 60 C107 46 120 36 136 36 C155 36 172 50 172 72 C172 96 160 122 100 160 Z', f, 8);
const star = (x, y, r, f) => P(Array.from({ length: 10 }, (_, i) => { const a = i * Math.PI / 5 - Math.PI / 2, d = i % 2 ? r * .45 : r; return `${i ? 'L' : 'M'}${(x + d * Math.cos(a)).toFixed(1)} ${(y + d * Math.sin(a)).toFixed(1)}`; }).join(' ') + 'Z', f, 6);
// `edge`: a pale outline, for a dark theme on its own dark ground.
const theme = (card, brand, edge = K) => (R(38, 52, 124, 96, 18, card) + R(52, 68, 96, 20, 8, brand, 4) + R(52, 98, 44, 36, 8, brand, 4) + R(104, 98, 44, 36, 8, brand, 4)).split(K).join(edge);
const cup = (x, y, s, c, d) => G(`translate(${x} ${y}) scale(${s})`, P('M-40 -40 L-28 48 Q0 60 28 48 L40 -40 Z', c, 7) + `<ellipse cx="0" cy="-40" rx="42" ry="15" fill="#ffd24a" ${o(7)}/><ellipse cx="0" cy="-38" rx="29" ry="8" fill="${d}"/>`);
const disc = (x, y, f) => C(x, y, 40, f, 7) + Array.from({ length: 8 }, (_, i) => `<circle cx="${x + 27 * Math.cos(i * Math.PI / 4)}" cy="${y + 27 * Math.sin(i * Math.PI / 4)}" r="4.5" fill="#ffd24a"/>`).join('') + C(x, y, 12, f, 4);

const icons = {
  supporter: ['#6d45d8', heart('#ff5d9e') + shine(70, 80, 60)],
  midnight: ['#0b1028', theme('#1b2447', '#3f62d8', '#aebcff') + star(150, 52, 18, '#ffd24a')],
  ocean: ['#06262e', theme('#0b3a42', '#0c7a75', '#9fe6e0')],
  candy: ['#ff9ec4', theme('#ffffff', '#b32570')],
  forest: ['#0f2015', theme('#1c3524', '#36793f', '#b5e8b5')],
  chess: ['#2fa36b', G('translate(0 4)', P('M64 160 Q70 112 84 92 L72 80 Q80 66 92 66 L92 54 L80 54 L80 40 L92 40 L92 28 L108 28 L108 40 L120 40 L120 54 L108 54 L108 66 Q120 66 128 80 L116 92 Q130 112 136 160 Z', '#ffe6a8', 7) + R(52, 156, 96, 18, 8, '#ffe6a8', 7))],
  cups: ['#ffb52e', cup(70, 110, .95, '#4b93ff', '#2360b8') + cup(132, 118, .95, '#ff7d70', '#c9473c')],
  cloth: ['#3b1f52', R(30, 46, 140, 108, 18, '#6b2d2d') + R(46, 62, 108, 76, 8, '#532a6e', 4) + C(46, 62, 10, '#140c22', 4) + C(154, 62, 10, '#140c22', 4) + C(46, 138, 10, '#140c22', 4) + C(154, 138, 10, '#140c22', 4) + C(84, 100, 16, '#fff', 5) + C(124, 100, 16, '#ffd23f', 5) + shine(84, 100, 16)],
  cards: ['#6d45d8', G('rotate(-12 100 100)', R(44, 40, 76, 116, 12, '#fffdf6')) + G('rotate(10 110 105)', R(72, 46, 80, 118, 12, '#14285e') + R(83, 57, 58, 96, 8, 'none', 4).replace(K, '#ffd24a') + P('M112 78 L136 105 L112 132 L88 105 Z', '#ffd24a', 5))],
  discs: ['#37229a', disc(72, 112, '#2f6fe0') + disc(132, 90, '#e04848')],
  stars: ['#241640', star(100, 96, 48, '#ffd24a') + star(48, 62, 20, '#ff8fc4') + star(154, 54, 24, '#7fd0ff') + star(46, 146, 17, '#7fe08a') + star(152, 144, 22, '#ffd24a')],
  messages: ['#0c7a75', P('M32 56 Q32 38 50 38 L150 38 Q168 38 168 56 L168 112 Q168 130 150 130 L94 130 L58 162 L64 130 L50 130 Q32 130 32 112 Z', '#fff', 8) + C(68, 84, 10, '#6d45d8', 0) + C(100, 84, 10, '#6d45d8', 0) + C(132, 84, 10, '#6d45d8', 0)],
  reset: ['#455066', `<path d="M148 76 A54 54 0 1 0 154 108" fill="none" stroke="${K}" stroke-width="30" stroke-linecap="round"/><path d="M148 76 A54 54 0 1 0 154 108" fill="none" stroke="#fff" stroke-width="17" stroke-linecap="round"/>` + P('M166 42 L166 96 L112 90 Z', '#fff', 7)],
};

(async () => {
  require('fs').mkdirSync(`${__dirname}/passes`, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 512, height: 512 } });
  for (const [key, [bg, body]] of Object.entries(icons)) {
    await page.setContent(`<style>*{margin:0}</style><svg width="512" height="512" viewBox="0 0 200 200"><rect width="200" height="200" fill="${bg}"/>${body}</svg>`);
    await page.screenshot({ path: `${__dirname}/passes/${key}.png` });
  }
  await browser.close();
})();
