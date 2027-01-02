// The video for the Roblox game page: 1920x1080, 30 fps, silent, real play in the PC view.
//   node page-video.js [work folder]       TRY=1 draws one frame in twelve; ONLY=cup,pool for some
// Roblox's rules for these: current gameplay, sparse text that names what is on screen, no voice,
// no adverts ("Play Now", links), current art only. Three uploads a month, and refused ones count.
const fs = require("fs"), path = require("path"), cp = require("child_process");
process.env.SCALE = "2"; // 1280x720 drawn at 2560x1440, so a scene can be brought closer
const WORK = path.resolve(process.argv[2] || "/tmp/quick-play-games-page");
process.argv[2] = WORK;
const { chromium } = require("playwright");
const { capture, data, SHOTS, FPS } = require("./day1.js");
const { HEAD, TAIL } = require("./series.js");
const art = require("../store-art.js");

// Films while dragging too, so the aim is seen.
const PC = HEAD.replace("Vector2.new(390, 844)", "Vector2.new(1280, 720)").replace("\tlocal function find(name)", String.raw`
	local function pull(points, seconds)
		local step, owed = world.step, 0
		world.step = function(self, dt)
			step(self, dt)
			owed += dt or 1 / 60
			if owed >= STEP - 1e-6 and frames < 300 then
				owed -= STEP
				frames += 1
				a:shot(string.format("%s%04d", STAGE, frames))
			end
		end
		a:drag(points, seconds)
		world.step = nil
	end
	local function find(name)`);

const GAMES = {
  cup: `open("CupPong")
		local Physics = a:require(a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.CupPong.Physics)
		local Rules = a:require(a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.CupPong.Rules)
		local cup = Rules.layout(10)[8]
		local x, y = Physics.flickAt(cup.x, cup.y)
		local low, high = 0.2, 3.8
		for _ = 1, 40 do
			local mid = (low + high) / 2
			local u = math.clamp((mid - 2) / 1.8, -1, 1)
			if 0.5 + 0.25 * u + 0.25 * u * u * u < y then low = mid else high = mid end
		end
		local from, root = middle(find("Ball")), find("CupPong")
		local rise = low * root.AbsoluteSize.Y * 0.15
		film(0.2)
		pull({ from, from + Vector2.new(rise * x / 1.8, -rise) }, 0.15)
		film(2.6)`,
  slicer: `open("FruitSlicer")
		local field = find("Field")
		local mid = middle(field)
		local path = {}
		for i = 0, 60 do
			local w = i / 60 * math.pi * 7
			table.insert(path, mid + Vector2.new(math.sin(w) * field.AbsoluteSize.X * 0.36, math.cos(w * 0.6) * field.AbsoluteSize.Y * 0.2))
		end
		world:advance(1)
		pull(path, 4)`,
  pool: `open("Pool")
		local knob = find("Knob")
		local from = middle(knob)
		local reach = math.max(80, knob.Parent.AbsoluteSize.Y * 0.8)
		film(0.2)
		pull({ from, from + Vector2.new(0, 0.97 * reach), from + Vector2.new(0, 0.97 * reach + 0.1) }, 0.6)
		film(3)`,
  penalty: `open("PenaltyShootout")
		film(0.3)
		a:tap(find("Spot1"))
		film(0.4)
		a:tap(find("Lock"))
		film(3.5)`,
  bowling: `open("Bowling")
		local from = middle(find("Ball"))
		local up = find("Lane").AbsoluteSize.Y * 0.3
		film(0.2)
		pull({ from, from + Vector2.new(5, -up) }, 0.25)
		film(3.6)`,
  chess: `open("Chess")
		local board = find("Chess"):FindFirstChild("Board", true)
		local function at(sq)
			local f, r = string.byte(sq, 1) - 97, tonumber(string.sub(sq, 2))
			local p, z = board.AbsolutePosition, board.AbsoluteSize
			return p + Vector2.new((f + 0.5) * z.X / 8, (8 - r + 0.5) * z.Y / 8)
		end
		film(0.3)
		for _, m in { { "e2", "e4" }, { "g1", "f3" }, { "f1", "c4" } } do
			a:drag({ at(m[1]), at(m[2]) }, 0.2)
			film(1.4)
		end`,
  // plays its own side: serves, then taps the marked spot as the ball gets there
  tabletennis: `open("TableTennis")
		a:tap(find("TableTennis"))
		local last = -100
		for i = 1, 60 * 7 do
			world:step(1 / 60)
			-- the ring closes onto the spot as the ball arrives
			local spot, ring = find("Spot"), find("Ring")
			if spot and ring and spot.Visible and i - last > 40 and ring.AbsoluteSize.X <= spot.AbsoluteSize.X * 1.12 then
				a:tap(spot)
				last = i
			end
			if i % 2 == 0 then
				frames += 1
				a:shot(string.format("%s%04d", STAGE, frames))
			end
		end`,
  bumble: `open("BumbleDash")
		local shared = a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.BumbleDash
		local Rules, Cpu = a:require(shared.Rules), a:require(shared.Cpu)
		local at, gap = Rules.at, Rules.gap
		local me, now, seed
		Rules.at = function(p, when)
			me, now = p, when
			return at(p, when)
		end
		Rules.gap = function(s, i)
			seed = s
			return gap(s, i)
		end
		local shown = false
		for i = 1, 60 * 9 do
			world:step(1 / 60)
			if me and seed and not me.out then
				local m, w = me, now
				local _, action = Cpu.next({ seed = seed, over = false, players = { m, m } }, 1, "hard", nil, w)
				if action then
					local zone = find("Zone")
					local p = middle(zone)
					local held = world.step
					a:key(Enum.KeyCode.Space)
				end
			end
			if i > 60 * 5 and i % 2 == 0 then
				frames += 1
				a:shot(string.format("%s%04d", STAGE, frames))
			end
		end
		t.ok(not me.out, "the bee fell")`,
  golf: `open("MiniGolf")
		local from = middle(find("GameArea"))
		film(0.2)
		pull({ from, from + Vector2.new(-20, 130), from + Vector2.new(-20.1, 130) }, 0.6)
		film(3)`,
  hunt: null, // below
  home: `world = t.World.new({ pictures = true })
		a = world:startServer():join({ UserId = 1, Name = "Robin", viewport = Vector2.new(1280, 720) })
		world:advance(3)
		a:run(function()
			require(game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("Theme", true)).set("dark")
		end)
		world:advance(0.5)
		film(STEP)`,
};
GAMES.hunt = require("./series.js").GAMES.hunt.replace("a:drag(points, 0.45)", "pull(points, 0.45)").replace("film(0.8)\n\t\tfor i = 1", "for i = 1").replace("frames >= 300", "frames >= 110");

// [scene, words shown, first frame, frames, how much closer]
const CLOSE = 4 / 3;
const CUT = [
  ["cup", "Cup Pong", 0, 80, 1],
  ["slicer", "Fruit Slicer", 0, 80, CLOSE],
  ["pool", "8 Ball", 6, 78, 1],
  ["bowling", "Bowling", 8, 82, CLOSE],
  ["penalty", "Penalty", 12, 72, 1],
  ["bumble", "Bumble Dash", 20, 74, 1],
  ["tabletennis", "Table Tennis", 40, 82, CLOSE],
  ["chess", "Chess", 6, 74, 1],
  ["golf", "Mini Golf", 0, 70, 1],
  ["hunt", "Word Hunt", 0, 66, CLOSE],
  ["home", "", 0, 80, 1],
];

async function edit() {
  const browser = await chromium.launch();
  const font = data(path.join(__dirname, "../node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2"), "font/woff2");
  const tab = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
  const [w, h, body] = art.out.icon;
  const pic = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
  await pic.setContent(art.page(w, h, body));
  await pic.evaluate(() => document.fonts.ready);
  const logo = "data:image/png;base64," + (await pic.screenshot()).toString("base64");
  await tab.setContent(`<style>@font-face{font-family:L;src:url(${font})}*{margin:0}body{width:1920px;height:1080px;overflow:hidden;background:#1a0f3d;font-family:L}
img{position:absolute;inset:0;width:1920px;height:1080px}
#n{position:absolute;left:56px;top:52px;padding:8px 38px 14px;border-radius:60px;background:#ffd84d;color:#231545;font-size:64px;box-shadow:0 7px 0 #ff5c8a}
#e{position:absolute;inset:0;display:none;align-items:center;justify-content:center;gap:56px;background:rgba(20,12,46,.82);color:#fff;font-size:150px;line-height:1}
#e img{position:static;width:400px;height:400px;border-radius:22%}</style><img id="a"><img id="s"><div id="n"></div><div id="e"><img src="${logo}"><div>Quick Play<br><font color=#ffd84d>Games</font></div></div>`);
  await tab.evaluate(() => document.fonts.ready);
  const out = path.join(__dirname, "page-video.mp4");
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-", "-an", "-c:v", "libx264",
    "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  const FADE = 8;
  let old = null, oldZoom = 1;
  for (const [stage, name, first, count, zoom] of CUT) {
    const all = fs.readdirSync(SHOTS).filter((f) => new RegExp(`(^|_)${stage}\\d{4}\\.png$`).test(f)).sort();
    for (let i = 0; i < count; i++) {
      const file = path.join(SHOTS, all[Math.min(first + i, all.length - 1)]);
      await tab.evaluate(async ({ src, old, k, name, end, zoom, oldZoom }) => {
        const $ = (id) => document.getElementById(id);
        const s = $("s"), was = $("a");
        if (s.src !== src) { s.src = src; await s.decode(); }
        if (old && was.src !== old) { was.src = old; await was.decode(); }
        s.style.transform = `scale(${zoom})`;
        was.style.transform = `scale(${oldZoom})`;
        was.style.display = old && k < 1 ? "block" : "none";
        s.style.opacity = $("n").style.opacity = k;
        $("n").textContent = name;
        $("n").style.display = name ? "block" : "none";
        $("e").style.display = end > 0 ? "flex" : "none";
        $("e").style.opacity = end;
      }, { zoom, oldZoom, src: data(file, "image/png"), old, k: old ? Math.min(1, (i + 1) / FADE) : 1, name, end: stage === "home" ? Math.max(0, Math.min(1, (i - 26) / 12)) : 0 });
      const jpg = await tab.screenshot({ type: "jpeg", quality: 95 });
      if (!ff.stdin.write(jpg)) await new Promise((ok) => ff.stdin.once("drain", ok));
      if (i === count - 1) [old, oldZoom] = [data(file, "image/png"), zoom];
    }
  }
  ff.stdin.end();
  await done;
  await browser.close();
  console.log("made", out);
}

(async () => {
  fs.mkdirSync(SHOTS, { recursive: true });
  const only = process.env.ONLY && process.env.ONLY.split(",");
  const queue = Object.keys(GAMES).filter((g) => !only || only.includes(g));
  if (process.env.EDIT) return edit();
  await Promise.all([0, 1, 2].map(async () => {
    while (queue.length) {
      const g = queue.shift();
      const spec = PC + "\t\t" + GAMES[g] + TAIL;
      await capture(g, process.env.TRY ? spec.replaceAll("a:shot(", "(function(...) if frames % 12 == 1 then a:shot(...) end end)(") : spec).catch((e) => console.log("FAILED", g, String(e.message).slice(-900)));
    }
  }));
})();
