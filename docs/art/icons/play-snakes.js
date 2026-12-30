// Draws the Snakes and Ladders sheet, play-snakes.png (1024 x 1024, transparent):
// the whole painted board with its ladders and snakes, a token for each side and
// the six faces of the die. The squares, ladders and snakes must match
// shared/Games/SnakesAndLadders/Rules.luau and the view. Run: node play-snakes.js
const fs = require('fs');
const { chromium } = require('playwright');

const n2 = (v) => Math.round(v * 100) / 100;
const font = fs.readFileSync(__dirname + '/../../../tests/harness/fonts/nunito-latin-700-normal.woff2').toString('base64');
const B = 880; // the board's side
const LADDERS = { 1: 38, 4: 14, 9: 31, 21: 42, 28: 84, 36: 44, 51: 67, 71: 91, 80: 100 };
const SNAKES = { 16: 6, 47: 26, 49: 11, 56: 53, 62: 19, 64: 60, 87: 24, 93: 73, 95: 75, 98: 78 };
const COLOURS = [['#2F9E5B', '#A8E6B0', '#145C30'], ['#8B5CF6', '#D9C8FF', '#46209A'], ['#E07B22', '#FFD79A', '#8A4208'], ['#2B8FBF', '#AEE3F7', '#0F4F6E'], ['#C2477F', '#FFC0DA', '#741F47']];

const spot = (n) => {
  const row = Math.floor((n - 1) / 10);
  let col = (n - 1) % 10;
  if (row % 2 === 1) col = 9 - col;
  return [((col + 0.5) / 10) * B, (1 - (row + 0.5) / 10) * B];
};
const along = (from, to, t) => {
  const a = spot(from), b = spot(to);
  const dx = b[0] - a[0], dy = b[1] - a[1], len = Math.hypot(dx, dy);
  const wave = Math.sin(t * Math.PI * 3) * 0.035 * B;
  return [a[0] + dx * t - (dy / len) * wave, a[1] + dy * t + (dx / len) * wave];
};

function board() {
  let s = `<rect width="${B}" height="${B}" rx="14" fill="#B57A3E"/>`;
  const tints = ['#F7E7BE', '#EFC987', '#F7E7BE', '#C9DDAE', '#F7E7BE', '#F1B9A2'];
  for (let n = 1; n <= 100; n++) {
    const [x, y] = spot(n);
    const row = Math.floor((n - 1) / 10), col = Math.floor((x / B) * 10);
    const fill = (row + col) % 2 ? ['#EFC987', '#C9DDAE', '#F1B9A2', '#BBD6EA'][(row + col * 3) % 4] : tints[0];
    s += `<rect x="${x - 43}" y="${y - 43}" width="86" height="86" rx="7" fill="${fill}"/><rect x="${x - 43}" y="${y - 43}" width="86" height="86" rx="7" fill="url(#tile)"/>`;
  }
  s += `<rect width="${B}" height="${B}" fill="#000" filter="url(#grain)" opacity=".22"/>`;
  // ladders: a shadow, then rungs under two rails
  for (const [foot, top] of Object.entries(LADDERS)) {
    const a = spot(+foot), b = spot(top), len = Math.hypot(b[0] - a[0], b[1] - a[1]);
    const rungs = Math.max(2, Math.floor(len / 48));
    const make = (paint) => {
      let g = '';
      const line = (x1, y1, x2, y2, w, c) => `<path d="M${n2(x1)} ${n2(y1)}L${n2(x2)} ${n2(y2)}" stroke="${c}" stroke-width="${w}" stroke-linecap="round"/>`;
      const ox = (-(b[1] - a[1]) / len) * 20, oy = ((b[0] - a[0]) / len) * 20;
      for (let i = 0; i < rungs; i++) {
        const t = (i + 0.5) / rungs, x = a[0] + (b[0] - a[0]) * t, y = a[1] + (b[1] - a[1]) * t;
        g += paint ? line(x - ox, y - oy, x + ox, y + oy, 11, '#5A3210') + line(x - ox, y - oy, x + ox, y + oy, 7, '#C98E4B') : line(x - ox, y - oy, x + ox, y + oy, 11, '#000');
      }
      for (const k of [-1, 1]) {
        const p = [a[0] + ox * k, a[1] + oy * k, b[0] + ox * k, b[1] + oy * k];
        g += paint ? line(...p, 15, '#5A3210') + line(...p, 10, '#B5773A') + line(p[0] - 2, p[1] - 2, p[2] - 2, p[3] - 2, 3, '#EFC07E') : line(...p, 15, '#000');
      }
      return g;
    };
    s += `<g transform="translate(8 11)" opacity=".25">${make(false)}</g>${make(true)}`;
  }

  // snakes: a tapering body of overlapping discs, scales down the back, a head
  Object.keys(SNAKES).map(Number).sort((p, q) => p - q).forEach((head, index) => {
    const tail = SNAKES[head], [mid, pale, deep] = COLOURS[index % COLOURS.length];
    const N = 110;
    const pts = Array.from({ length: N + 1 }, (_, i) => [...along(head, tail, i / N), 18 - 13 * (i / N)]);
    const body = (fill, grow, k = 1) => pts.map(([x, y, r]) => `<circle cx="${n2(x)}" cy="${n2(y)}" r="${n2(r * k + grow)}" fill="${fill}"/>`).join('');
    s += `<g transform="translate(9 12)" opacity=".25">${body('#000', 2)}</g>`;
    s += body(deep, 2.5) + body(mid, 0);
    s += `<g transform="translate(-3 -4)" opacity=".45">${body(pale, 0, 0.45)}</g>`;
    for (let i = 8; i < N - 4; i += 6) {
      const [x, y, r] = pts[i];
      s += `<circle cx="${n2(x)}" cy="${n2(y)}" r="${n2(r * 0.34)}" fill="${deep}" opacity=".7"/>`;
    }
    const [hx, hy] = pts[0], [nx, ny] = pts[6];
    const turn = (Math.atan2(hy - ny, hx - nx) * 180) / Math.PI;
    s += `<g transform="translate(${n2(hx)} ${n2(hy)}) rotate(${n2(turn)})">`
      + '<path d="M22 0q10 0 16 -6M22 0q10 0 16 6" stroke="#D62F2F" stroke-width="4" fill="none" stroke-linecap="round"/>'
      + `<ellipse cx="4" cy="0" rx="28" ry="23" fill="${mid}" stroke="${deep}" stroke-width="3"/><ellipse cx="4" cy="0" rx="28" ry="23" fill="url(#gloss)"/>`
      + [-10, 10].map((e) => `<circle cx="11" cy="${e}" r="7.5" fill="#fff"/><circle cx="13" cy="${e}" r="4" fill="#20122F"/><circle cx="14.5" cy="${e - 1.5}" r="1.4" fill="#fff"/>`).join('')
      + '</g>';
  });
  // the numbers last, edged in cream, so none is lost under a ladder or a snake
  for (let n = 1; n <= 100; n++) {
    const [x, y] = spot(n);
    s += `<text x="${x - 37}" y="${y - 19}" font-size="24" fill="#3A220C" stroke="#FFF6DC" stroke-width="5" stroke-linejoin="round" paint-order="stroke" style="font-family:N;font-weight:700">${n}</text>`;
  }
  return s + `<rect width="${B}" height="${B}" rx="14" fill="url(#light)"/><rect x="3" y="3" width="${B - 6}" height="${B - 6}" rx="12" fill="none" stroke="#7A4A20" stroke-width="7"/>`;
}

// a glossy pawn in a 120 box, standing on the middle
const token = (id, deep, band) => '<ellipse cx="68" cy="96" rx="42" ry="17" fill="#000" opacity=".32"/>'
  + `<path d="M22 90Q24 70 44 62L48 48H72L76 62Q96 70 98 90Q84 106 60 106Q36 106 22 90Z" fill="url(#${id})" stroke="${deep}" stroke-width="4" stroke-linejoin="round"/>`
  + (band ? '<path d="M28 82Q60 98 92 82" stroke="#fff" stroke-width="8" fill="none"/>' : '')
  + `<circle cx="60" cy="36" r="27" fill="url(#${id})" stroke="${deep}" stroke-width="4"/><ellipse cx="50" cy="25" rx="10" ry="7" fill="#fff" opacity=".85" transform="rotate(-35 50 25)"/>`;

const PIPS = [[4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]];
const die = (on) => '<rect x="12" y="16" width="102" height="102" rx="22" fill="#000" opacity=".3"/>'
  + '<rect x="6" y="6" width="104" height="104" rx="22" fill="#CFC6AE" stroke="#241640" stroke-width="4"/><rect x="11" y="10" width="94" height="90" rx="19" fill="url(#ivory)"/>'
  + on.map((i) => { const x = 58 + ((i % 3) - 1) * 27, y = 55 + (Math.floor(i / 3) - 1) * 26; return `<circle cx="${x}" cy="${y + 1.5}" r="9.5" fill="#fff"/><circle cx="${x}" cy="${y}" r="9.5" fill="#241640"/>`; }).join('');

(async () => {
  const stops = (list) => list.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('');
  const radial = (id, list, extra = 'cx=".36" cy=".3" r=".8"') => `<radialGradient id="${id}" ${extra}>${stops(list)}</radialGradient>`;
  const defs = '<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".012 .22" numOctaves="3" seed="5"/><feColorMatrix values="0 0 0 0 .45 0 0 0 0 .25 0 0 0 0 .05 2.6 0 0 0 -1.05"/><feComposite in2="SourceGraphic" operator="in"/></filter>'
    + `<linearGradient id="tile" x1="0" y1="0" x2="1" y2="1">${stops([[0, '#fff', 0.45], [0.35, '#fff', 0], [1, '#6B4020', 0.18]])}</linearGradient>`
    + radial('gloss', [[0, '#fff', 0.55], [0.55, '#fff', 0], [1, '#000', 0.25]])
    + radial('light', [[0, '#fff', 0.12], [0.6, '#fff', 0], [1, '#3A1A00', 0.2]], 'cx=".4" cy=".32" r=".8"')
    + radial('blue', [[0, '#9CC8FF'], [0.45, '#2F7BEF'], [1, '#123F8C']])
    + radial('red', [[0, '#FFC0B8'], [0.45, '#F0503F'], [1, '#8C1D14']])
    + `<linearGradient id="ivory" x1="0" y1="0" x2="1" y2="1">${stops([[0, '#FFFFFF'], [1, '#EDE4CC']])}</linearGradient>`;
  const cell = (x, y, w, body) => `<svg x="${x}" y="${y}" width="${w}" height="${w}" viewBox="0 0 ${w} ${w}" overflow="hidden">${body}</svg>`;
  let s = cell(0, 0, B, board()) + cell(900, 0, 120, token('blue', '#0E2E6B', false)) + cell(900, 124, 120, token('red', '#6E140E', true));
  PIPS.forEach((on, i) => { s += cell(900, 260 + i * 124, 120, die(on)); });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>@font-face{font-family:N;src:url(data:font/woff2;base64,${font})}*{margin:0}</style><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: `${__dirname}/play-snakes.png`, omitBackground: true });
  await browser.close();
})();
