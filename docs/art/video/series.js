// Days 3 to 11 of the build diary, one game each: diary-day03.mp4 and so on, dark theme, male narrator.
//   python series_voice.py MODEL_DIR && node series.js [work folder]     Screens come from the project's simulator.
const fs = require("fs"), path = require("path"), cp = require("child_process");
process.env.DIARY = "1"; // the dark theme
const WORK = path.resolve(process.argv[2] || "/tmp/quick-play-games-series");
process.argv[2] = WORK;
const { chromium } = require("playwright");
const addEnd = require("./endcard.js");
const { video, capture, SHOTS, FPS } = require("./day1.js");
const SECONDS = 8.2; // of the game, before the end screen

const HEAD = String.raw`--!nocheck
return function(t)
	local STAGE = "__STAGE__"
	local STEP = 1 / 30
	local world, a
	local frames = 0
	local function film(seconds)
		for _ = 1, math.floor(seconds / STEP) do
			if frames >= 300 then
				return
			end
			world:advance(STEP)
			frames += 1
			a:shot(string.format("%s%04d", STAGE, frames))
		end
	end
	local function find(name)
		return a:find({ Name = name })
	end
	local function button(name)
		return a:find({ Name = name, ClassName = "TextButton" }) or a:find({ Text = name, ClassName = "TextButton" })
	end
	local function clear()
		if a:find({ Name = "HowTo" }) then
			a:key(Enum.KeyCode.Escape)
			world:advance(1)
		end
	end
	local function tap(name, settle)
		clear()
		local f = button(name)
		t.ok(f, "no button " .. name .. "\n" .. a:tree())
		a:reveal(f)
		a:tap(f)
		world:advance(settle or 0.7)
	end
	local function middle(o)
		return o.AbsolutePosition + o.AbsoluteSize / 2
	end
	local function open(id)
		world = t.World.new({ pictures = true })
		local server = world:startServer()
		a = server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
		world:advance(3)
		a:run(function()
			local found = game:GetService("Players").LocalPlayer.PlayerScripts:FindFirstChild("Theme", true)
			require(found).set("__THEME__")
		end)
		world:advance(0.3)
		tap("SeeAll", 1)
		tap(id, 1)
		if button("Medium") then
			tap("Medium", 0.5)
			tap("PlayCpu", 2.5)
		else
			tap("Practice", 2.5) -- a solo game has no CPU
		end
		clear()
		world:advance(3)
		clear()
	end
	local function shared(name)
		return a:require(a.ctx.globals.game:GetService("ReplicatedStorage").Shared.Words[name])
	end
	t.test(STAGE, function()
`;
const TAIL = "\n\tend)\nend\n";

const GAMES = {
  knockout: `open("Knockout")
		film(0.6)
		for _ = 1, 4 do
			local board, ready = find("Board"), find("Ready")
			local n = 0
			for i = 1, 8 do
				local puck = find("Puck" .. i)
				if puck and puck.Visible and middle(puck).Y > middle(board).Y - board.AbsoluteSize.Y * 0.1 and n < 4 then
					local from = middle(puck)
					local to = middle(board) + Vector2.new((n - 1.5) * 30, -board.AbsoluteSize.Y * 0.2)
					a:drag({ from, from + (to - from) * 0.8 }, 0.15)
					n += 1
					film(0.25)
				end
			end
			ready = button("Ready")
			if ready and ready.Active and ready.Visible then
				a:tap(ready)
			end
			film(4.5)
		end`,
  basketball: `open("Basketball")
		film(0.4)
		local shots = { { 0, -130 }, { 4, -138 }, { -3, -126 }, { 0, -132 }, { 2, -134 }, { -2, -130 } }
		local n = 1
		while frames < 300 do
			local area = find("GameArea")
			local from = middle(area) + Vector2.new(0, 80)
			local s = shots[(n - 1) % #shots + 1]
			a:drag({ from, from + Vector2.new(s[1], s[2]), from + Vector2.new(s[1] + 0.1, s[2]) }, 0.2)
			n += 1
			film(2.4)
		end`,
  penalty: `open("PenaltyShootout")
		film(0.6)
		local n = 0
		while frames < 300 do
			local spot = find("Spot" .. ({ 1, 4, 2, 5, 3 })[n % 5 + 1])
			if spot and spot.Active then
				a:tap(spot)
				film(0.4)
				a:tap(find("Lock"))
				n += 1
				film(3.6)
			else
				film(0.3)
			end
		end`,
  slicer: `open("FruitSlicer")
		local done = {}
		while frames < 300 do
			local field = find("Field")
			for _, o in field:GetChildren() do
				if o.Name == "Fruit" and o.Visible then
					local bomb = false
					for _, d in o:GetDescendants() do
						if d:IsA("UIStroke") and d.Enabled then
							bomb = true
						end
					end
					local at = middle(o)
					local low = field.AbsolutePosition.Y + field.AbsoluteSize.Y * 0.7
					if not bomb and at.Y < low and (not done[o] or frames - done[o] > 25) then
						done[o] = frames
						a:drag({ at + Vector2.new(-34, 12), at, at + Vector2.new(34, -12) }, 0.07)
						break
					end
				end
			end
			film(STEP)
		end`,
  pool: `open("Pool")
		film(1)
		for _, power in { 0.95, 0.6, 0.5 } do
			local knob = find("Knob")
			if knob then
				local from = middle(knob)
				local reach = math.max(80, knob.Parent.AbsoluteSize.Y * 0.8)
				a:drag({ from, from + Vector2.new(0, power * reach), from + Vector2.new(0, power * reach + 0.1) }, 0.5)
			end
			film(5)
		end`,
  golf: `open("MiniGolf")
		film(0.8)
		for _, putt in { { 0, 1, 130 }, { -0.35, 0.94, 110 }, { 0.35, 0.94, 90 }, { 0, 1, 60 } } do
			local from = middle(find("GameArea"))
			local to = from + Vector2.new(-putt[1], putt[2]) * putt[3]
			a:drag({ from, from + (to - from) * 0.5, to }, 0.5)
			film(3)
		end`,
  sea: `open("SeaBattle")
		film(1)
		tap("Ready", 1.5)
		film(0.5)
		for _, sq in { { 3, 3 }, { 4, 3 }, { 2, 5 }, { 5, 1 }, { 6, 6 }, { 1, 2 }, { 4, 5 } } do
			local sea = button("TheirSea")
			local waited = 0
			while not (sea and sea.Visible) and waited < 8 do
				film(0.3)
				waited += 1
				sea = button("TheirSea")
			end
			if sea then
				local pitch = sea.AbsoluteSize.X / 8
				a:drag({ sea.AbsolutePosition + Vector2.new((sq[1] + 0.5) * pitch, (sq[2] + 0.5) * pitch) }, 0.05)
			end
			film(1.8)
		end`,
  hunt: `open("WordHunt")
		local Dictionary = shared("Dictionary")
		local letters = {}
		local glyphs = find("Letters"):GetChildren()
		for cell = 1, 16 do
			local at = middle(find("Tile" .. cell))
			for _, g in glyphs do
				if g:IsA("TextLabel") and (middle(g) - at).Magnitude < 8 then
					letters[cell] = string.lower(g.Text)
				end
			end
		end
		local words, seen, path, used = {}, {}, {}, {}
		local function walk(cell, word)
			used[cell] = true
			table.insert(path, cell)
			word ..= letters[cell]
			if #word >= 4 and not seen[word] and Dictionary.has(word) then
				seen[word] = true
				table.insert(words, table.clone(path))
			end
			if #word < 5 and #words < 60 then
				local x, y = (cell - 1) % 4, (cell - 1) // 4
				for dy = -1, 1 do
					for dx = -1, 1 do
						local nx, ny = x + dx, y + dy
						local nxt = ny * 4 + nx + 1
						if nx >= 0 and nx < 4 and ny >= 0 and ny < 4 and not used[nxt] then
							walk(nxt, word)
						end
					end
				end
			end
			table.remove(path)
			used[cell] = nil
		end
		for cell = 1, 16 do
			walk(cell, "")
		end
		film(0.8)
		for i = 1, #words, 3 do
			local points = {}
			for _, cell in words[i] do
				table.insert(points, middle(find("Tile" .. cell)))
			end
			a:drag(points, 0.45)
			film(0.8)
			if frames >= 300 then
				break
			end
		end`,
  classics: `open("Chess")
		local board = a:find({ Name = "Chess" }):FindFirstChild("Board", true)
		local function at(sq)
			local f, r = string.byte(sq, 1) - 97, tonumber(string.sub(sq, 2))
			local p, z = board.AbsolutePosition, board.AbsoluteSize
			return p + Vector2.new((f + 0.5) * z.X / 8, (8 - r + 0.5) * z.Y / 8)
		end
		film(0.4)
		for _, m in { { "e2", "e4" }, { "g1", "f3" } } do
			a:drag({ at(m[1]), at(m[2]) }, 0.2)
			film(1.9)
		end
		open("FourInARow")
		for _, col in { 4, 3, 5, 2 } do
			local f = a:find({ Name = "Column" .. col, ClassName = "TextButton" })
			if f then
				a:tap(f)
			end
			film(1.2)
		end`,
};

// day, stage, what the title says under the day, and the second half's title
const DAYS = [
  [3, "knockout", "Last one on the <i>ice</i> wins", "Aim. Lock in.<br><font color=#ffd84d>Hold on.</font>"],
  [4, "basketball", "I rebuilt <i>Basketball</i>", "Would you have<br><font color=#ffd84d>sunk it?</font>"],
  [5, "penalty", "Can you beat the <i>keeper?</i>", "Top corner or<br><font color=#ffd84d>bottom corner?</font>"],
  [6, "slicer", "Don't touch the <i>bomb</i>", "What's your<br><font color=#ffd84d>best score?</font>"],
  [7, "pool", "One shot at <i>8 Ball</i>", "Would you take<br><font color=#ffd84d>this shot?</font>"],
  [8, "golf", "Fewest shots <i>wins</i>", "Did you<br><font color=#ffd84d>call it?</font>"],
  [9, "sea", "Where would you <i>fire?</i>", "Pick a square<br><font color=#ffd84d>in the comments</font>"],
  [10, "hunt", "How many <i>words?</i>", "What's the longest<br><font color=#ffd84d>you can see?</font>"],
  [11, "classics", "Chess or <i>Four in a Row?</i>", "Pick your game.<br><font color=#ffd84d>I'll be waiting.</font>"],
];

async function day(browser, [n, stage, first, second]) {
  const all = fs.readdirSync(SHOTS).filter((f) => new RegExp(`(^|_)${stage}\\d{4}\\.png$`).test(f)).sort().map((f) => f.slice(0, -4));
  const want = Math.round(SECONDS * FPS);
  const frames = Array.from({ length: want }, (_, i) => all[Math.min(i, all.length - 1)]);
  const voice = JSON.parse(fs.readFileSync(path.join(WORK, `voice${n}.json`)));
  const half = Math.round(want / 2);
  const out = path.join(__dirname, `diary-day${String(n).padStart(2, "0")}.mp4`);
  await video(browser, out, [[`<div class="day"><b>Day #${n}</b>${first}</div>`, frames.slice(0, half)], [second, frames.slice(half)]], voice.words);
  await addEnd(out, out, true);
  const silent = out.replace(".mp4", ".silent.mp4");
  fs.renameSync(out, silent);
  cp.execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", silent, "-i", path.join(WORK, `voice${n}.wav`),
    "-af", "loudnorm=I=-16:TP=-1.5,apad", "-c:v", "copy", "-c:a", "aac", "-ar", "48000", "-b:a", "128k", "-shortest", "-movflags", "+faststart", out]);
  fs.unlinkSync(silent);
  console.log("made", path.basename(out));
}

module.exports = { HEAD, TAIL, GAMES };

if (require.main === module) (async () => {
  fs.mkdirSync(SHOTS, { recursive: true });
  const only = process.env.ONLY ? process.env.ONLY.split(",") : null;
  const queue = DAYS.filter((d) => !only || only.includes(d[1]));
  const browser = await chromium.launch();
  await Promise.all([0, 1, 2].map(async () => {
    while (queue.length) {
      const d = queue.shift();
      try {
        if (!fs.readdirSync(SHOTS).some((f) => f.includes(`${d[1]}0240`))) await capture(d[1], HEAD + "\t\t" + GAMES[d[1]] + TAIL);
        await day(browser, d);
      } catch (e) {
        console.log("FAILED", d[1], String(e.message || e).slice(-1500));
      }
    }
  }));
  await browser.close();
})();
