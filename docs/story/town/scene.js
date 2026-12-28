// Blocky 3D stand-ins for "In this town". window.draw(t) renders the frame at t seconds.
const T = THREE, W = 576, H = 1024;
const renderer = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(W, H);
renderer.shadowMap.enabled = true;
document.body.appendChild(renderer.domElement);
const caption = document.createElement("div");
caption.id = "cap";
document.body.appendChild(caption);
const camera = new T.PerspectiveCamera(48, W / H, 0.1, 300);

const mats = {};
const M = (c) => (mats[c] ||= new T.MeshLambertMaterial({ color: c }));
function add(to, geo, mat, x, y, z) {
  const m = new T.Mesh(geo, typeof mat === "string" ? M(mat) : mat);
  m.position.set(x, y, z);
  m.castShadow = m.receiveShadow = true;
  to.add(m);
  return m;
}
const box = (to, w, h, d, c, x, y, z) => add(to, new T.BoxGeometry(w, h, d), c, x, y, z);
const cyl = (to, a, b, h, c, x, y, z, n = 20) => add(to, new T.CylinderGeometry(a, b, h, n), c, x, y, z);
const ball = (to, r, c, x, y, z) => add(to, new T.SphereGeometry(r, 20, 14), c, x, y, z);
const group = (to, x = 0, y = 0, z = 0) => { const g = new T.Group(); g.position.set(x, y, z); to.add(g); return g; };
function canvas(w, h, paint) {
  const c = document.createElement("canvas");
  c.width = w; c.height = h;
  paint(c.getContext("2d"), w, h);
  const t = new T.CanvasTexture(c);
  t.colorSpace = T.SRGBColorSpace;
  return t;
}
const flat = (tex) => new T.MeshBasicMaterial({ map: tex, transparent: true });
const panel = (to, w, h, tex, x, y, z) => add(to, new T.PlaneGeometry(w, h), flat(tex), x, y, z);
const label = (text, fg, bg, w = 512, h = 128, size = 72) => canvas(w, h, (g) => {
  g.fillStyle = bg; g.fillRect(0, 0, w, h);
  g.fillStyle = fg; g.font = `${size}px L`; g.textAlign = "center"; g.textBaseline = "middle";
  text.split("\n").forEach((s, i, a) => g.fillText(s, w / 2, h / 2 + (i - (a.length - 1) / 2) * size * 1.1));
});

// ---- people ----
const faces = {};
const face = (mood) => (faces[mood] ||= canvas(128, 128, (g) => {
  g.strokeStyle = g.fillStyle = "#24160f"; g.lineWidth = 7; g.lineCap = "round";
  const eye = (x) => { g.beginPath(); g.ellipse(x, 52, 9, mood === "wow" ? 14 : 11, 0, 0, 7); g.fill(); g.fillStyle = "#fff"; g.beginPath(); g.arc(x + 3, 47, 3.5, 0, 7); g.fill(); g.fillStyle = "#24160f"; };
  if (mood === "sleep" || mood === "calm") { [40, 88].forEach((x) => { g.beginPath(); g.arc(x, 50, 10, 0.2, 2.9); g.stroke(); }); } else { eye(40); eye(88); }
  g.beginPath();
  if (mood === "happy" || mood === "calm") g.arc(64, 72, 22, 0.35, 2.8);
  else if (mood === "wow") g.ellipse(64, 93, 11, 15, 0, 0, 7);
  else if (mood === "sad") g.arc(64, 108, 20, 3.7, 5.75);
  else if (mood === "flat" || mood === "sleep") { g.moveTo(48, 90); g.lineTo(80, 90); }
  else { g.moveTo(30, 32); g.lineTo(54, 40); g.moveTo(98, 32); g.lineTo(74, 40); g.moveTo(48, 90); g.lineTo(80, 88); }
  g.stroke();
}));
function person(to, o) {
  const p = group(to, o.x || 0, o.y || 0, o.z || 0);
  p.rotation.y = o.ry || 0;
  const skin = o.skin || "#f0b98a", shirt = o.shirt || "#2f7fe0", legs = o.legs || "#2b3a67", hair = o.hair || "#7a4a22";
  const body = group(p, 0, 0, 0);
  p.legs = [-0.27, 0.27].map((x) => { const l = group(body, x, 1.0, 0); box(l, 0.5, 1.0, 0.55, legs, 0, -0.5, 0); box(l, 0.54, 0.18, 0.66, "#e84a3c", 0, -0.94, 0.05); if (o.sit) l.rotation.x = -1.5; return l; });
  box(body, 1.15, 1.15, 0.62, shirt, 0, 1.6, 0);
  if (o.badge !== false) panel(body, 0.55, 0.55, canvas(64, 64, (g) => { g.fillStyle = o.badge || "#ffd23f"; g.font = "60px L"; g.textAlign = "center"; g.fillText("★", 32, 54); }), 0, 1.68, 0.32);
  p.arms = [-1, 1].map((s) => { const a = group(body, s * 0.8, 2.05, 0); box(a, 0.42, 0.62, 0.48, shirt, 0, -0.18, 0); box(a, 0.4, 0.55, 0.46, skin, 0, -0.76, 0); return a; });
  const head = group(body, 0, 2.62, 0);
  p.head = head;
  cyl(head, 0.46, 0.46, 0.8, skin, 0, 0, 0, 24);
  p.face = add(head, new T.CylinderGeometry(0.465, 0.465, 0.78, 24, 1, true, -0.95, 1.9), flat(face(o.mood || "happy")), 0, 0, 0);
  p.face.castShadow = false;
  const cap = group(head, 0, 0.42, -0.03);
  if (o.style === "bun") { cyl(cap, 0.52, 0.52, 0.3, hair, 0, 0, 0); ball(cap, 0.3, hair, 0, 0.3, -0.1); }
  else if (o.style === "cap") { cyl(cap, 0.52, 0.52, 0.28, hair, 0, 0.02, 0); box(cap, 0.7, 0.08, 0.4, hair, 0, -0.08, 0.55); }
  else if (o.style === "long") { cyl(cap, 0.53, 0.53, 0.32, hair, 0, 0, 0); box(cap, 0.95, 0.9, 0.3, hair, 0, -0.45, -0.38); }
  else { cyl(cap, 0.52, 0.52, 0.24, hair, 0, -0.02, 0); [-0.3, 0, 0.3].forEach((x, i) => { const s = cyl(cap, 0, 0.22, 0.42, hair, x, 0.2, 0.1 - i * 0.05, 6); s.rotation.z = -x; }); }
  if (o.beard) { box(head, 0.62, 0.5, 0.16, "#fff", 0, -0.42, 0.44); box(head, 0.36, 0.35, 0.12, "#fff", 0, -0.78, 0.44); }
  p.mood = (m) => (p.face.material.map = face(m));
  p.wins = (n) => {
    if (p.pillN === n) return;
    p.pillN = n;
    if (!p.pill) { p.pill = new T.Sprite(new T.SpriteMaterial({ depthTest: false })); p.pill.position.y = 3.85; p.pill.renderOrder = 5; p.add(p.pill); }
    const text = "🏆 " + n.toLocaleString("en-US");
    const w = 90 + text.length * 34;
    p.pill.material.map = canvas(w, 92, (g) => { g.fillStyle = "rgba(28,24,40,.86)"; g.beginPath(); g.roundRect(0, 0, w, 92, 46); g.fill(); g.fillStyle = "#fff"; g.font = "56px L"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillText(text, w / 2, 50); });
    p.pill.scale.set(w / 150, 92 / 150, 1);
  };
  if (o.wins !== undefined) p.wins(o.wins);
  return p;
}

// ---- places ----
function stage(top, bottom) {
  const s = new T.Scene();
  s.background = canvas(8, 256, (g) => { const d = g.createLinearGradient(0, 0, 0, 256); d.addColorStop(0, top); d.addColorStop(1, bottom); g.fillStyle = d; g.fillRect(0, 0, 8, 256); });
  s.add(new T.HemisphereLight("#ffffff", "#8a7a66", 1.9));
  const sun = new T.DirectionalLight("#fff3d6", 1.6);
  sun.position.set(6, 14, 9);
  sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -18, right: 18, top: 18, bottom: -18 });
  sun.shadow.mapSize.set(1024, 1024);
  s.add(sun);
  return s;
}
function town(dusk) {
  const s = stage(dusk ? "#5b4a9e" : "#2f86e8", dusk ? "#ffb27a" : "#cfeaff");
  box(s, 60, 0.2, 90, "#cfc8bd", 0, -0.1, -30);
  for (let z = 8; z > -40; z -= 1.3) for (const x of [-1, 0, 1]) box(s, 0.95, 0.03, 1.22, (Math.round(z * 3) + x) & 1 ? "#b9503c" : "#a8432f", x * 1.0, 0.015, z);
  const walls = ["#f3b3c6", "#ffe39a", "#a9dcf2", "#c8eaa8", "#d9c2f0"], roofs = ["#8a5cb8", "#c9603f", "#3f7cb0"];
  for (let i = 0; i < 9; i++) for (const side of [-1, 1]) {
    const z = 2 - i * 5, x = side * 8, h = 5 + ((i * 7 + side + 9) % 3);
    box(s, 3, h, 4.6, walls[(i * 2 + (side + 1)) % 5], x, h / 2, z);
    box(s, 3.4, 0.5, 5, roofs[(i + (side + 1)) % 3], x, h + 0.25, z);
    for (let a = 0; a < 3; a++) for (let b = 0; b < 2; b++) { box(s, 0.1, 1, 0.8, "#fff", x - side * 1.52, 1.4 + b * 1.9, z - 1.4 + a * 1.4); box(s, 0.12, 0.8, 0.6, "#5aa0d8", x - side * 1.54, 1.4 + b * 1.9, z - 1.4 + a * 1.4); }
    if (i % 2 === 0) { cyl(s, 0.18, 0.22, 1.2, "#8a5a32", side * 5.4, 0.6, z - 2.4); ball(s, 0.95, "#4fae4a", side * 5.4, 1.9, z - 2.4); }
  }
  const flags = ["#ff5d5d", "#ffd23f", "#4fc36b", "#4aa8ff", "#c77dff"];
  for (let z = -3; z > -34; z -= 7) for (let i = 0; i < 17; i++) { const x = -6.4 + i * 0.8, y = 6.2 - Math.sin((i / 16) * Math.PI) * 0.9; const f = cyl(s, 0.28, 0, 0.5, flags[i % 5], x, y, z, 3); f.castShadow = false; f.name = "flag"; }
  for (const [x, y, z] of [[-9, 16, -40], [7, 19, -50], [1, 13, -60]]) for (const [dx, r] of [[0, 2], [2, 1.4], [-2, 1.3]]) { const c = ball(s, r, new T.MeshBasicMaterial({ color: dusk ? "#ffd9c9" : "#fff" }), x + dx, y, z); c.castShadow = false; }
  return s;
}
function room(wall, stripe, floor) {
  const s = stage("#fff6e6", "#fff6e6");
  const paper = canvas(256, 256, (g) => { g.fillStyle = wall; g.fillRect(0, 0, 256, 256); g.fillStyle = stripe; for (let x = 0; x < 256; x += 32) g.fillRect(x, 0, 14, 256); });
  const wm = new T.MeshLambertMaterial({ map: paper });
  box(s, 16, 10, 0.3, wm, 0, 5, -5); box(s, 0.3, 10, 16, wm, -6, 5, 1); box(s, 0.3, 10, 16, wm, 6, 5, 1);
  for (let x = -6; x < 6; x++) box(s, 0.97, 0.2, 16, x & 1 ? floor : "#d99a5b", x + 0.5, -0.1, 1);
  box(s, 2.6, 2.2, 0.15, "#fff", 2.6, 4.4, -4.8); box(s, 2.3, 1.9, 0.16, "#8fd0ff", 2.6, 4.4, -4.79);
  box(s, 0.4, 2.6, 0.3, "#ffc02e", 1.1, 4.4, -4.6); box(s, 0.4, 2.6, 0.3, "#ffc02e", 4.1, 4.4, -4.6);
  cyl(s, 0.6, 0.6, 0.15, "#fff", -2.6, 5.2, -4.8).rotation.x = Math.PI / 2; box(s, 0.07, 0.4, 0.05, "#222", -2.6, 5.35, -4.7); box(s, 0.3, 0.07, 0.05, "#222", -2.48, 5.2, -4.7);
  return s;
}
function table(s, x, z, w = 3, d = 1.8) {
  const g = group(s, x, 0, z);
  box(g, w, 0.18, d, "#c98a4b", 0, 1.3, 0);
  for (const a of [-1, 1]) for (const b of [-1, 1]) box(g, 0.16, 1.3, 0.16, "#a86d36", a * (w / 2 - 0.2), 0.65, b * (d / 2 - 0.2));
  return g;
}
const boardTex = canvas(256, 256, (g) => { for (let a = 0; a < 8; a++) for (let b = 0; b < 8; b++) { g.fillStyle = (a + b) & 1 ? "#4f9a5a" : "#f2f0d8"; g.fillRect(a * 32, b * 32, 32, 32); } });
function chess(to, x, y, z, size) {
  const g = group(to, x, y, z), c = size / 8;
  box(g, size + 0.1, 0.08, size + 0.1, "#6b4426", 0, 0, 0);
  const top = panel(g, size, size, boardTex, 0, 0.045, 0); top.rotation.x = -Math.PI / 2;
  g.pieces = [];
  for (const row of [0, 1, 6, 7]) for (let col = 0; col < 8; col++) {
    const col3 = row < 2 ? "#2b2b33" : "#fafafa";
    const p = group(g, (col - 3.5) * c, 0.05, (row - 3.5) * c);
    cyl(p, c * 0.18, c * 0.32, c * 0.7, col3, 0, c * 0.35, 0, 10); ball(p, c * (row === 0 || row === 7 ? 0.28 : 0.2), col3, 0, c * 0.8, 0);
    g.pieces.push(p);
  }
  return g;
}
function cups(to, x, y, z) {
  const g = group(to, x, y, z);
  [[-0.42, 0], [0, 0], [0.42, 0], [-0.21, -0.38], [0.21, -0.38], [0, -0.76]].forEach(([a, b]) => { cyl(g, 0.19, 0.13, 0.42, "#e8423c", a, 0.21, b); cyl(g, 0.2, 0.2, 0.04, "#fff", a, 0.43, b); });
  return g;
}
const gameTex = (kind) => canvas(256, 448, (g) => {
  g.fillStyle = "#3b2a6e"; g.fillRect(0, 0, 256, 448);
  g.fillStyle = "#fff"; g.font = "34px L"; g.textAlign = "center";
  if (kind === "rematch") { g.fillText("Game over", 128, 120); g.fillStyle = "#ff4f7a"; g.beginPath(); g.roundRect(28, 230, 200, 90, 45); g.fill(); g.fillStyle = "#fff"; g.font = "42px L"; g.fillText("REMATCH", 128, 290); }
  else if (kind === "good") { g.fillText("Four in a Row", 128, 50); for (let a = 0; a < 6; a++) for (let b = 0; b < 7; b++) { g.fillStyle = a + b > 5 && a > 1 ? ((a * b) % 3 ? "#ff6b5d" : "#ffd23f") : (a === 5 ? "#4aa8ff" : "#241a48"); g.beginPath(); g.arc(30 + a * 39, 110 + b * 42, 17, 0, 7); g.fill(); } g.fillStyle = "#7dffb0"; g.font = "44px L"; g.fillText("YOU WIN!", 128, 420); }
  else { g.fillText("My game", 128, 50); g.fillStyle = "#ff8a80"; g.font = "110px L"; g.fillText("0", 128, 240); g.font = "38px L"; g.fillText("wins", 128, 290); g.fillText("Loss Loss Loss", 128, 380); }
});
function phone(to, x, y, z, kind, k = 1) { const g = group(to, x, y, z); box(g, 1.0 * k, 1.75 * k, 0.12, "#17131f", 0, 0, 0); g.screen = panel(g, 0.9 * k, 1.62 * k, gameTex(kind), 0, 0, 0.07); return g; }
function hall() {
  const s = stage("#f6dfae", "#f6dfae");
  for (let x = -7; x < 7; x += 2) for (let z = -9; z < 8; z += 2) box(s, 1.94, 0.2, 1.94, (x + z) & 2 ? "#eddc8c" : "#f4e69c", x + 1, -0.1, z + 1);
  box(s, 15, 9, 0.3, "#f7efdc", 0, 4.5, -8); box(s, 0.3, 9, 18, "#f7efdc", -7, 4.5, 0); box(s, 0.3, 9, 18, "#f7efdc", 7, 4.5, 0);
  for (let x = -7; x <= 7; x += 3.5) box(s, 0.35, 9, 0.35, "#6b3f22", x, 4.5, -7.8);
  for (const y of [1.3, 6.4]) box(s, 14, 0.3, 0.3, "#6b3f22", 0, y, -7.75);
  [["A\nI\nM", -4.6], ["P\nL\nA\nN", 0], ["W\nA\nI\nT", 4.6]].forEach(([t, x]) => panel(s, 1.3, 4.4, label(t, "#2a1a10", "#fffaf0", 128, 432, 72), x, 3.8, -7.55));
  for (const x of [-4, 4]) for (const z of [-4, 1]) { ball(s, 0.55, "#e8423c", x, 6.3, z).scale.y = 1.25; box(s, 0.04, 2, 0.04, "#333", x, 7.6, z); }
  for (const [x, z, c] of [[-5.6, -5, "#4aa8ff"], [-5.6, -2, "#ff6b9d"], [5.6, -5, "#4fc36b"], [5.6, -2, "#ffb02e"]]) { const a = group(s, x, 0, z); a.rotation.y = x < 0 ? Math.PI / 2 : -Math.PI / 2; box(a, 1.6, 3, 1, c, 0, 1.5, 0); panel(a, 1.2, 1.1, gameTex("good"), 0, 2.1, 0.51); box(a, 1.4, 0.15, 0.5, "#222", 0, 1.35, 0.65); }
  return s;
}
function arcadeFront(s, name) {
  const g = group(s, 0, 0, -9);
  box(g, 9, 4.2, 2, "#7a4a2a", 0, 2.1, 0);
  for (let x = -3.4; x <= 3.4; x += 1.7) box(g, 1.3, 2.6, 0.1, "#ffe9b0", x, 1.5, 1.02);
  box(g, 1.8, 3, 0.15, "#fff3c4", 0, 1.5, 1.05);
  for (const [w, y] of [[11, 4.5], [8, 5.3], [4.5, 6.1]]) box(g, w, 0.7, 3, "#4a2c1c", 0, y, 0);
  panel(g, 6.4, 1.15, label(name, "#ffd23f", "#2a170d", 768, 138, 80), 0, 4.15, 1.62);
  for (const x of [-4.2, 4.2]) ball(g, 0.5, new T.MeshBasicMaterial({ color: "#ff5a3c" }), x, 3.4, 1.4);
  return g;
}
const crowdLooks = [["#35b36b", "#222", "cap"], ["#ff8a2a", "#5a3a20", "spike"], ["#c94fd8", "#d9622b", "long"], ["#e5484d", "#222", "bun"], ["#444a58", "#c9a15a", "spike"]];
const extra = (s, i, o) => { const [shirt, hair, style] = crowdLooks[i % 5]; return person(s, { shirt, hair, style, badge: false, ...o }); };
const MILO = { shirt: "#2f7fe0", hair: "#7a4a22" };
const MAIL = { shirt: "#1f57b8", legs: "#1b2745", hair: "#1f57b8", style: "cap", badge: "#fff" };
const NAN = { shirt: "#f08fc0", legs: "#c96aa0", hair: "#f4f4f8", style: "bun", badge: false };
const OLD = { shirt: "#3d3848", legs: "#2b2733", hair: "#fff", style: "bun", badge: false, mood: "calm" };
const GI = { shirt: "#fbfbf4", legs: "#f1f1e8", hair: "#7a4a22", badge: false };

// ---- the film ----
const L = (a, b, u) => a.map((v, i) => v + (b[i] - v) * u);
const E = (u) => Math.min(1, Math.max(0, u));
const S = (u) => { u = E(u); return u * u * (3 - 2 * u); };
// a scene: { s, shots: [[word number it starts on, eye from, eye to, look from, look to]], tick(u, t, word) }
const film = {
  street() {
    const s = town();
    const milo = person(s, { ...MILO, z: 0, mood: "flat", wins: 0 });
    const mail = person(s, { ...MAIL, x: 2.3, z: -5, ry: -0.3, wins: 39 });
    const others = [[-3.2, -3, 120], [3.4, -9, 85], [-3, -11, 210], [0.8, -15, 64], [-3.6, -18, 300]].map(([x, z, n], i) => { const p = extra(s, i, { x, z, ry: -x * 0.1, wins: n }); phone(p, 0.55, 1.6, 0.75, "good", 0.45).rotation.y = 3.14; p.arms[1].rotation.x = -1.4; return p; });
    return { s, shots: [[0, [0, 3.6, 11], [0, 3.2, 7.5], [0, 2.4, -4], [0, 2.4, -4]], [8, [0.4, 3, 5.5], [0.2, 2.8, 4.6], [0, 2.4, 0], [0, 2.5, 0]], [10, [-0.5, 2.2, 0], [0, 2.4, -0.6], [2.3, 2.8, -5], [2.3, 3, -5]]],
      tick(u, t, w) { if (w >= 14) mail.wins(40); mail.arms[1].rotation.z = w >= 14 ? 2.5 : 0; others.forEach((p, i) => (p.position.y = Math.abs(Math.sin(t * 4 + i)) * 0.08)); milo.mood(w >= 8 ? "sad" : "flat"); } };
  },
  grandma() {
    const s = room("#cfe6cf", "#bfdcc0", "#e2a868");
    const nan = person(s, { ...NAN, x: 0, z: -0.5, wins: 200 });
    table(s, 0, 1.0, 2.6, 1.4); chess(s, 0, 1.43, 1.0, 1.2);
    cyl(s, 0.9, 0.9, 0.12, new T.MeshBasicMaterial({ color: "#fff" }), -2.2, 3, -1.5, 30).rotation.x = Math.PI / 2; cyl(s, 0.7, 0.7, 0.14, "#cfe6cf", -2.2, 3, -1.49, 30).rotation.x = Math.PI / 2; box(s, 0.1, 2.3, 0.1, "#333", -2.2, 1.1, -1.5);
    return { s, shots: [[0, [0, 3.6, 7], [0, 3.4, 5.6], [0, 2.4, 0], [0, 2.4, 0]], [8, [2.4, 3.6, 3.4], [1.6, 3.2, 3], [0, 1.8, 0.4], [0, 1.9, 0.4]]],
      tick(u, t) { nan.arms[1].rotation.x = -0.9 - Math.max(0, Math.sin(t * 5)) * 0.5; nan.arms[0].rotation.x = -0.5; } };
  },
  brother() {
    const s = room("#e3e0f2", "#d5d1ec", "#e8b070");
    const kid = person(s, { shirt: "#ff5a3c", hair: "#c9702a", style: "long", sit: true, y: -0.1, z: -0.6, mood: "flat", wins: 41 });
    kid.scale.setScalar(0.8);
    box(s, 4.5, 0.9, 1.4, "#3f9be0", 0, 0.45, -2); box(s, 4.5, 1.6, 0.4, "#3f9be0", 0, 1.3, -2.7);
    table(s, 0, 0.9, 2.2, 1.0).scale.y = 0.7; phone(s, 0, 1.35, 0.8, "good", 0.55).rotation.x = -0.4;
    return { s, shots: [[0, [1, 3.4, 8], [0.3, 3, 5.5], [0, 1.9, 0], [0, 2.1, -0.4]]],
      tick(u, t, w) { kid.wins(w < 6 ? 41 : Math.round(41 + 57 * S(u * 2 - 0.7))); kid.arms.forEach((a, i) => (a.rotation.x = -1.1 - Math.abs(Math.sin(t * 9 + i)) * 0.15)); } };
  },
  dog() {
    const s = room("#e3e0f2", "#d5d1ec", "#e8b070");
    box(s, 2.6, 0.35, 2.0, "#f5b915", 0, 0.18, 0); box(s, 2.2, 0.2, 1.6, "#ffd23f", 0, 0.44, 0);
    const cat = group(s, 0, 0.55, 0);
    ball(cat, 0.75, "#f2973a", 0, 0.45, -0.2).scale.set(1.2, 0.75, 1);
    const head = group(cat, 0.25, 0.65, 0.55);
    ball(head, 0.55, "#f2973a", 0, 0, 0); ball(head, 0.28, "#fff", 0, -0.18, 0.36);
    for (const x of [-0.3, 0.3]) cyl(head, 0, 0.2, 0.38, "#f2973a", x, 0.5, 0, 4);
    panel(head, 0.8, 0.8, face("sleep"), 0, 0.04, 0.66);
    cyl(s, 0.35, 0.18, 0.5, "#ffc61a", -1.6, 1.0, 0); cyl(s, 0.07, 0.07, 0.4, "#ffc61a", -1.6, 0.6, 0); box(s, 0.6, 0.4, 0.6, "#6b4426", -1.6, 0.2, 0);
    const z = panel(s, 0.8, 0.8, label("z", "#4a6bd8", "rgba(0,0,0,0)", 128, 128, 110), 1.2, 2.2, 0.5);
    return { s, shots: [[0, [-1, 2.8, 6.5], [-0.6, 2.4, 5], [-0.4, 0.9, 0], [-0.2, 1, 0]], [8, [1.2, 2, 3.2], [0.8, 1.8, 2.8], [0.2, 1.1, 0.2], [0.2, 1.2, 0.3]]],
      tick(u, t) { cat.scale.y = 1 + Math.sin(t * 3) * 0.04; z.position.y = 2 + ((t * 0.6) % 1); } };
  },
  dinner() {
    const s = room("#ffe1b0", "#ffd99c", "#cf8d4f");
    const t0 = table(s, 0, 0, 5, 2.4);
    for (const x of [-1.6, 0, 1.6]) { cyl(t0, 0.45, 0.45, 0.06, "#fff", x, 1.43, 0.4); ball(t0, 0.18, "#e8a23c", x, 1.52, 0.4); }
    const seat = (o, x, z, ry) => { const p = person(s, { ...o, x, z, ry, sit: true, y: 0.1 }); phone(p, 0.35, 1.9, 0.75, "good", 0.45).rotation.y = 3.14; p.arms[1].rotation.x = -1.7; return p; };
    const dad = seat({ shirt: "#35b36b", hair: "#3a2a20", mood: "flat", wins: 75 }, -1.5, -1.6, 0.1);
    const mum = seat({ shirt: "#c94fd8", hair: "#a85a2a", style: "long", mood: "flat", wins: 90 }, 1.5, -1.6, -0.1);
    seat({ ...NAN, wins: 200 }, -3.2, 0, 1.57); seat({ ...MILO, mood: "sad", wins: 0 }, 3.2, 0, -1.57);
    return { s, shots: [[0, [0, 5, 10], [0, 4.4, 8.5], [0, 1.9, -0.5], [0, 1.9, -0.5]], [9, [-0.6, 3.2, 3.6], [-0.9, 3.1, 3.2], [-1.5, 2.7, -1.6], [-1.5, 2.7, -1.6]], [17, [0.6, 3.2, 3.6], [0.9, 3.1, 3.2], [1.5, 2.7, -1.6], [1.5, 2.7, -1.6]]],
      tick(u, t, w) { dad.mood(w >= 14 && w < 17 ? "sad" : "flat"); mum.mood(w >= 20 ? "happy" : "flat"); } };
  },
  desk() {
    const s = room("#bcd8fb", "#aacbf6", "#e2a868");
    const milo = person(s, { ...MILO, sit: true, y: 0.05, z: -1.4, mood: "flat" });
    table(s, 0, 0.1, 3.4, 1.8);
    const board = chess(s, 0, 1.43, 0.1, 1.6);
    cyl(s, 0.25, 0.35, 0.5, "#ffd23f", -1.4, 1.95, -0.3);
    return { s, shots: [[0, [3.5, 4, 5], [2.6, 3.6, 4.4], [0, 2, -0.6], [0, 2, -0.6]], [12, [0, 4.6, 3], [0, 3.8, 2.4], [0, 1.4, 0], [0, 1.4, 0.1]], [21, [-2.4, 3.4, 4.4], [-1.6, 3.2, 3.8], [0, 2.3, -0.8], [0, 2.4, -0.8]]],
      tick(u, t, w) { const p = board.pieces[11]; p.position.z = -0.5 + 0.4 * S((u - 0.75) * 8); milo.arms[1].rotation.x = -0.6 - 0.7 * S((u - 0.65) * 8); milo.mood(w >= 21 ? "angry" : "flat"); milo.head.rotation.z = Math.sin(t * 1.3) * 0.08; } };
  },
  first() {
    const s = room("#bcd8fb", "#aacbf6", "#e2a868");
    const milo = person(s, { ...MILO, x: 0, z: -1, mood: "happy", wins: 0 });
    table(s, 0, 0.6, 3.4, 1.8);
    const ph = phone(s, -1.1, 2.2, 0.6, "zero", 0.8);
    const mine = cups(s, 0.9, 1.4, 0.9);
    const b = ball(s, 0.13, "#fff", 0, 2.6, -0.4);
    return { s, shots: [[0, [0, 3.6, 7], [0, 3.4, 6], [0, 2.3, 0], [0, 2.3, 0]], [5, [-1.1, 2.6, 3.4], [-1.1, 2.4, 3], [-1.1, 2.2, 0.6], [-1.1, 2.2, 0.6]], [15, [3, 3.6, 4.6], [2.6, 3.4, 4], [0.4, 2, 0], [0.5, 1.9, 0.2]]],
      tick(u, t, w) { ph.visible = w < 15; b.visible = mine.visible = w >= 15; const k = E((u - 0.68) * 5); b.position.set(0.9 * k, 2.6 - 1.0 * k + Math.sin(k * 3.14) * 1.1, -0.4 + 1.2 * k); milo.mood(w >= 23 ? "wow" : w >= 6 ? "sad" : "happy"); milo.arms[1].rotation.x = w >= 15 && w < 23 ? -1.6 : 0; } };
  },
  compare() {
    const s = room("#bcd8fb", "#aacbf6", "#e2a868");
    const a = phone(s, -0.95, 2.6, 0, "good", 1.5), b = phone(s, 0.95, 2.6, 0, "zero", 1.5);
    table(s, 0, -0.2, 4.4, 1.4).position.y = -0.1;
    return { s, shots: [[0, [0, 3.2, 8], [0, 2.9, 6.8], [0, 2.4, 0], [0, 2.5, 0]], [12, [-0.9, 2.7, 4], [-0.9, 2.7, 3.6], [-0.95, 2.6, 0], [-0.95, 2.6, 0]], [17, [0.9, 2.7, 4], [0.9, 2.7, 3.6], [0.95, 2.6, 0], [0.95, 2.6, 0]]],
      tick(u, t, w) { b.rotation.z = w >= 17 ? Math.sin(t * 18) * 0.03 - 0.08 : 0; a.scale.setScalar(w >= 12 && w < 17 ? 1.05 + Math.sin(t * 8) * 0.02 : 1); } };
  },
  ask() {
    const s = town(true);
    arcadeFront(s, "ARCADE").position.z = -22;
    const milo = person(s, { ...MILO, z: -2, ry: 0, mood: "happy", wins: 0 });
    const mail = person(s, { ...MAIL, x: -2.2, z: -3, ry: 0.5, mood: "flat", wins: 40 });
    const nan = person(s, { ...NAN, x: 2.2, z: -3, ry: -0.5, mood: "flat", wins: 200 });
    return { s, shots: [[0, [0, 3.4, 6.5], [0, 3.2, 5.5], [0, 2.3, -2], [0, 2.3, -2]], [13, [0.8, 3.6, 2.5], [0.4, 3.6, 0.5], [0, 2.6, -8], [0, 2.8, -20]]],
      tick(u, t, w) { const point = S((w - 11) / 2); mail.arms[1].rotation.x = -1.6 * point; nan.arms[0].rotation.x = -1.6 * point; mail.rotation.y = 0.5 + 2.4 * point; nan.rotation.y = -0.5 - 2.4 * point; milo.rotation.y = w >= 13 ? Math.PI : Math.sin(t * 2) * 0.4; milo.position.x = w >= 13 ? -1.5 : 0; if (w >= 13) milo.position.z = -2 - 3 * S((u - 0.6) * 2.5); } };
  },
  master() {
    const s = hall();
    const old = person(s, { ...OLD, x: 0.9, z: -2.6, ry: -0.6, beard: true, sit: true });
    cyl(s, 1.1, 1.2, 0.5, "#8a2f2a", 0.9, 0.25, -2.6);
    const milo = person(s, { ...MILO, x: -1.3, z: -0.4, ry: 2.4, mood: "flat", wins: 0 });
    const ph = phone(s, -0.6, 2.0, -1.1, "zero", 0.55); ph.rotation.y = 2.4 + Math.PI;
    extra(s, 1, { x: -4, z: -5, ry: 0.8 }); extra(s, 3, { x: 4.2, z: -6, ry: -0.8 });
    return { s, shots: [[0, [2.5, 5.5, 9], [1.5, 4.6, 6.5], [0, 2, -2], [0, 2, -2]], [8, [-2.6, 3.6, 2.4], [-2, 3.2, 1.6], [0.6, 2.4, -2.4], [0.8, 2.5, -2.6]], [15, [-0.6, 2.8, 0], [-0.2, 2.8, -0.5], [0.9, 2.6, -2.6], [0.9, 2.7, -2.6]], [27, [-4.5, 4.5, 4], [-3.5, 4, 3], [0, 2, -2], [0, 2, -2]]],
      tick(u, t, w) { old.mood(w >= 15 ? "happy" : "calm"); old.head.rotation.x = w >= 8 && w < 15 ? Math.sin(t * 2) * 0.08 + 0.1 : 0; milo.mood(w >= 27 ? "wow" : "flat"); } };
  },
  lessons() {
    const s = hall();
    const old = person(s, { ...OLD, x: 1.5, z: -2.5, ry: -0.5, beard: true });
    const milo = person(s, { ...GI, x: -1.4, z: -0.8, ry: 0.5, mood: "flat", wins: 0 });
    const t0 = table(s, 0.2, 0.6, 2.6, 3); cups(t0, 0, 1.4, -0.6);
    const b = ball(s, 0.14, "#fff", -1, 2.4, -0.4);
    const big = group(s, 0, 0, -3.5); chess(big, 0, 3, 0, 3).rotation.x = 1.3;
    return { s, shots: [[0, [-3, 4.4, 6], [-2.2, 3.8, 5], [0, 2, -0.6], [0, 2, -0.6]], [4, [0.2, 3.4, 4.6], [0.2, 2.9, 3.8], [0.2, 1.8, 0], [0.2, 1.7, -0.4]], [15, [0, 4, 4.5], [0, 3.8, 3.2], [0, 2.8, -3.5], [0, 2.9, -3.5]]],
      tick(u, t, w) { const k = E((t % 1.6) / 1.0); b.visible = w < 15; b.position.set(-1 + 1.2 * k, 2.4 - 0.6 * k + Math.sin(k * 3.14) * 1.2, -0.4 + 0.5 * k); milo.arms[1].rotation.x = -2 + k; big.visible = w >= 15; old.arms[0].rotation.x = -1.3 - Math.sin(t * 4) * 0.2; } };
  },
  secrets() {
    const s = hall();
    person(s, { ...OLD, x: -1.6, z: -2, ry: 0.5, beard: true });
    const milo = person(s, { ...GI, x: 1.4, z: -1.6, ry: -0.4, mood: "flat", wins: 0 });
    const t0 = table(s, 0, 0.8, 3.2, 2.2);
    box(t0, 2.8, 0.04, 1.8, "#2f9e68", 0, 1.42, 0); for (const x of [-1.45, 1.45]) box(t0, 0.12, 0.16, 2, "#6b4426", x, 1.46, 0); for (const z of [-0.98, 0.98]) box(t0, 3, 0.16, 0.12, "#6b4426", 0, 1.46, z);
    const b = ball(t0, 0.13, "#ffd23f", -1, 1.57, 0.6);
    const corners = [[-1.3, -0.8], [1.3, -0.8], [-1.3, 0.8], [1.3, 0.8]].map(([x, z]) => cyl(t0, 0.2, 0.2, 0.03, new T.MeshBasicMaterial({ color: "#ff4f7a" }), x, 1.46, z));
    return { s, shots: [[0, [2.4, 4.6, 5.5], [1.8, 4, 4.6], [0, 1.8, 0], [0, 1.6, 0.4]], [6, [0, 5.4, 3.4], [0, 4.6, 3], [0, 1.4, 0.8], [0, 1.4, 0.8]], [12, [-2.2, 3.6, 4.6], [-1.8, 3.2, 4], [0, 1.8, 0], [0, 1.8, 0]]],
      tick(u, t, w) { corners.forEach((c) => (c.visible = w >= 6 && w < 12 && Math.sin(t * 10) > -0.3)); const k = E((u - 0.6) * 2.8); b.position.set(k < 0.5 ? -1 + 4.6 * k : 1.3 - 2 * (k - 0.5) * 2, 1.57, k < 0.5 ? 0.6 - 2.8 * k : -0.8 + 1.4 * (k - 0.5) * 2); milo.mood(w >= 12 ? "happy" : "flat"); } };
  },
  levels() {
    const s = hall();
    const milo = person(s, { ...GI, z: -1, mood: "happy", wins: 0 });
    const belt = box(milo, 1.2, 0.2, 0.68, new T.MeshLambertMaterial({ color: "#fff" }), 0, 1.12, 0);
    const card = panel(s, 2.6, 0.75, label("Level 2", "#2a1a10", "#fff", 448, 128, 76), 0, 4.55, -0.8);
    const tex = [["Level 2", "#fff"], ["Level 3", "#ffd23f"], ["Level 4", "#59d27a"]].map(([n, c]) => [c, label(n, "#2a1a10", c, 448, 128, 76)]);
    const t0 = table(s, 0, 0.9, 3, 1.4); const c0 = chess(t0, -0.7, 1.45, 0, 0.9); c0.pieces.forEach((p, i) => (p.visible = i % 5 === 0)); cups(t0, 0.8, 1.4, 0.3);
    return { s, shots: [[0, [0, 3.8, 7], [0, 3.6, 6], [0, 2.4, 0], [0, 2.4, 0]]],
      tick(u, t, w) { const i = w >= 12 ? 2 : w >= 8 ? 1 : 0; belt.material.color.set(tex[i][0]); card.material.map = tex[i][1]; card.scale.setScalar(1 + Math.max(0, Math.sin(t * 6)) * 0.04); milo.arms.forEach((a, k) => (a.rotation.z = (k ? 1 : -1) * (w >= 12 ? 2.4 : 0.15))); } };
  },
  post() {
    const s = hall();
    const old = person(s, { ...OLD, x: 1.3, z: -1.4, ry: -0.4, beard: true });
    const milo = person(s, { ...GI, x: -1.2, z: -0.6, ry: 0.4, mood: "flat", wins: 0 });
    const ph = phone(s, 0, 2.2, 1.2, "rematch", 0.9);
    return { s, shots: [[0, [-3, 4, 5.5], [-1.6, 3.4, 4.6], [0, 2.2, -1], [0, 2.2, -1]], [5, [0.6, 3, 2], [0.9, 3, 1.4], [1.3, 2.6, -1.4], [1.3, 2.7, -1.4]], [11, [0, 2.6, 5], [0, 2.3, 3.4], [0, 2.2, 1.2], [0, 2.2, 1.2]]],
      tick(u, t, w) { ph.visible = w >= 11; milo.arms.forEach((a, k) => (a.rotation.x = w < 5 ? -1.3 - Math.sin(t * 10 + k * 3) * 0.6 : 0)); old.mood(w >= 9 ? "happy" : "calm"); } };
  },
  climb() {
    const s = town();
    const milo = person(s, { ...MILO, z: -1, mood: "flat", wins: 0 });
    const van = group(s, 9, 0, -5);
    box(van, 2.8, 2.2, 1.8, "#fff", 0.5, 1.6, 0); box(van, 1.3, 1.5, 1.8, "#1f57b8", -1.6, 1.25, 0); box(van, 0.1, 0.6, 1.4, "#8fd0ff", -2.26, 1.6, 0); for (const x of [-1.6, 1.2]) cyl(van, 0.5, 0.5, 2, "#222", x, 0.5, 0).rotation.x = Math.PI / 2;
    const stars = Array.from({ length: 14 }, (_, i) => ball(s, 0.1, new T.MeshBasicMaterial({ color: "#ffd23f" }), 0, 0, 0));
    return { s, shots: [[0, [0, 3.4, 7], [0, 3.3, 5], [0, 2.8, -1], [0, 2.9, -1]], [10, [-4, 3, 5], [-3, 3, 4], [1, 2, -3], [1, 2, -4]]],
      tick(u, t, w) { const n = w >= 8 ? 40 : w >= 6 ? 1 : 0; milo.wins(n); milo.mood(n === 40 ? "wow" : n ? "happy" : "sad"); stars.forEach((st, i) => { st.visible = w >= 6; const a = i * 0.45 + t * 2; st.position.set(Math.cos(a) * 1.3, 3.2 + Math.sin(a * 1.7) * 0.8, -1 + Math.sin(a) * 0.8); }); van.position.x = 9 - 6 * S((u - 0.62) * 3); } };
  },
  crowd() {
    const s = town(true);
    box(s, 4.6, 6.2, 0.3, "#17131f", 0, 4.2, -10); const scr = panel(s, 4.2, 5.8, gameTex("good"), 0, 4.2, -9.8);
    const folk = [];
    for (let r = 0; r < 5; r++) for (let c = -3; c <= 3; c++) folk.push(extra(s, r * 7 + c + 3, { x: c * 1.35 + (r % 2) * 0.5, z: -7 + r * 1.5, ry: Math.PI }));
    const nan = person(s, { ...NAN, x: 0.3, z: 2, mood: "flat", wins: 200 });
    return { s, shots: [[0, [0, 9, 8], [0, 7, 5], [0, 2.5, -7], [0, 3, -9]], [8, [0.6, 3.4, 8], [0.4, 3, 6], [0.3, 2.4, 2], [0.3, 2.6, 2]]],
      tick(u, t, w) { folk.forEach((p, i) => { p.position.y = Math.abs(Math.sin(t * 5 + i)) * 0.18; p.arms.forEach((a, k) => (a.rotation.z = (k ? 1 : -1) * (i % 3 === 0 ? 2.6 : 0.1))); }); nan.visible = w >= 8; nan.mood(w >= 15 ? "happy" : "flat"); nan.arms[1].rotation.x = w >= 15 ? -1.5 : 0; } };
  },
  plug() {
    const s = town(true);
    arcadeFront(s, "QUICK PLAY GAMES").position.z = -8;
    s.children.filter((c) => c.name === "flag" && c.position.z > -9).forEach((c) => (c.visible = false));
    const milo = person(s, { ...GI, x: 0, z: -2, mood: "happy" });
    return { s, shots: [[0, [0, 3, 8], [0, 2.8, 5.5], [0, 2.6, -4], [0, 2.8, -5]], [7, [0, 3.6, 7], [0, 3.8, 3], [0, 3.8, -8], [0, 4, -8]], [16, [0, 3.2, 5], [0, 3.1, 4], [0, 2.6, -2], [0, 2.7, -2]]],
      tick(u, t, w) { milo.arms[1].rotation.z = 2.5 + Math.sin(t * 8) * 0.25; } };
  },
  outro() {
    const s = town();
    const folk = [[-2.4, -3, 1250], [2.3, -4, 2401], [-3, -8, 860], [3, -10, 640], [0, -12, 530]].map(([x, z, n], i) => { const p = extra(s, i, { x, z, wins: n }); phone(p, 0.55, 1.6, 0.75, "good", 0.45).rotation.y = 3.14; p.arms[1].rotation.x = -1.4; return p; });
    const you = person(s, { shirt: "#eee", legs: "#ddd", hair: "#eee", skin: "#f4f4f4", badge: false, mood: "wow", z: -1 });
    const q = panel(you, 1, 1, label("?", "#333", "rgba(0,0,0,0)", 128, 128, 120), 0, 3.9, 0);
    return { s, shots: [[0, [0, 3.4, 10], [0, 3.2, 8], [0, 2.4, -4], [0, 2.4, -3]], [8, [0, 3, 5], [0, 2.9, 3.6], [0, 2.6, -1], [0, 2.7, -1]]],
      tick(u, t, w) { you.visible = w >= 8; q.position.y = 3.9 + Math.sin(t * 6) * 0.1; folk.forEach((p, i) => (p.position.y = Math.abs(Math.sin(t * 4 + i)) * 0.08)); } };
  },
};

let built = {};
window.draw = (t) => {
  const scenes = window.SCENES;
  let i = 0;
  while (i < scenes.length - 1 && t >= scenes[i].end) i++;
  const sc = scenes[i];
  const f = (built[sc.key] ||= film[sc.key]());
  let word = 0;
  while (word < sc.words.length - 1 && sc.words[word + 1][0] <= t) word++;
  const when = (n) => (n === 0 ? sc.start : sc.words[Math.min(n, sc.words.length - 1)][0]);
  let k = 0;
  while (k < f.shots.length - 1 && t >= when(f.shots[k + 1][0])) k++;
  const [from, a, b, la, lb] = f.shots[k];
  const start = when(from), end = k < f.shots.length - 1 ? when(f.shots[k + 1][0]) : sc.end;
  const v = E((t - start) / Math.max(0.1, end - start));
  f.tick(E((t - sc.start) / (sc.end - sc.start)), t, word);
  camera.position.set(...L(a, b, v));
  camera.lookAt(...L(la, lb, v));
  renderer.render(f.s, camera);
  const said = sc.words[word][1];
  if (caption.textContent !== said) caption.textContent = said;
  caption.style.transform = `translateX(-50%) scale(${1 + 0.18 * Math.max(0, 1 - (t - sc.words[word][0]) / 0.12)})`;
  return renderer.domElement;
};
