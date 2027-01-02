// Draws Lane Dodger's sheet, play-road.png (1024 x 1024, transparent): your car,
// theirs, two parked cars (nose up), a concrete barrier, cones, a roadworks board
// and a bush. The rectangles must match src/client/Games/Pictures.luau.
// Run: node play-road.js
const { chromium } = require('playwright');

const cell = (x, y, w, h, body) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" overflow="hidden">${body}</svg>`;
const grad = (id, stops, extra = 'x1="0" y1="0" x2="1" y2="0"', type = 'linear') =>
  `<${type}Gradient id="${id}" ${extra}>${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</${type}Gradient>`;
const rect = (x, y, w, h, r, fill, more = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${more}/>`;

const PAINT = { you: ['#1B4C9E', '#3E86F0', '#9CCBFF'], opp: ['#98231A', '#E8503F', '#FFB0A2'], silver: ['#6E737D', '#B9BEC8', '#F1F3F6'], gold: ['#8A6516', '#D9A832', '#FFE59A'] };

function car(p, stripes) {
  const [deep, mid, light] = PAINT[p];
  let s = `<ellipse cx="134" cy="232" rx="106" ry="212" fill="#000" opacity=".45" filter="url(#soft)"/>`;
  for (const x of [14, 192]) for (const y of [62, 300]) s += rect(x, y, 34, 82, 12, '#121317') + rect(x + 8, y + 8, 18, 66, 7, '#2C2E35');
  const body = 'M120 8 C176 8 208 26 212 80 L216 150 C212 190 212 230 214 280 L216 372 C212 420 184 432 120 432 C56 432 28 420 24 372 L26 280 C28 230 28 190 24 150 L28 80 C32 26 64 8 120 8Z';
  s += `<path d="${body}" fill="url(#body_${p})" stroke="#10111A" stroke-width="5"/>`;
  if (stripes) s += rect(92, 12, 18, 416, 8, '#fff', 'opacity=".85"') + rect(130, 12, 18, 416, 8, '#fff', 'opacity=".85"');
  s += `<path d="M62 40 C74 70 76 106 72 132 M178 40 C166 70 164 106 168 132" stroke="${deep}" stroke-width="4" fill="none" opacity=".8"/>`;
  s += rect(2, 150, 34, 20, 8, deep) + rect(204, 150, 34, 20, 8, deep);
  s += '<path d="M52 142 Q120 118 188 142 L174 196 Q120 184 66 196Z" fill="url(#glass)" stroke="#0E1420" stroke-width="4"/>';
  s += '<path d="M42 160 L58 202 L58 300 L42 332Z M198 160 L182 202 L182 300 L198 332Z" fill="url(#glass)"/>';
  s += rect(62, 196, 116, 112, 24, `url(#roof_${p})`, `stroke="${deep}" stroke-width="4"`);
  s += '<path d="M66 310 Q120 322 174 310 L188 346 Q120 360 52 346Z" fill="url(#glass)" stroke="#0E1420" stroke-width="4"/>';
  s += `<path d="M80 154 L112 140 L92 182Z" fill="#fff" opacity=".3"/><path d="M76 212 Q78 204 92 204" stroke="${light}" stroke-width="7" fill="none" stroke-linecap="round"/>`;
  for (const x of [46, 150]) s += rect(x, 17, 44, 17, 8, '#FFF6C9', 'stroke="#8C8660" stroke-width="3"') + rect(x, 409, 44, 14, 6, '#FF3B30', 'stroke="#6E110B" stroke-width="3"');
  return s;
}

const shade = (cx, cy, rx, ry) => `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="#000" opacity=".45" filter="url(#soft)"/>`;
function barrier() {
  let s = shade(168, 100, 150, 46);
  s += rect(10, 30, 300, 100, 16, '#8D9099') + rect(10, 22, 300, 92, 16, 'url(#concrete)', 'stroke="#585B63" stroke-width="3"');
  s += rect(22, 34, 276, 34, 12, '#E9EAEE');
  for (const x of [34, 138, 242]) s += rect(x, 80, 44, 22, 5, '#E5342B') + rect(x + 6, 84, 14, 7, 3, '#FFB4AE');
  return s;
}
function cones() {
  let s = '';
  for (const x of [58, 160, 262]) {
    s += shade(x + 12, 90, 52, 52) + rect(x - 46, 30, 92, 92, 14, '#22232A') + `<circle cx="${x}" cy="74" r="38" fill="url(#cone)"/>`
      + `<circle cx="${x}" cy="72" r="27" fill="none" stroke="#F4F5F7" stroke-width="11"/><circle cx="${x}" cy="70" r="11" fill="#FF9A45"/><circle cx="${x}" cy="70" r="5" fill="#5A2400"/>`;
  }
  return s;
}
function works() {
  let s = shade(168, 104, 150, 40);
  s += `<clipPath id="board">${rect(8, 46, 304, 76, 12, '#000')}</clipPath>` + rect(8, 46, 304, 76, 12, '#FFC93C');
  s += '<g clip-path="url(#board)">';
  for (let x = -40; x < 340; x += 64) s += `<path d="M${x} 122 L${x + 44} 46 H${x + 74} L${x + 30} 122Z" fill="#17181D"/>`;
  s += '</g>' + rect(8, 46, 304, 76, 12, 'none', 'stroke="#17181D" stroke-width="5"') + rect(12, 50, 296, 10, 5, '#fff', 'opacity=".35"');
  for (const x of [32, 288]) s += `<circle cx="${x}" cy="36" r="27" fill="#FFB21E" opacity=".3"/><circle cx="${x}" cy="36" r="18" fill="url(#lamp)" stroke="#17181D" stroke-width="4"/>`;
  return s;
}
function bush() {
  let s = shade(90, 94, 66, 62);
  for (const [x, y, r] of [[58, 62, 40], [100, 56, 38], [112, 98, 40], [62, 104, 42], [86, 82, 46]]) s += `<circle cx="${x}" cy="${y}" r="${r}" fill="url(#leaf)"/>`;
  return s;
}

(async () => {
  let defs = '<filter id="soft" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="8"/></filter>'
    + grad('glass', [[0, '#4C6A8C'], [0.45, '#243B57'], [1, '#101C2C']], 'x1="0" y1="0" x2="1" y2="1"')
    + grad('concrete', [[0, '#DADCE1'], [1, '#A9ACB4']], 'x1="0" y1="0" x2="0" y2="1"')
    + grad('cone', [[0, '#FFA54F'], [0.6, '#FF7A1A'], [1, '#B94700']], 'cx=".38" cy=".32" r=".75"', 'radial')
    + grad('lamp', [[0, '#FFF3C4'], [0.5, '#FFB21E'], [1, '#C25E00']], 'cx=".4" cy=".35" r=".7"', 'radial')
    + grad('leaf', [[0, '#7FBF55'], [0.55, '#3F7F34'], [1, '#22501F']], 'cx=".35" cy=".3" r=".8"', 'radial');
  for (const [name, [deep, mid, light]] of Object.entries(PAINT)) {
    defs += grad(`body_${name}`, [[0, deep], [0.22, mid], [0.45, light], [0.62, mid], [1, deep]]);
    defs += grad(`roof_${name}`, [[0, mid], [0.4, light], [1, deep]], 'x1="0" y1="0" x2="1" y2="1"');
  }
  const s = cell(0, 0, 240, 440, car('you', true)) + cell(260, 0, 240, 440, car('opp', false))
    + cell(520, 0, 240, 440, car('silver')) + cell(780, 0, 240, 440, car('gold'))
    + cell(0, 460, 320, 150, barrier()) + cell(340, 460, 320, 150, cones()) + cell(680, 460, 320, 150, works())
    + cell(0, 630, 160, 160, bush());
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>*{margin:0}</style><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.screenshot({ path: `${__dirname}/play-road.png`, omitBackground: true });
  await browser.close();
})();
