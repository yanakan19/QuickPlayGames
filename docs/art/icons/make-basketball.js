// Draws Basketball's own artwork: basket-court.png (1024 x 1024; the hall and
// wooden floor in the left 788 px) and basket-bits.png (1024 x 1024: ball, its
// light, glass backboard, the two halves of the rim and the net).
// The rectangles must match src/client/Games/Pictures.luau.
// Run: node make-basketball.js
const { chromium } = require('playwright');

function draw() {
  let seed = 11;
  const rnd = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
  const canvas = () => Object.assign(document.createElement('canvas'), { width: 1024, height: 1024 });

  const court = canvas();
  {
    const g = court.getContext('2d');
    const W = 788, H = 1024, U = 7.877; // px per court unit (100 x 130)
    const horizon = 82 * U;
    g.save(); g.beginPath(); g.rect(0, 0, W, H); g.clip();
    const wall = g.createLinearGradient(0, 0, 0, horizon);
    wall.addColorStop(0, '#0B1024'); wall.addColorStop(0.55, '#182247'); wall.addColorStop(1, '#232F5C');
    g.fillStyle = wall; g.fillRect(0, 0, W, horizon);
    // the stands: rows of soft heads, dimmer the higher they are
    for (let row = 0; row < 9; row++) {
      const y = horizon - 230 + row * 22;
      for (let x = (row % 2) * 11; x < W; x += 22) {
        const tones = ['#41528C', '#5A4C7E', '#35607A', '#7A5566', '#4B4F6B'];
        g.globalAlpha = 0.25 + row * 0.05;
        g.fillStyle = tones[Math.floor(rnd() * tones.length)];
        g.beginPath(); g.arc(x + rnd() * 6, y + rnd() * 5, 7, 0, 7); g.fill();
        g.fillRect(x - 8, y + 6, 17, 14);
      }
    }
    g.globalAlpha = 1;
    // lamps and their glow
    for (const x of [W * 0.14, W * 0.38, W * 0.62, W * 0.86]) {
      const glow = g.createRadialGradient(x, 44, 2, x, 44, 110);
      glow.addColorStop(0, 'rgba(255,246,214,0.85)'); glow.addColorStop(0.12, 'rgba(255,246,214,0.28)'); glow.addColorStop(1, 'rgba(255,246,214,0)');
      g.fillStyle = glow; g.fillRect(x - 110, 0, 220, 170);
    }
    g.fillStyle = '#101733'; g.fillRect(0, horizon - 34, W, 34);
    g.fillStyle = '#C8632B'; g.fillRect(0, horizon - 34, W, 4);
    // floorboards running away from the thrower
    const vx = W / 2, vy = horizon - 190;
    const board = (a, b) => {
      g.beginPath();
      g.moveTo(vx + (a - vx) * (horizon - vy) / (H - vy), horizon);
      g.lineTo(vx + (b - vx) * (horizon - vy) / (H - vy), horizon);
      g.lineTo(b, H); g.lineTo(a, H); g.closePath();
    };
    for (let x = -700; x < W + 700; x += 54) {
      const shade = Math.floor(rnd() * 26);
      g.fillStyle = `rgb(${198 + shade},${138 + shade},${76 + shade / 2})`;
      board(x, x + 55); g.fill();
      g.strokeStyle = 'rgba(96,56,22,0.45)'; g.lineWidth = 1.5; board(x, x + 55); g.stroke();
    }
    // the key and the three-point line, seen from behind
    const yAt = (u) => u * U;
    g.fillStyle = 'rgba(36,74,150,0.55)';
    g.beginPath(); g.moveTo(W * 0.36, horizon); g.lineTo(W * 0.64, horizon); g.lineTo(W * 0.74, yAt(106)); g.lineTo(W * 0.26, yAt(106)); g.closePath(); g.fill();
    g.strokeStyle = 'rgba(255,255,255,0.85)'; g.lineWidth = 5; g.stroke();
    g.beginPath(); g.ellipse(W / 2, yAt(106), W * 0.24, yAt(7), 0, 0, 7); g.stroke();
    g.beginPath(); g.ellipse(W / 2, horizon, W * 0.62, yAt(40), 0, 0, Math.PI); g.stroke();
    g.fillStyle = 'rgba(255,255,255,0.85)'; g.fillRect(0, horizon, W, 4);
    const shine = g.createLinearGradient(0, horizon, 0, H);
    shine.addColorStop(0, 'rgba(20,10,30,0.4)'); shine.addColorStop(0.25, 'rgba(255,240,210,0.14)'); shine.addColorStop(1, 'rgba(20,10,30,0.25)');
    g.fillStyle = shine; g.fillRect(0, horizon, W, H - horizon);
    g.restore();
  }

  const bits = canvas();
  {
    const g = bits.getContext('2d');
    // the ball: pebbled orange leather and black seams (its light is separate, so it can spin)
    g.save(); g.beginPath(); g.arc(128, 128, 126, 0, 7); g.clip();
    g.fillStyle = '#E8731F'; g.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 5200; i++) {
      g.fillStyle = rnd() < 0.55 ? 'rgba(110,42,6,0.35)' : 'rgba(255,184,104,0.35)';
      g.beginPath(); g.arc(rnd() * 256, rnd() * 256, 1 + rnd() * 1.3, 0, 7); g.fill();
    }
    g.strokeStyle = '#1B0F0A'; g.lineWidth = 8;
    g.beginPath(); g.moveTo(128, 0); g.lineTo(128, 256); g.stroke();
    g.beginPath(); g.moveTo(0, 128); g.lineTo(256, 128); g.stroke();
    g.beginPath(); g.ellipse(-18, 128, 82, 124, 0, -1.45, 1.45); g.stroke();
    g.beginPath(); g.ellipse(274, 128, 82, 124, 0, Math.PI - 1.45, Math.PI + 1.45); g.stroke();
    g.restore();
    g.strokeStyle = '#1B0F0A'; g.lineWidth = 4; g.beginPath(); g.arc(128, 128, 125, 0, 7); g.stroke();

    // light from the top left, shade round the far side
    const shade = g.createRadialGradient(400 - 44, 82, 8, 400, 128, 140);
    shade.addColorStop(0, 'rgba(255,236,200,0.55)'); shade.addColorStop(0.3, 'rgba(255,220,170,0.08)');
    shade.addColorStop(0.65, 'rgba(60,15,0,0.1)'); shade.addColorStop(1, 'rgba(40,8,0,0.68)');
    g.fillStyle = shade; g.beginPath(); g.arc(400, 128, 127, 0, 7); g.fill();

    // glass backboard (32 x 22 court units)
    g.save(); g.translate(0, 280);
    g.beginPath(); g.roundRect(6, 6, 628, 428, 26);
    const glass = g.createLinearGradient(0, 0, 640, 440);
    glass.addColorStop(0, 'rgba(214,238,255,0.62)'); glass.addColorStop(1, 'rgba(140,186,226,0.38)');
    g.fillStyle = glass; g.fill();
    g.save(); g.clip();
    g.fillStyle = 'rgba(255,255,255,0.28)';
    for (const [x, w] of [[90, 70], [190, 24]]) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x + w, 0); g.lineTo(x + w - 190, 440); g.lineTo(x - 190, 440); g.fill(); }
    g.restore();
    g.strokeStyle = '#F4F7FC'; g.lineWidth = 14; g.beginPath(); g.roundRect(8, 8, 624, 424, 24); g.stroke();
    g.strokeStyle = '#8FA2BE'; g.lineWidth = 3; g.beginPath(); g.roundRect(17, 17, 606, 406, 18); g.stroke();
    g.strokeStyle = '#F26A1B'; g.lineWidth = 13; g.strokeRect(190, 220, 260, 190);
    g.restore();

    // the net (20 x 13): knotted white cord
    g.save(); g.translate(560, 740);
    const top = (i) => 12 + i * 376 / 8, low = (i) => 90 + i * 220 / 8;
    g.strokeStyle = '#F2F4F8'; g.lineWidth = 5; g.lineCap = 'round';
    for (let i = 0; i <= 8; i++) {
      for (const j of [i - 3, i + 3]) {
        if (j < 0 || j > 8) continue;
        g.beginPath(); g.moveTo(top(i), 4); g.quadraticCurveTo((top(i) + low(j)) / 2 + (200 - top(i)) * 0.12, 130, low(j), 252); g.stroke();
      }
    }
    g.beginPath(); g.moveTo(90, 250); g.quadraticCurveTo(200, 262, 310, 250); g.stroke();
    g.restore();

    // the rim (22 x 5 box, 20 across): far half, then near half
    for (const [y, from, to, colour] of [[850, Math.PI, 2 * Math.PI, '#C24E0E'], [740, 0, Math.PI, '#F4701C']]) {
      g.lineCap = 'round';
      g.strokeStyle = colour; g.lineWidth = 18; g.beginPath(); g.ellipse(220, y + 50, 200, 34, 0, from, to); g.stroke();
      g.strokeStyle = 'rgba(255,208,150,0.8)'; g.lineWidth = 5; g.beginPath(); g.ellipse(220, y + 46, 200, 34, 0, from + 0.15, to - 0.15); g.stroke();
    }
  }
  return [court.toDataURL(), bits.toDataURL()];
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const [court, bits] = await page.evaluate(draw);
  const save = (name, url) => require('fs').writeFileSync(`${__dirname}/${name}.png`, Buffer.from(url.split(',')[1], 'base64'));
  save('basket-court', court);
  save('basket-bits', bits);
  await browser.close();
})();
