// Day 1's two posts, 1080x1920, silent: day1-gameplay.mp4 (Cup Pong) and day1-diary.mp4.
//   node docs/art/video/day1.js [work folder]     Screens come from the project's simulator.
const fs = require("fs"), path = require("path"), os = require("os"), cp = require("child_process");
const { chromium } = require("playwright");
const addEnd = require("./endcard.js");
const REPO = path.resolve(__dirname, "../../..");
const WORK = path.resolve(process.argv[2] || path.join(os.tmpdir(), "quick-play-games-day1"));
const SHOTS = path.join(WORK, "shots");
const FPS = 30, STEP = 1 / 12;

const SPEC = String.raw`--!nocheck
return function(t)
	local function boot()
		local world = t.World.new({ pictures = true })
		local server = world:startServer()
		local a = server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
		world:advance(3)
		a:run(function()
			local found = game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("Theme", true)
			require(found).set("light")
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
			c:shot(string.format("g%04d", frames))
		end
	end
	t.test("stills", function()
		local world, a = boot()
		a:shot("s_home")
		tap(world, a, "SeeAll", 1.5)
		a:shot("s_all")
		tap(world, a, "Chess", 1.5)
		a:shot("s_popup")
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

function capture() {
  const copy = path.join(WORK, "repo");
  fs.rmSync(WORK, { recursive: true, force: true });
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
  edit("deviceScaleFactor: 1", "deviceScaleFactor: 2");
  edit(" + btn(12, 44) + btn(64, 44)", "");
  fs.writeFileSync(path.join(copy, "tests/sim/Trailer.spec.luau"), SPEC);
  cp.execFileSync(path.join(copy, "tools/shot.sh"), ["/Trailer"], { stdio: ["ignore", "inherit", "inherit"] });
  fs.mkdirSync(SHOTS, { recursive: true });
  const from = path.join(copy, "tests/.out/shots");
  for (const f of fs.readdirSync(from)) if (f.endsWith(".png")) fs.copyFileSync(path.join(from, f), path.join(SHOTS, f));
}

const data = (file, type) => `data:${type};base64,` + fs.readFileSync(file).toString("base64");
const font = () => data(path.join(__dirname, "../node_modules/@fontsource/lilita-one/files/lilita-one-latin-400-normal.woff2"), "font/woff2");
const shell = () => `<style>@font-face{font-family:L;src:url(${font()})}
*{margin:0;box-sizing:border-box}body{width:1080px;height:1920px;overflow:hidden;background:#e4dcfb;color:#231545;font-family:L;text-align:center;position:relative}
h1{position:absolute;top:120px;left:60px;right:60px;font:400 76px/1.15 L}
.phone{position:absolute;left:170px;top:340px;width:740px;height:1480px;border:12px solid #231545;border-radius:60px;overflow:hidden;background:#f0ebfe}
.phone img{width:100%;height:100%;object-fit:cover;object-position:bottom}</style>
<h1 id="h"></h1><div class="phone"><img id="s"></div>`;

async function video(browser, out, frames, seconds, at) {
  const tab = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  await tab.setContent(shell());
  await tab.evaluate(() => document.fonts.ready);
  const ff = cp.spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", String(FPS), "-i", "-",
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-movflags", "+faststart", out], { stdio: ["pipe", "inherit", "inherit"] });
  const done = new Promise((ok, no) => ff.on("close", (c) => (c ? no(new Error("ffmpeg " + c)) : ok())));
  let last = "", jpg;
  for (let i = 0; i < Math.round(seconds * FPS); i++) {
    const [title, name] = at(i / FPS);
    if (title + name !== last) {
      last = title + name;
      await tab.evaluate(async ({ title, src }) => {
        document.getElementById("h").innerHTML = title;
        const img = document.getElementById("s");
        img.src = src;
        await img.decode();
      }, { title, src: data(path.join(SHOTS, name + ".png"), "image/png") });
      jpg = await tab.screenshot({ type: "jpeg", quality: 93 });
    }
    if (!ff.stdin.write(jpg)) await new Promise((ok) => ff.stdin.once("drain", ok));
  }
  ff.stdin.end();
  await done;
  await tab.close();
}

(async () => {
  if (!fs.existsSync(SHOTS)) capture();
  const shots = fs.readdirSync(SHOTS).filter((f) => /_g\d+\.png$|^g\d+\.png$/.test(f)).sort().map((f) => f.slice(0, -4));
  const still = (name) => fs.readdirSync(SHOTS).find((f) => f.endsWith(name + ".png")).slice(0, -4);
  const browser = await chromium.launch();
  const game = path.join(__dirname, "day1-gameplay.mp4"), diary = path.join(__dirname, "day1-diary.mp4");
  await video(browser, game, shots, shots.length * STEP, (t) =>
    [t < 4 ? "Can you clear all 10 cups?" : "Cup Pong<br>on your phone", shots[Math.min(shots.length - 1, Math.floor(t / STEP))]]);
  const beats = [
    [3.2, "My first Roblox game has <u>zero characters</u>", still("s_home")],
    [3.4, "No running around.<br>You open it and pick a game", still("s_home")],
    [3.4, "Small games, one screen each", still("s_all")],
    [3.0, "Choose a level, press Play", still("s_popup")],
    [3.4, "Built with AI help,<br>kept small on purpose", shots[Math.floor(shots.length / 2)]],
    [3.0, "Which game should I add next?", still("s_all")],
  ];
  const length = beats.reduce((s, b) => s + b[0], 0);
  await video(browser, diary, shots, length, (t) => {
    let start = 0;
    for (const [len, title, name] of beats) if (t < (start += len)) return [title, name];
    return beats[beats.length - 1].slice(1);
  });
  await browser.close();
  await addEnd(game, game);
  await addEnd(diary, diary);
  console.log("done", shots.length, "frames");
})().catch((e) => { console.error(e); process.exit(1); });
