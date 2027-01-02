// Draws the Air Hockey sheet, play-airhockey.png (1024 x 1024, transparent): the
// table from above, a mallet for each side and the puck. The rectangles must
// match src/client/Games/Pictures.luau. On the table the playing surface is the
// whole 600 x 960 piece, the rail drawn just inside its edge; yours is the bottom.
// Run: node play-airhockey.js
const { chromium } = require('playwright');

const cell = (x, y, w, h, body) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" overflow="hidden">${body}</svg>`;
const grad = (id, stops, extra = 'x1="0" y1="0" x2="0" y2="1"', type = 'linear') =>
  `<${type}Gradient id="${id}" ${extra}>${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</${type}Gradient>`;

const BLUE = ['#8CC2FF', '#2F74D6', '#163F82'], CORAL = ['#FFAA9F', '#D9483A', '#7F1F15'];

function table() {
  let s = '<rect width="600" height="960" rx="44" fill="url(#ice)"/>';
  for (let y = 30; y < 920; y += 40) for (let x = 30; x < 570; x += 40) s += `<circle cx="${x}" cy="${y + 1}" r="3.4" fill="#fff"/><circle cx="${x}" cy="${y}" r="2.8" fill="#7FA9CF" opacity=".65"/>`;
  s += '<path d="M0 480H600" stroke="#D9483A" stroke-width="7" opacity=".75"/>'
    + '<circle cx="300" cy="480" r="102" fill="none" stroke="#2F74D6" stroke-width="7" opacity=".7"/>'
    + '<circle cx="300" cy="480" r="12" fill="#2F74D6" opacity=".7"/>'
    + '<path d="M144 0 A156 156 0 0 0 456 0 M144 960 A156 156 0 0 1 456 960" fill="none" stroke="#2F74D6" stroke-width="6" opacity=".45"/>';
  // the gloss: two bands of the lamps above, and the far corners in shade
  s += '<path d="M60 0 L250 0 L40 620 L0 640 L0 180Z" fill="#fff" opacity=".28"/><path d="M330 0 L380 0 L90 960 L44 960Z" fill="#fff" opacity=".22"/>';
  s += '<rect width="600" height="960" rx="44" fill="url(#glow)"/>';
  // the rail casts onto the ice, then stands over it: a dark foot, the metal, a bright top
  s += '<rect x="22" y="24" width="566" height="924" rx="34" fill="none" stroke="#163A5C" stroke-width="14" opacity=".3" filter="url(#soft)"/>';
  const ring = (inset, width, stroke) => `<rect x="${inset}" y="${inset}" width="${600 - inset * 2}" height="${960 - inset * 2}" rx="${46 - inset}" fill="none" stroke="${stroke}" stroke-width="${width}"/>`;
  s += ring(10, 20, '#3D3A58') + ring(9, 15, 'url(#rail)') + ring(5, 3, '#F4F3FF') + ring(19, 2, '#242139');
  // the goals: dark slots with a lip in their side's colour
  for (const [y, lip, ly] of [[0, '#D9483A', 13], [938, '#2F74D6', 938]]) {
    s += `<rect x="144" y="${y}" width="312" height="22" rx="7" fill="#141022"/><rect x="144" y="${ly}" width="312" height="9" rx="4" fill="${lip}"/><rect x="150" y="${ly + 1}" width="300" height="2" fill="#fff" opacity=".5"/>`;
  }
  return s;
}

// seen straight from above, everything round one middle so it sits true on the
// spot it stands for: a soft rim of shadow, the side, the top face, then the knob
function mallet([light, mid, deep], square) {
  const knob = (grow, fill, more = '') => square
    ? `<rect x="${69 - grow}" y="${69 - grow}" width="${62 + grow * 2}" height="${62 + grow * 2}" rx="${14 + grow}" fill="${fill}" ${more}/>`
    : `<circle cx="100" cy="100" r="${39 + grow}" fill="${fill}" ${more}/>`;
  return '<circle cx="100" cy="100" r="99" fill="#000" opacity=".22"/>'
    + `<circle cx="100" cy="100" r="95" fill="${deep}" stroke="#1C1233" stroke-width="3"/>`
    + `<circle cx="100" cy="100" r="88" fill="url(#top${square})"/>`
    + `<circle cx="100" cy="100" r="66" fill="${deep}" opacity=".5"/><circle cx="100" cy="100" r="60" fill="${mid}"/>`
    + knob(8, '#000', 'opacity=".22"') + knob(0, `url(#knob${square})`, `stroke="${deep}" stroke-width="5"`)
    + `<path d="M30 74 Q46 30 96 17" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".65"/>`
    + `<ellipse cx="86" cy="83" rx="14" ry="8" fill="#fff" opacity=".7" transform="rotate(-30 86 83)"/>`;
}

const puck = () => '<circle cx="64" cy="68" r="58" fill="#07050D"/><circle cx="64" cy="59" r="58" fill="url(#disc)" stroke="#0C0914" stroke-width="4"/>'
  + '<circle cx="64" cy="59" r="41" fill="url(#disc)" stroke="#FFD84D" stroke-width="7"/>'
  + '<path d="M22 46 Q34 16 66 10" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".45"/>';

(async () => {
  const defs = grad('ice', [[0, '#F6FCFF'], [0.55, '#DFF0FC'], [1, '#C3DDF2']], 'cx=".45" cy=".42" r=".75"', 'radial')
    + grad('glow', [[0.6, '#1B4A75', 0], [1, '#1B4A75', 0.22]], 'cx=".5" cy=".5" r=".72"', 'radial')
    + '<filter id="soft" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="6"/></filter>'
    + grad('top0', [[0, BLUE[0]], [0.55, BLUE[1]], [1, BLUE[2]]], 'cx=".38" cy=".3" r=".85"', 'radial')
    + grad('top1', [[0, CORAL[0]], [0.55, CORAL[1]], [1, CORAL[2]]], 'cx=".38" cy=".3" r=".85"', 'radial')
    + grad('rail', [[0, '#E3E2F0'], [0.3, '#8F8CAB'], [0.55, '#CFCDE2'], [1, '#6B6889']], 'x1="0" y1="0" x2="1" y2="1"')
    + grad('knob0', [[0, BLUE[0]], [1, BLUE[1]]], 'cx=".38" cy=".3" r=".8"', 'radial')
    + grad('knob1', [[0, CORAL[0]], [1, CORAL[1]]], 'cx=".38" cy=".3" r=".8"', 'radial')
    + grad('disc', [[0, '#5A5470'], [1, '#27222F']], 'cx=".38" cy=".3" r=".8"', 'radial');
  const s = cell(0, 0, 600, 960, table()) + cell(620, 0, 200, 200, mallet(BLUE, 0))
    + cell(620, 220, 200, 200, mallet(CORAL, 1)) + cell(620, 440, 128, 128, puck());
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await page.setContent(`<style>*{margin:0}</style><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${s}</svg>`);
  await page.screenshot({ path: `${__dirname}/play-airhockey.png`, omitBackground: true });
  await browser.close();
})();
