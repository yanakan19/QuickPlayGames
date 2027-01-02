// Draws the Shuffleboard sheet, play-shuffle.png (1024 x 1024, transparent): the
// board in its wooden edge with its lines but no numbers (they change), one green wedge (the left
// inner zone; turned for the others), a puck for each side and a shadow. The
// rectangles must match src/client/Games/Pictures.luau. The board piece is 104
// units: the 100-unit square and the edge; the inner square is 40 units. Run: node play-shuffle.js
const { chromium } = require('playwright');

const cell = (x, y, w, h, body) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" overflow="hidden">${body}</svg>`;
const grad = (id, stops, extra = 'x1="0" y1="0" x2="0" y2="1"', type = 'linear') =>
  `<${type}Gradient id="${id}" ${extra}>${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</${type}Gradient>`;

const noise = (id, f, rgb, k, off, seed = 3) =>
  `<filter id="${id}" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="${f}" numOctaves="3" seed="${seed}"/><feColorMatrix values="0 0 0 0 ${rgb[0]} 0 0 0 0 ${rgb[1]} 0 0 0 0 ${rgb[2]} ${k} 0 0 0 ${off}"/><feComposite in2="SourceGraphic" operator="in"/></filter>`;

// 624 px for 104 units (the 100 of play and 2 of wooden edge each side), the middle at 312
const at = (u) => 312 + u * 6;
function board() {
  let s = '<rect width="624" height="624" rx="14" fill="url(#wood)"/><rect width="624" height="624" rx="14" fill="#000" filter="url(#grain)" opacity=".5"/>';
  s += '<path d="M14 1.5H610" stroke="#F3C58E" stroke-width="3" opacity=".8" stroke-linecap="round"/><path d="M14 622H610" stroke="#3A1F10" stroke-width="4" stroke-linecap="round"/>';
  const felt = 'x="12" y="12" width="600" height="600"';
  s += `<rect ${felt} fill="url(#felt)"/>`;
  // each side's triangles a shade of their own, so they read at a glance
  s += '<path d="M12 12L312 312L612 12Z M12 612L312 312L612 612Z" fill="#fff" opacity=".07"/>';
  s += `<rect ${felt} fill="#000" filter="url(#cloth)" opacity=".55"/><rect ${felt} fill="#000" filter="url(#fleck)" opacity=".2"/>`;
  // the wood casts onto the felt, from the top left
  s += '<path d="M12 612V12H612" fill="none" stroke="#000" stroke-width="16" opacity=".28" filter="url(#soft)"/>';
  const lines = (stroke, extra) => {
    let out = '';
    for (const h of [50, 35, 20]) {
      const i = h === 50 ? 3 : 0;
      out += `<rect x="${at(-h) + i}" y="${at(-h) + i}" width="${h * 12 - i * 2}" height="${h * 12 - i * 2}" fill="none" stroke="${stroke}" ${extra}/>`;
    }
    return out + `<path d="M15 15L609 609M609 15L15 609" fill="none" stroke="${stroke}" ${extra}/>`;
  };
  s += `<g transform="translate(2 3)" opacity=".3">${lines('#0B1C33', 'stroke-width="6"')}</g>` + lines('#F4F6FA', 'stroke-width="5.5" stroke-linejoin="round"');
  // a lamp over the table
  s += `<rect ${felt} fill="url(#lamp)"/><rect ${felt} fill="none" stroke="#2A160B" stroke-width="3"/>`;
  return s;
}
// 240 px for the inner square's 40 units
const wedge = () => '<path d="M3 8 L113 120 L3 232Z" fill="url(#green)"/><path d="M3 8 L113 120 L3 232Z" fill="#000" filter="url(#cloth)" opacity=".4"/>';
// a heavy chrome puck with a coloured cap, seen from just above
const puck = ([light, mid, deep], mark) => '<circle cx="80" cy="80" r="78" fill="url(#side)" stroke="#1D1928" stroke-width="3"/>'
  + '<circle cx="80" cy="75" r="72" fill="url(#rim)"/><circle cx="80" cy="75" r="57" fill="#7C8294"/><circle cx="80" cy="77" r="55" fill="#D8DCE6"/>'
  + `<circle cx="80" cy="75" r="51" fill="url(#cap${mid.slice(1)})" stroke="${deep}" stroke-width="4"/>`
  + (mark === 'round' ? `<circle cx="80" cy="75" r="20" fill="${deep}" stroke="${light}" stroke-width="5"/>`
    : `<rect x="63" y="58" width="34" height="34" rx="5" transform="rotate(45 80 75)" fill="${deep}" stroke="${light}" stroke-width="5"/>`)
  + '<path d="M42 58 A42 42 0 0 1 84 31" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".7"/>'
  + '<path d="M22 92 A61 61 0 0 0 66 134" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".55"/>';
const shadow = () => '<circle cx="80" cy="80" r="78" fill="url(#shade)"/>';

(async () => {
  const sides = { you: ['#8EC2FF', '#2F74E0', '#153F8A'], opp: ['#FFA89C', '#E04A3A', '#8A2015'] };
  let defs = grad('felt', [[0, '#6C9BD6'], [0.6, '#507DB8'], [1, '#365C91']], 'cx=".42" cy=".38" r=".8"', 'radial')
    + grad('green', [[0, '#7BD480'], [1, '#449950']])
    + grad('wood', [[0, '#B9773F'], [0.5, '#8E5328'], [1, '#6B3A1B']], 'x1="0" y1="0" x2="1" y2="1"')
    + grad('lamp', [[0, '#fff', 0.14], [0.55, '#fff', 0], [1, '#000', 0.16]], 'cx=".4" cy=".34" r=".8"', 'radial')
    + grad('rim', [[0, '#FFFFFF'], [0.45, '#D5D9E3'], [0.75, '#F4F6FA'], [1, '#9298AA']], 'x1="0" y1="0" x2="1" y2="1"')
    + grad('side', [[0, '#C3C8D6'], [1, '#555A6C']])
    + grad('shade', [[0.55, '#000', 0.5], [1, '#000', 0]], 'cx=".5" cy=".5" r=".5"', 'radial')
    + noise('cloth', '.8', [0.02, 0.07, 0.16], 1.4, -0.55) + noise('fleck', '.55', [0.85, 0.93, 1], 1.2, -0.65, 9)
    + noise('grain', '.012 .28', [0.14, 0.05, 0.02], 2.4, -0.9, 4)
    + '<filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="5"/></filter>';
  for (const [light, mid, deep] of Object.values(sides)) defs += grad(`cap${mid.slice(1)}`, [[0, light], [0.55, mid], [1, deep]], 'cx=".38" cy=".3" r=".85"', 'radial');
  const s = cell(0, 0, 624, 624, board()) + cell(640, 0, 240, 240, wedge())
    + cell(640, 260, 160, 160, puck(sides.you, 'round')) + cell(816, 260, 160, 160, puck(sides.opp, 'square'))
    + cell(640, 430, 160, 160, shadow());
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>*{margin:0}</style><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.screenshot({ path: `${__dirname}/play-shuffle.png`, omitBackground: true });
  await browser.close();
})();
