// Draws the Shuffleboard sheet, play-shuffle.png (1024 x 1024, transparent): the
// board with its lines but no numbers (they change), one green wedge (the left
// inner zone; turned for the others), a puck for each side and a shadow. The
// rectangles must match src/client/Games/Pictures.luau. The board piece is the
// 100-unit square; the inner square is 40 units. Run: node play-shuffle.js
const { chromium } = require('playwright');

const cell = (x, y, w, h, body) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" overflow="hidden">${body}</svg>`;
const grad = (id, stops, extra = 'x1="0" y1="0" x2="0" y2="1"', type = 'linear') =>
  `<${type}Gradient id="${id}" ${extra}>${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</${type}Gradient>`;

// 600 px for 100 units, the middle at 300
const at = (u) => 300 + u * 6;
function board() {
  let s = '<rect width="600" height="600" fill="url(#felt)"/>';
  // each zone a shade of its own side, so the triangles read at a glance
  s += `<path d="M0 0L300 300L600 0Z M0 600L300 300L600 600Z" fill="#fff" opacity=".06"/>`;
  const line = 'fill="none" stroke="#F4F6FA" stroke-width="6" stroke-linejoin="round"';
  for (const h of [50, 35, 20]) s += `<rect x="${at(-h) + (h === 50 ? 3 : 0)}" y="${at(-h) + (h === 50 ? 3 : 0)}" width="${h * 12 - (h === 50 ? 6 : 0)}" height="${h * 12 - (h === 50 ? 6 : 0)}" ${line}/>`;
  s += `<path d="M3 3L597 597M597 3L3 597" ${line}/>`;
  return s;
}
// 240 px for the inner square's 40 units
const wedge = () => '<path d="M3 8 L113 120 L3 232Z" fill="url(#green)"/>';
const puck = ([light, mid, deep], mark) => '<circle cx="80" cy="80" r="78" fill="url(#rim)" stroke="#2A2438" stroke-width="4"/>'
  + `<circle cx="80" cy="80" r="56" fill="url(#cap${mid.slice(1)})" stroke="${deep}" stroke-width="5"/>`
  + (mark === 'round' ? `<circle cx="80" cy="80" r="21" fill="${deep}" stroke="${light}" stroke-width="5"/>`
    : `<rect x="62" y="62" width="36" height="36" rx="5" transform="rotate(45 80 80)" fill="${deep}" stroke="${light}" stroke-width="5"/>`)
  + '<path d="M38 56 A50 50 0 0 1 84 30" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".6"/>';
const shadow = () => '<circle cx="80" cy="80" r="78" fill="url(#shade)"/>';

(async () => {
  const sides = { you: ['#8EC2FF', '#2F74E0', '#153F8A'], opp: ['#FFA89C', '#E04A3A', '#8A2015'] };
  let defs = grad('felt', [[0, '#5F8BC4'], [0.5, '#5681BA'], [1, '#4A72A8']])
    + grad('green', [[0, '#6FC873'], [1, '#55AC5E']])
    + grad('rim', [[0, '#FFFFFF'], [1, '#B9BECD']])
    + grad('shade', [[0.6, '#000', 0.4], [1, '#000', 0]], 'cx=".5" cy=".5" r=".5"', 'radial');
  for (const [light, mid, deep] of Object.values(sides)) defs += grad(`cap${mid.slice(1)}`, [[0, light], [0.55, mid], [1, deep]], 'cx=".38" cy=".3" r=".85"', 'radial');
  const s = cell(0, 0, 600, 600, board()) + cell(612, 0, 240, 240, wedge())
    + cell(612, 260, 160, 160, puck(sides.you, 'round')) + cell(788, 260, 160, 160, puck(sides.opp, 'square'))
    + cell(612, 430, 160, 160, shadow());
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>*{margin:0}</style><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.screenshot({ path: `${__dirname}/play-shuffle.png`, omitBackground: true });
  await browser.close();
})();
