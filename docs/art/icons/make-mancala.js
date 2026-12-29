// Draws Mancala's own artwork: mancala-board.png (1024 x 1024, the wood in the left half) and
// mancala-bits.png (1024 x 1024: a carved pit, a carved store and three glass
// pebbles). Everything is made here from seeded noise, light from the top left.
// The rectangles must match src/client/Games/Pictures.luau.
// Run: node make-mancala.js
const { chromium } = require('playwright');

function draw() {
  let seed = 7;
  const rnd = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
  const canvas = (w, h) => Object.assign(document.createElement('canvas'), { width: w, height: h });
  const rounded = (g, x, y, w, h, r) => { g.beginPath(); g.roundRect(x, y, w, h, r); };

  // pale wood: a base, broad bands, then thin wavy grain running up the board
  const wood = (g, w, h) => {
    const base = g.createLinearGradient(0, 0, w, h);
    base.addColorStop(0, '#E9D7AE'); base.addColorStop(0.5, '#DCC594'); base.addColorStop(1, '#CFB481');
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 16; i++) {
      const x = rnd() * w, wide = 10 + rnd() * 50;
      const band = g.createLinearGradient(x, 0, x + wide, 0);
      const tone = rnd() < 0.5 ? '255,240,205' : '165,126,76';
      band.addColorStop(0, `rgba(${tone},0)`); band.addColorStop(0.5, `rgba(${tone},${0.1 + rnd() * 0.16})`); band.addColorStop(1, `rgba(${tone},0)`);
      g.fillStyle = band; g.fillRect(x, 0, wide, h);
    }
    for (let i = 0; i < 150; i++) {
      const x = rnd() * w, sway = 2 + rnd() * 7, turn = 120 + rnd() * 320, phase = rnd() * 6;
      const top = rnd() * h * 0.8, long = h * (0.15 + rnd() * 0.85);
      g.strokeStyle = `rgba(140,101,56,${0.05 + rnd() * 0.17})`;
      g.lineWidth = 0.6 + rnd() * 1.8;
      g.beginPath();
      for (let y = top; y < top + long; y += 8) g.lineTo(x + Math.sin(y / turn + phase) * sway, y);
      g.stroke();
    }
    // a knot near one corner
    for (let r = 26; r > 2; r -= 3) {
      g.strokeStyle = `rgba(128,82,42,${0.5 - r / 70})`; g.lineWidth = 2;
      g.beginPath(); g.ellipse(w * 0.11, h * 0.055, r * 0.55, r * 1.7, 0.12, 0, 7); g.stroke();
    }
    for (let i = 0; i < 9000; i++) {
      g.fillStyle = rnd() < 0.5 ? 'rgba(120,85,45,0.16)' : 'rgba(255,245,220,0.2)';
      g.fillRect(rnd() * w, rnd() * h, 1.2, 1 + rnd() * 3);
    }
  };

  const board = canvas(1024, 1024); // the wood fills the left half
  {
    const g = board.getContext('2d');
    g.save(); rounded(g, 0, 0, 512, 1024, 26); g.clip();
    wood(g, 512, 1024);
    // the bevel: lit on the top left edges, shaded on the bottom right
    g.lineWidth = 12;
    const edge = g.createLinearGradient(0, 0, 512, 1024);
    edge.addColorStop(0, 'rgba(255,248,225,0.85)'); edge.addColorStop(0.45, 'rgba(255,248,225,0.15)');
    edge.addColorStop(0.6, 'rgba(110,76,38,0.2)'); edge.addColorStop(1, 'rgba(95,64,30,0.75)');
    g.strokeStyle = edge; rounded(g, 3, 3, 506, 1018, 24); g.stroke();
    g.restore();
  }

  // A hollow carved into the wood: darker under its top left lip, lit on the far side.
  const hollow = (g, x, y, w, h) => {
    const r = Math.min(w, h) / 2 - 8;
    const shape = () => rounded(g, x + 8, y + 8, w - 16, h - 16, r);
    g.save(); shape(); g.clip();
    const floor = g.createLinearGradient(x, y, x + w * 0.55, y + h);
    floor.addColorStop(0, 'rgba(120,86,46,0.36)'); floor.addColorStop(0.45, 'rgba(160,122,74,0.1)');
    floor.addColorStop(1, 'rgba(255,240,200,0.5)');
    g.fillStyle = floor; g.fillRect(x, y, w, h);
    // the inner shadow: a thick frame outside the hole casting inwards
    g.shadowColor = 'rgba(80,52,22,0.66)'; g.shadowBlur = Math.min(w, h) * 0.13;
    g.shadowOffsetX = Math.min(w, h) * 0.05; g.shadowOffsetY = Math.min(w, h) * 0.08;
    g.beginPath(); g.rect(x - 90, y - 90, w + 180, h + 180); g.roundRect(x + 4, y + 4, w - 8, h - 8, r + 4);
    g.fillStyle = '#000'; g.fill('evenodd');
    g.restore();
    const lip = g.createLinearGradient(x, y, x + w * 0.5, y + h);
    lip.addColorStop(0, 'rgba(105,72,36,0.55)'); lip.addColorStop(0.55, 'rgba(160,125,80,0.15)');
    lip.addColorStop(1, 'rgba(255,250,230,0.95)');
    g.strokeStyle = lip; g.lineWidth = 6; shape(); g.stroke();
  };

  // A glass pebble with the shadow it drops down and to the right.
  const pebble = (g, x, y, dark, mid, light) => {
    const soft = g.createRadialGradient(x + 70, y + 73, 18, x + 70, y + 73, 52);
    soft.addColorStop(0, 'rgba(45,28,10,0.62)'); soft.addColorStop(0.65, 'rgba(45,28,10,0.4)'); soft.addColorStop(1, 'rgba(45,28,10,0)');
    g.fillStyle = soft; g.fillRect(x, y, 128, 128);
    const oval = () => { g.beginPath(); g.ellipse(x + 59, y + 58, 50, 46, 0.5, 0, 7); };
    const body = g.createRadialGradient(x + 47, y + 42, 4, x + 60, y + 60, 56);
    body.addColorStop(0, light); body.addColorStop(0.45, mid); body.addColorStop(1, dark);
    g.fillStyle = body; oval(); g.fill();
    g.save(); oval(); g.clip();
    // light passing through gathers opposite the highlight
    const glow = g.createRadialGradient(x + 74, y + 86, 2, x + 74, y + 86, 34);
    glow.addColorStop(0, 'rgba(255,255,255,0.45)'); glow.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = glow; g.fillRect(x, y, 128, 128);
    g.restore();
    const shine = g.createRadialGradient(x + 42, y + 36, 1, x + 42, y + 36, 21);
    shine.addColorStop(0, 'rgba(255,255,255,0.95)'); shine.addColorStop(0.45, 'rgba(255,255,255,0.55)'); shine.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = shine; g.beginPath(); g.ellipse(x + 43, y + 37, 24, 15, -0.65, 0, 7); g.fill();
  };

  const bits = canvas(1024, 1024);
  {
    const g = bits.getContext('2d');
    hollow(g, 0, 0, 384, 384);
    hollow(g, 0, 400, 960, 360);
    pebble(g, 400, 0, '#122A66', '#3766C9', '#A9C7FF');
    pebble(g, 544, 0, '#0B0D12', '#343943', '#8C929E');
    pebble(g, 688, 0, '#6E747E', '#BCC1C9', '#F6F8FB');
  }
  return [board.toDataURL(), bits.toDataURL()];
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const [board, bits] = await page.evaluate(draw);
  const save = (name, url) => require('fs').writeFileSync(`${__dirname}/${name}.png`, Buffer.from(url.split(',')[1], 'base64'));
  save('mancala-board', board);
  save('mancala-bits', bits);
  await browser.close();
})();
