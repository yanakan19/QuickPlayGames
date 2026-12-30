// Day 1's two posts, 1080x1920 (the diary is voiced once diary_voice.py has run): day1-gameplay.mp4 (Cup Pong) and day1-diary.mp4.
//   node docs/art/video/day1.js [work folder]     Screens come from the project's simulator.
const fs = require("fs"), path = require("path"), os = require("os"), cp = require("child_process");
const { chromium } = require("playwright");
const addEnd = require("./endcard.js");
const REPO = path.resolve(__dirname, "../../..");
const WORK = path.resolve(process.argv[2] || path.join(os.tmpdir(), "quick-play-games-day1"));
const SHOTS = path.join(WORK, "shots");
const FPS = 30, STEP = 1 / 30;
// DIARY=1: only the voiced diary, in the dark theme (use its own work folder)
const DIARY = !!process.env.DIARY;

const SPEC = String.raw`--!nocheck
return function(t)
	local STAGE = "__STAGE__"
	local function boot()
		local world = t.World.new({ pictures = true })
		local server = world:startServer()
		local a = server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
		world:advance(3)
		a:run(function()
			local found = game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("Theme", true)
			require(found).set("__THEME__")
		end)
		world:advance(0.3)
		return world, a
	end
	local function clear(world, c)
		if c:find({ Name = "HowTo" }) then
			c:key(Enum.KeyCode.Escape)
			world:advance(1)
		end
	end
	local function tap(world, c, name, settle)
		clear(world, c)
		local f = c:find({ Name = name, ClassName = "TextButton" }) or c:find({ Text = name, ClassName = "TextButton" })
		t.ok(f, "no button " .. name .. "\n" .. c:tree())
		c:reveal(f)
		c:tap(f)
		world:advance(settle or 0.7)
	end
	local frames = 0
	local function film(world, c, seconds)
		for _ = 1, math.floor(seconds / ${STEP}) do
			world:advance(${STEP})
			frames += 1
			c:shot(string.format("%s%04d", STAGE, frames))
		end
	end
	local function open(id, level)
		local world, a = boot()
		tap(world, a, "SeeAll", 1)
		tap(world, a, id, 1)
		if level then
			tap(world, a, level, 0.5)
			tap(world, a, "PlayCpu", 2.5)
			clear(world, a)
			world:advance(3)
		end
		return world, a
	end
	t.test("home", function()
		local world, a = boot()
		film(world, a, 1.6)
		local scroll = a:find({ ClassName = "ScrollingFrame" })
		for i = 1, 45 do
			a:run(function()
				scroll.CanvasPosition = Vector2.new(0, 300 * (1 - math.cos(i / 45 * math.pi)) / 2)
			end)
			film(world, a, ${STEP})
		end
		film(world, a, 1)
	end)
	t.test("popup", function()
		local world, a = boot()
		tap(world, a, "SeeAll", 1.5)
		film(world, a, 0.8)
		local chess = a:find({ Name = "Chess", ClassName = "TextButton" })
		a:reveal(chess)
		film(world, a, 0.6)
		a:tap(chess)
		film(world, a, 1.2)
		a:tap(a:find({ Name = "Hard", ClassName = "TextButton" }) or a:find({ Text = "Hard", ClassName = "TextButton" }))
		film(world, a, 1)
		a:tap(a:find({ Name = "PlayCpu", ClassName = "TextButton" }))
		film(world, a, 1.2)
	end)
	t.test("four", function()
		local world, a = open("FourInARow", "Medium")
		film(world, a, 0.4)
		for _, col in { 4, 3, 5, 2 } do
			local f = a:find({ Name = "Column" .. col, ClassName = "TextButton" })
			if f then
				a:tap(f)
			end
			film(world, a, 1.7)
		end
	end)
	t.test("chess", function()
		local world, a = open("Chess", "Medium")
		local board = a:find({ Name = "Chess" }):FindFirstChild("Board", true)
		local function at(sq)
			local f, r = string.byte(sq, 1) - 97, tonumber(string.sub(sq, 2))
			local p, z = board.AbsolutePosition, board.AbsoluteSize
			return p + Vector2.new((f + 0.5) * z.X / 8, (8 - r + 0.5) * z.Y / 8)
		end
		film(world, a, 0.4)
		for _, m in { { "e2", "e4" }, { "g1", "f3" }, { "f1", "c4" } } do
			a:drag({ at(m[1]), at(m[2]) }, 0.2)
			film(world, a, 2)
		end
	end)
	t.test("ttt", function()
		local world, a = open("TicTacToe", "Medium")
		film(world, a, 0.4)
		for _, cell in { 5, 1, 3, 7, 9, 2 } do
			local f = a:find({ Name = "Cell" .. cell, ClassName = "TextButton" })
			if f then
				a:tap(f)
				film(world, a, 1.2)
			end
		end
	end)
	t.test("cup", function()
		local world, a = boot()
		tap(world, a, "SeeAll", 1)
		tap(world, a, "CupPong", 1)
		tap(world, a, "Medium", 0.5)
		tap(world, a, "PlayCpu", 2.5)
		clear(world, a)
		world:advance(3)
		local Physics = a:require(a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.CupPong.Physics)
		local Rules = a:require(a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.CupPong.Rules)
		local cups = Rules.layout(10)
		local next = 0
		local order = { 8, 5, 9, 6, 2, 3, 10, 7 }
		film(world, a, 0.8)
		local began = frames
		while frames - began < 13 / ${STEP} do
			local ball = a:find({ Name = "Ball" })
			local root = a:find({ Name = "CupPong" })
			if ball and root and ball.Visible and next < #order then
				next += 1
				local cup = cups[order[next]]
				local x, y = Physics.flickAt(cup.x, cup.y)
				local low, high = 0.2, 3.8
				for _ = 1, 40 do
					local mid = (low + high) / 2
					local u = math.clamp((mid - 2) / 1.8, -1, 1)
					if 0.5 + 0.25 * u + 0.25 * u * u * u < y then low = mid else high = mid end
				end
				local from = ball.AbsolutePosition + ball.AbsoluteSize / 2
				local rise = low * root.AbsoluteSize.Y * 0.15
				a:drag({ from, from + Vector2.new(rise * x / 1.8, -rise) }, 0.15)
			end
			film(world, a, 2.6)
		end
	end)
end
`;

const STAGES = DIARY ? ["home", "chess", "ttt"] : ["home", "popup", "four", "chess", "ttt", "cup"];
function capture(stage, source = SPEC) {
  const copy = path.join(WORK, stage);
  fs.rmSync(copy, { recursive: true, force: true });
  for (const d of ["src", "tests", "tools", "docs/art/icons"]) {
    fs.cpSync(path.join(REPO, d), path.join(copy, d), {
      recursive: true, filter: (f) => !f.includes(`${path.sep}.out`) && !f.endsWith(".spec.luau"),
    });
  }
  for (const d of [".tools", "docs/art/node_modules"]) {
    if (fs.existsSync(path.join(REPO, d))) fs.symlinkSync(path.join(REPO, d), path.join(copy, d));
  }
  const render = path.join(copy, "tests/harness/render.js");
  const edit = (from, to) => {
    const text = fs.readFileSync(render, "utf8");
    if (!text.includes(from)) throw new Error("render.js has changed: " + from);
    fs.writeFileSync(render, text.replace(from, to));
  };
  edit("deviceScaleFactor: 1", `deviceScaleFactor: ${process.env.SCALE || 2}`);
  edit(" + btn(12, 44) + btn(64, 44)", "");
  // only this stage's test
  const spec = source.replace("__THEME__", DIARY ? "dark" : "light").replace("__STAGE__", stage).replace("return function(t)",
    `return function(real)\n\tlocal t = setmetatable({ test = function(n, f) if n == "${stage}" then real.test(n, f) end end }, { __index = real })`);
  fs.writeFileSync(path.join(copy, "tests/sim/Trailer.spec.luau"), spec);
  return new Promise((ok, no) => cp.execFile(path.join(copy, "tools/shot.sh"), ["/Trailer"],
    { maxBuffer: 1 << 28, env: { ...process.env, FREE: "1" } }, (e, out) => {
      if (e) return no(new Error(stage + ": " + out.slice(-2000)));
      const from = path.join(copy, "tests/.out/shots");
      for (const f of fs.readdirSync(from)) if (f.endsWith(".png")) fs.copyFileSync(path.join(from, f), path.join(SHOTS, f));
      console.log("captured", stage);
      ok();
    }));
}

const data = (file, type) => `data:${type};base64,` + fs.readFileSync(file).toString("base64");
const font = () => data(path.join(__dirname, "../node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2"), "font/woff2");
const shell = () => `<style>@font-face{font-family:L;src:url(${font()})}
*{margin:0;box-sizing:border-box}body{width:1080px;height:1920px;overflow:hidden;background:#e4dcfb;color:#231545;font-family:L;text-align:center;position:relative}
h1{position:absolute;top:120px;left:60px;right:60px;font:400 76px/1.15 L}
.phone{position:absolute;left:170px;top:340px;width:740px;height:1480px;border:12px solid #231545;border-radius:60px;overflow:hidden;background:#f0ebfe}
.phone img{width:100%;height:100%;object-fit:cover;object-position:bottom}</style>
<h1 id="h"></h1><div class="phone"><img id="s"></div>`;

// scenes: [title, frame files]. Each fades into the next, on the phone and the title.
const FADE = 0.45;
async function video(browser, out, scenes, words = []) {
  const dark = out.includes("diary");
  const tab = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  await tab.setContent(shell().replace('<img id="s">', '<img id="a"><img id="s">')
    + (dark ? "<style>body{background:linear-gradient(165deg,#3b1d8f 0%,#1a0f3d 45%,#0d0820 100%);color:#fff}h1 u{color:#ffd84d;text-decoration-color:#ff5c8a}.day{margin-top:-78px;font-size:74px;line-height:1.12}.day b{display:block;width:max-content;margin:0 auto 14px;padding:2px 46px 8px;border-radius:70px;background:#ffd84d;color:#231545;font-weight:400;font-size:96px;box-shadow:0 8px 0 #ff5c8a}.day i{font-style:normal;color:#7de8ff}.phone{border-color:#7b5cff;background:#140c2e;box-shadow:0 0 90px rgba(123,92,255,.55)}</style>" : "") + "<div id=\"w\"></div><style>.phone img{position:absolute;inset:0}h1 span{display:block}#w{position:absolute;left:0;right:0;top:1330px;font:400 108px L;color:#ffee00;-webkit-text-stroke:20px #000;paint-order:stroke fill}</style>");
  await tab.evaluate(() => document.fonts.ready);
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-",
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", out], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  const url = (name) => data(path.join(SHOTS, name + ".png"), "image/png");
  let before = null, lastKey = "", jpg, frame = 0;
  for (const [title, frames] of scenes) {
    const count = frames.length;
    for (let i = 0; i < count; i++) {
      const k = before ? Math.min(1, (i + 1) / (FADE * FPS)) : 1;
      const said = words.filter((w) => w[0] <= frame / FPS).pop();
      frame++;
      const word = said ? said[1] : "";
      const key = title + frames[i] + k + word;
      if (key !== lastKey) {
        lastKey = key;
        await tab.evaluate(async ({ title, src, old, k, word }) => {
          document.getElementById("w").textContent = word;
          const h = document.getElementById("h"), s = document.getElementById("s"), a = document.getElementById("a");
          h.innerHTML = title;
          h.style.opacity = k;
          if (s.getAttribute("src") !== src) { s.src = src; await s.decode(); }
          if (old && a.getAttribute("src") !== old) { a.src = old; await a.decode(); }
          a.style.display = old && k < 1 ? "block" : "none";
          s.style.opacity = k;
        }, { title, src: url(frames[i]), old: before && url(before), k, word });
        jpg = await tab.screenshot({ type: "jpeg", quality: 93 });
      }
      if (!ff.stdin.write(jpg)) await new Promise((ok) => ff.stdin.once("drain", ok));
    }
    before = frames[count - 1];
  }
  ff.stdin.end();
  await done;
  await tab.close();
}

module.exports = { video, capture, data, SHOTS, FPS };

if (require.main === module) (async () => {
  {
    fs.mkdirSync(SHOTS, { recursive: true });
    const have = fs.readdirSync(SHOTS);
    const queue = STAGES.filter((s) => !have.some((f) => f.includes(`${s}0001`)));
    await Promise.all([0, 1].map(async () => { while (queue.length) await capture(queue.shift()); }));
  }
  const all = fs.readdirSync(SHOTS).sort();
  const of = (stage) => all.filter((f) => new RegExp(`(^|_)${stage}\\d{4}\\.png$`).test(f)).map((f) => f.slice(0, -4));
  const browser = await chromium.launch();
  const game = path.join(__dirname, "day1-gameplay.mp4"), diary = path.join(__dirname, "day1-diary.mp4");
  const cup = of("cup"), half = Math.floor(cup.length / 2);
  if (!DIARY) await video(browser, game, [["Can you clear all 10 cups?", cup.slice(0, 120)], ["Cup Pong<br>on your phone", cup.slice(120)]]);
  // a stage's first frames, its last one held if the scene is longer than what was filmed
  const cut = (stage, seconds, from = 0) => {
    const f = of(stage);
    return Array.from({ length: Math.round(seconds * FPS) }, (_, i) => f[Math.min(from + i, f.length - 1)]);
  };
  const spoken = path.join(__dirname, "day1-voice.json");
  const voice = fs.existsSync(spoken) ? JSON.parse(fs.readFileSync(spoken, "utf8")) : [];
  const lasts = (scene, usual) => (voice.find((v) => v.scene === scene) || { seconds: usual }).seconds;
  const day = lasts("day", 3.2);
  const scenes = {
    day: ["<div class=\"day\"><b>Day #1</b> of Building<br>My First <i>Roblox</i> Game</div>", cut("home", day)],
    empty: ["It's got <u>zero characters</u>", cut("home", lasts("empty", 2), Math.round(day * FPS))],
    games: ["<font color=#7de8ff>Quick 1v1 games</font>,<br>one screen each", cut("chess", lasts("games", 2))],
    next: ["Which game should<br><font color=#ffd84d>I add next?</font>", cut("ttt", lasts("next", 2.6))],
  };
  await video(browser, diary, voice.length ? voice.map((v) => scenes[v.scene]) : Object.values(scenes), voice.flatMap((v) => v.words));
  await browser.close();
  if (!DIARY) await addEnd(game, game);
  await addEnd(diary, diary, true);
  if (voice.length) {
    const silent = diary.replace(".mp4", ".silent.mp4");
    fs.renameSync(diary, silent);
    cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", silent, "-i", path.join(__dirname, "day1-voice.wav"),
      "-af", "loudnorm=I=-16:TP=-1.5,apad", "-c:v", "copy", "-c:a", "aac", "-ar", "48000", "-b:a", "128k", "-shortest", "-movflags", "+faststart", diary]);
    fs.unlinkSync(silent);
  }
  console.log("done", all.length, "frames");
})().catch((e) => { console.error(e); process.exit(1); });
