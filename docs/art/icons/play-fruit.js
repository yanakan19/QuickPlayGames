// Draws Fruit Slicer's sheet, play-fruit.png (1024 x 1024, transparent), in Cup
// Pong's manner: lit from the top left, a soft shadow under each thing. Cells are
// 170 px, six to a row: the twelve fruit whole, the twelve cut open, then the
// bomb. The order must match src/client/Games/FruitArt.luau. Run: node play-fruit.js
const { chromium } = require('playwright');

const C = 170;
const ball = (id, light, mid, deep) => `<radialGradient id="${id}" cx=".36" cy=".3" r=".78"><stop offset="0" stop-color="${light}"/><stop offset=".45" stop-color="${mid}"/><stop offset="1" stop-color="${deep}"/></radialGradient>`;
const circle = (x, y, r) => `M${x - r} ${y}a${r} ${r} 0 1 0 ${r * 2} 0a${r} ${r} 0 1 0 ${-r * 2} 0Z`;
const oval = (x, y, rx, ry) => `M${x - rx} ${y}a${rx} ${ry} 0 1 0 ${rx * 2} 0a${rx} ${ry} 0 1 0 ${-rx * 2} 0Z`;
const leaf = (x, y, r, s = 1) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})"><path d="M0 0C10 -18 34 -18 46 -4C30 12 10 14 0 0Z" fill="url(#leaf)" stroke="#1F5B2A" stroke-width="2"/><path d="M2 0Q22 -4 40 -4" stroke="#B6E88A" stroke-width="2" fill="none"/></g>`;
const stem = (x, y, dx = 8) => `<path d="M${x} ${y}q0 -18 ${dx} -26" stroke="#6B4526" stroke-width="8" fill="none" stroke-linecap="round"/>`;
const shine = (x, y, rx = 17, ry = 10) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="#fff" opacity=".65" transform="rotate(-35 ${x} ${y})"/>`;
const dots = (list, r, fill, o = 1) => list.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" opacity="${o}"/>`).join('');
const seeds = (list, fill, cx = 85, cy = 90) => list.map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="4" ry="7" fill="${fill}" transform="rotate(${Math.atan2(y - cy, x - cx) * 57.3 + 90} ${x} ${y})"/>`).join('');
const ring = (n, r, cx = 85, cy = 90, ry = r) => Array.from({ length: n }, (_, i) => [cx + r * Math.cos(i * 6.283 / n), cy + ry * Math.sin(i * 6.283 / n)]);
const spokes = (r, fill, cx = 85, cy = 92) => ring(9, r, cx, cy).map(([x, y]) => `<path d="M${cx} ${cy}L${x} ${y}" stroke="${fill}" stroke-width="4"/>`).join('');

const GRAPES = [[58, 58], [90, 54], [116, 66], [46, 86], [76, 84], [106, 92], [62, 112], [92, 116], [78, 140]];
const PEAR = 'M85 30C104 30 108 50 110 66C113 80 136 92 134 118C132 144 110 156 85 156C60 156 38 144 36 118C34 92 57 80 60 66C62 50 66 30 85 30Z';
const BERRY = 'M85 156C62 148 30 108 34 74C38 48 66 42 85 56C104 42 132 48 136 74C140 108 108 148 85 156Z';
const APPLE = 'M85 52C100 36 144 40 142 92C140 132 112 160 85 148C58 160 30 132 28 92C26 40 70 36 85 52Z';
const BANANA = 'M26 62C44 108 92 128 146 92C154 92 154 108 146 116C112 160 40 156 16 72C14 62 22 56 26 62Z';

// each: outline, [light, mid, deep], what lies on the skin, above it; then the cut face
const FRUIT = [
  { name: 'apple', d: APPLE, c: ['#FF9A8C', '#E5342B', '#8E1215'], top: stem(85, 54) + leaf(90, 36, -20), flesh: '#FFF3CF', rind: '#E5342B', cut: seeds([[74, 92], [96, 92]], '#5A2E12') + '<path d="M85 58V142" stroke="#E8D49A" stroke-width="4" fill="none"/>' },
  { name: 'orange', d: circle(85, 92, 60), c: ['#FFD27A', '#FF8C14', '#B85500'], on: dots(ring(14, 42).concat(ring(8, 22)), 2.2, '#B85500', .4), top: leaf(82, 34, -30, .8), flesh: '#FFA92E', rind: '#FFE7B8', cut: spokes(48, '#FFE7B8') + '<circle cx="85" cy="92" r="8" fill="#FFF2D2"/>' },
  { name: 'watermelon', d: oval(85, 92, 70, 58), c: ['#9BE06A', '#3E9E3A', '#1C5A22'], on: [30, 58, 112, 140].map((x) => `<path d="M${x} 36q${(x - 85) * .35} 56 0 112" stroke="#1F6A2A" stroke-width="11" fill="none" stroke-linecap="round"/>`).join(''), flesh: '#FF4D5E', rind: '#D9F5B8', cut: seeds([[60, 76], [110, 76], [52, 108], [118, 108], [85, 120], [85, 68]], '#2A1418') },
  { name: 'pineapple', d: oval(85, 104, 44, 54), c: ['#FFE27A', '#E8A412', '#8F5A00'], on: [-60, -30, 0, 30, 60].map((k) => `<path d="M${35 + k} 40l110 130M${135 - k} 40l-110 130" stroke="#8F5A00" stroke-width="3" opacity=".65"/>`).join(''), top: [-38, -18, 0, 18, 38].map((a) => `<path d="M76 56Q80 28 85 6Q92 30 94 56Z" fill="url(#leaf)" stroke="#1F5B2A" stroke-width="2" transform="rotate(${a} 85 56)"/>`).join(''), flesh: '#FFE066', rind: '#C98A0C', cut: spokes(30, '#F5C02A', 85, 104) + '<ellipse cx="85" cy="104" rx="11" ry="30" fill="#FFF0A8"/>' },
  { name: 'banana', d: BANANA, c: ['#FFF6A8', '#FFD21F', '#B8860B'], on: '<path d="M26 84C52 128 100 140 144 106" stroke="#C99A10" stroke-width="3" fill="none"/>', top: '<path d="M22 66l-6 -16 12 -2 4 14Z" fill="#6B4526"/><circle cx="148" cy="103" r="7" fill="#4A3018"/>', flesh: '#FFF7D6', rind: '#FFD21F', cut: dots([[52, 108], [68, 118], [86, 122], [104, 120], [122, 112]], 3.5, '#B79A5A') },
  { name: 'strawberry', d: BERRY, c: ['#FF8F8F', '#E8203A', '#8C0A20'], on: dots([[60, 76], [85, 82], [110, 76], [50, 98], [72, 104], [98, 104], [120, 98], [66, 126], [85, 130], [104, 126], [85, 148]], 3.2, '#FFE79A'), top: [-70, -35, 0, 35, 70].map((a) => `<path d="M76 56Q84 30 85 26Q88 34 94 56Z" fill="url(#leaf)" transform="rotate(${a} 85 58)"/>`).join(''), flesh: '#FF8A96', rind: '#E8203A', cut: '<path d="M85 66C100 88 96 116 85 134C74 116 70 88 85 66Z" fill="#FFF0F0"/>' + [-40, 40].map((a) => `<path d="M85 100l${a} -18M85 112l${a * .8} 6" stroke="#FFD5DA" stroke-width="4"/>`).join('') },
  { name: 'kiwi', d: oval(85, 92, 58, 52), c: ['#C9A064', '#8C6434', '#4E3418'], on: dots(ring(22, 46, 85, 92, 40).concat(ring(14, 28, 85, 92, 24), ring(6, 10)), 1.8, '#E8CFA0', .55), flesh: '#86C93A', rind: '#7A5228', cut: '<ellipse cx="85" cy="92" rx="20" ry="17" fill="#F4F6D0"/>' + spokes(34, '#C5E88A') + '<ellipse cx="85" cy="92" rx="13" ry="11" fill="#F4F6D0"/>' + seeds(ring(14, 27, 85, 92, 24), '#1E2410', 85, 92) },
  { name: 'pear', d: PEAR, c: ['#E8F7A0', '#A9CC2E', '#5E7A10'], on: dots([[70, 112], [92, 128], [108, 108], [60, 132], [96, 96], [80, 70]], 2.4, '#6E7A18', .5), top: stem(85, 34, 10) + leaf(90, 22, -10, .8), flesh: '#FBF6D2', rind: '#A9CC2E', cut: seeds([[76, 112], [94, 112]], '#5A2E12', 85, 120) + '<path d="M85 46V146" stroke="#E4DC9C" stroke-width="4"/>' },
  { name: 'peach', d: circle(85, 94, 58), c: ['#FFE0A8', '#FF9A6B', '#D0455A'], on: '<path d="M88 38Q62 78 84 150" stroke="#C8506A" stroke-width="4" fill="none" opacity=".7"/>', top: stem(86, 40, 4) + leaf(88, 32, -15, .9), flesh: '#FFC45C', rind: '#FF8A5B', cut: '<ellipse cx="85" cy="94" rx="27" ry="31" fill="#E86A4A"/><ellipse cx="85" cy="94" rx="20" ry="25" fill="#8A4A22"/><path d="M78 76q10 18 2 38M92 78q-6 16 4 32" stroke="#5E2E12" stroke-width="3" fill="none"/>' },
  { name: 'lemon', d: 'M18 92Q22 84 32 80Q52 44 85 42Q118 44 138 80Q148 84 152 92Q148 100 138 104Q118 140 85 142Q52 140 32 104Q22 100 18 92Z', c: ['#FFFBC0', '#FFE017', '#B89500'], on: dots(ring(16, 46, 85, 92, 34).concat(ring(8, 24, 85, 92, 18)), 2, '#B89500', .4), flesh: '#FFF27A', rind: '#FFFBE0', cut: spokes(42, '#FFFBE0') + '<circle cx="85" cy="92" r="6" fill="#FFFBE0"/>' },
  { name: 'grapes', d: GRAPES.map(([x, y]) => circle(x, y, 21)).join(''), c: ['#D9A8FF', '#8B3FD1', '#43157A'], each: GRAPES, top: stem(82, 40, 6) + leaf(84, 30, -5, .9), flesh: '#D9F0A0', rind: '#8B3FD1' },
  { name: 'coconut', d: circle(85, 92, 60), c: ['#B98A5A', '#7A4A22', '#3A200C'], on: Array.from({ length: 34 }, (_, i) => { const a = i * 2.4, r = 8 + (i * 1.6) % 48; return `<path d="M${85 + r * Math.cos(a)} ${92 + r * Math.sin(a)}q8 4 12 12" stroke="#C99B68" stroke-width="2" fill="none" opacity=".55"/>`; }).join('') + dots([[70, 64], [92, 62], [82, 82]], 6, '#2A1606'), flesh: '#FFFFFF', rind: '#5A3418', cut: '<circle cx="85" cy="92" r="30" fill="#CFE4EC"/><ellipse cx="76" cy="82" rx="12" ry="7" fill="#fff"/>' },
];

const shadow = (d, id) => `<path d="${d}" fill="#000" opacity=".3" filter="url(#soft)" transform="translate(7 10)"/>`;
function whole(f, i) {
  if (f.each) return shadow(f.d) + f.each.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="22" fill="url(#f${i})" stroke="${f.c[2]}" stroke-width="2"/>${shine(x - 8, y - 9, 6, 4)}`).join('') + f.top;
  return shadow(f.d) + `<clipPath id="c${i}"><path d="${f.d}"/></clipPath><path d="${f.d}" fill="url(#f${i})"/><g clip-path="url(#c${i})">${f.on || ''}<path d="${f.d}" fill="url(#gloss)"/></g><path d="${f.d}" fill="none" stroke="${f.c[2]}" stroke-width="3"/>${shine(62, 70)}${f.top || ''}`;
}
function half(f, i) {
  const face = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${f.rind}"/><circle cx="${x}" cy="${y}" r="${r - 4}" fill="${f.flesh}"/><circle cx="${x}" cy="${y}" r="5" fill="#F4FFC8"/>`;
  if (f.each) return shadow(f.d) + f.each.map(([x, y]) => `<circle cx="${x + 5}" cy="${y + 6}" r="21" fill="${f.c[2]}"/>${face(x, y, 20)}`).join('');
  // the skin showing behind gives the half its depth, then the wet cut face
  return shadow(f.d) + `<path d="${f.d}" fill="url(#f${i})" stroke="${f.c[2]}" stroke-width="3" transform="translate(9 9)"/><path d="${f.d}" fill="${f.rind}" stroke="${f.c[2]}" stroke-width="2"/>`
    + `<g transform="translate(85 94) scale(.86) translate(-85 -94)"><clipPath id="h${i}"><path d="${f.d}"/></clipPath><path d="${f.d}" fill="${f.flesh}"/><g clip-path="url(#h${i})">${f.cut}<path d="${f.d}" fill="url(#wet)"/></g></g>`;
}
const bomb = () => shadow(circle(85, 98, 58))
  + '<circle cx="85" cy="98" r="62" fill="#FF3B30" opacity=".35" filter="url(#soft)"/>'
  + '<circle cx="85" cy="98" r="56" fill="url(#iron)" stroke="#FF4D4D" stroke-width="6"/>'
  + '<rect x="70" y="30" width="30" height="20" rx="5" fill="url(#cap)" transform="rotate(14 85 40)"/>'
  + '<path d="M90 32Q96 4 122 14" stroke="#C9A46A" stroke-width="7" fill="none" stroke-linecap="round"/>'
  + '<path d="M124 -2l5 12 13 -5 -8 12 11 8 -14 1 -2 13 -8 -11 -11 7 4 -13 -12 -6 13 -3Z" fill="#FFD11A" stroke="#FF6A00" stroke-width="3" stroke-linejoin="round"/>'
  + '<path d="M62 78L108 124M108 78L62 124" stroke="#2A0608" stroke-width="22" stroke-linecap="round"/><path d="M62 78L108 124M108 78L62 124" stroke="#FF4D4D" stroke-width="13" stroke-linecap="round"/>'
  + shine(62, 70, 15, 9);

(async () => {
  let defs = '<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="6"/></filter>'
    + ball('leaf', '#A8E063', '#3FA040', '#1F5B2A') + ball('iron', '#8A87A0', '#2E2B3D', '#0B0912') + ball('cap', '#C9CDD8', '#7A7F8E', '#3B3F4C')
    + '<radialGradient id="gloss" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff" stop-opacity=".18"/><stop offset=".6" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".25"/></radialGradient>'
    + '<linearGradient id="wet" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".35"/><stop offset=".45" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".1"/></linearGradient>';
  FRUIT.forEach((f, i) => { defs += ball('f' + i, ...f.c); });
  const cells = [...FRUIT.map(whole), ...FRUIT.map(half), bomb()];
  const s = cells.map((body, i) => `<svg x="${(i % 6) * C}" y="${Math.floor(i / 6) * C}" width="${C}" height="${C}" viewBox="0 0 ${C} ${C}" overflow="hidden">${body}</svg>`).join('');
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>*{margin:0}svg{display:block}</style><svg width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.screenshot({ path: `${__dirname}/play-fruit.png`, omitBackground: true });
  await browser.close();
})();
