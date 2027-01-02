--!nocheck
-- What the owner asked for after playing the live game: choosing a level only
-- selects it, end screens can be put away, lists open in their own window, the
-- ways-to-play filter, the How to Play switch, and one font family everywhere.
local PHONE = Vector2.new(390, 844)
local SMALL = Vector2.new(320, 568)
local PC = Vector2.new(1440, 810)

return function(t)
	local function boot(size)
		local world = t.World.new({ pictures = true })
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = size })
		world:advance(3)
		return world, server, c
	end

	local function tap(world, c, name, settle)
		if name ~= "Close" and c:find({ Name = "HowTo" }) then
			c:key(Enum.KeyCode.Escape)
			world:advance(0.5)
		end
		local found = c:find({ Name = name, ClassName = "TextButton" })
			or c:find({ Text = name, ClassName = "TextButton" })
		t.ok(found, "no button " .. name .. "\n" .. c:tree())
		c:reveal(found)
		c:tap(found)
		world:advance(settle or 0.7)
	end

	-- Every text on screen uses the buttons' family, and none is cut short.
	local function words(c, where)
		local wrong = {}
		for _, x in
			c:findAll(function(x)
				return x:IsA("TextLabel") or x:IsA("TextButton") or x:IsA("TextBox")
			end)
		do
			if x.Text ~= "" then
				if not string.find(x.FontFace.Family, "FredokaOne") then
					table.insert(wrong, `font: "{x.Text}" {x.FontFace.Family}`)
				end
				if not x.TextFits then
					table.insert(wrong, `cut: "{x.Text}" at {x.TextSize} in {x.AbsoluteSize}`)
				end
			end
		end
		if #wrong > 0 then
			print(where .. "\n" .. table.concat(wrong, "\n"))
		end
		for _, line in wrong do
			t.ok(not string.find(line, "^font"), where .. " " .. line)
		end
	end

	local function open(world, c, id)
		tap(world, c, "SeeAll", 1)
		tap(world, c, id, 1)
	end

	for _, case in { { "small", SMALL }, { "phone", PHONE }, { "pc", PC } } do
		for _, theme in { "light", "dark" } do
			local tag = `r5-{case[1]}-{theme}`
			t.test(`the screens, {case[1]} {theme}`, function()
				local world, _, c = boot(case[2])
				local Theme = c:require(c.ctx.playerScripts.Client.Ui.Theme)
				c:run(Theme.set, theme)
				world:advance(0.5)
				local function seen(name)
					words(c, tag .. " " .. name)
					c:shot(tag .. "-" .. name)
				end
				t.ok(not c:findText("Real players"), "no XP advert on the Play screen")
				seen("home")
				open(world, c, "TicTacToe")
				tap(world, c, "Easy", 1)
				t.ok(not c:find({ Name = "Match" }), "choosing a level starts nothing")
				t.ok(not c:findText("Real players") and not c:findText("CPU and practice"), c:tree())
				seen("game")
				tap(world, c, "PlayCpu", 3)
				t.ok(c:find({ Name = "Match" }), "Play starts it")
				local function face(bar)
					local root = c:find({ Name = bar }):FindFirstChild("Card")
					return root:FindFirstChild("PlayerMark")
				end
				t.ok(face("Opponent"):FindFirstChildOfClass("Frame"), "the CPU's robot face")
				t.ok(not face("Opponent"):FindFirstChild("Face"), "the CPU has no headshot")
				local mine = face("You"):FindFirstChild("Face")
				t.ok(mine and mine.Visible and mine.Image ~= "", "your headshot")
				if c:find({ Name = "HowTo" }) then
					seen("howto")
					c:key(Enum.KeyCode.Escape)
				end
				world:advance(70)
				t.ok(c:find({ Name = "Result" }), c:tree())
				t.ok(not c:findText("Real players"), "no XP advert on the result")
				seen("result")
				tap(world, c, "CloseResult", 1)
				t.ok(not c:find({ Name = "Result" }))
				seen("board")
				tap(world, c, "SeeResult", 1)
				t.ok(c:find({ Name = "Result" }))
				tap(world, c, "CloseResult", 1)
				tap(world, c, "Leave", 1)
				t.ok(not c:find({ Name = "Match" }), "leaving works from the board")
			end)
		end
	end

	for _, case in { { "small", SMALL }, { "phone", PHONE }, { "pc", PC } } do
		for _, theme in { "light", "dark" } do
			local tag = `r5-{case[1]}-{theme}`
			t.test(`tabs, {case[1]} {theme}`, function()
				local world, server, c = boot(case[2])
				server:run(function()
					local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
					local data = Profiles.data(1)
					data.total = { w = 6, l = 2, d = 0 }
					data.games = { MiniGolf = { w = 6, l = 2, d = 0, streak = 0, bestStreak = 4 } }
					data.history = {}
					for i = 1, 12 do
						data.history[i] = {
							game = "MiniGolf",
							opponentId = 7,
							opponent = "Sam",
							outcome = "win",
							at = os.time(),
						}
					end
				end)
				local Theme = c:require(c.ctx.playerScripts.Client.Ui.Theme)
				c:run(Theme.set, theme)
				world:advance(0.5)
				local function seen(name)
					words(c, tag .. " " .. name)
					c:shot(tag .. "-" .. name)
				end

				tap(world, c, "Profile", 2)
				seen("profile")
				tap(world, c, "Levels", 1)
				t.ok(c:findText("what it takes") and not c:findText("XP a game"), "no XP advert in Levels")
				seen("levels")
				tap(world, c, "Close", 1)
				tap(world, c, "RecentMore", 1)
				t.ok(c:find({ Name = "HistoryAll" }), c:tree())
				seen("history")
				tap(world, c, "Close", 1)
				t.ok(not c:find({ Name = "HistoryAll" }))

				tap(world, c, "Social", 2)
				seen("social")

				tap(world, c, "Settings", 2)
				seen("settings")
				local row = c:find({ Name = "How to Play Popups" })
				c:reveal(row)
				c:tap(row)
				world:advance(0.5)
				local profile
				server:run(function()
					local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
					profile = Profiles.data(1)
				end)
				t.eq(profile.settings.howTo, false, "saved as off")
				t.ok(row:FindFirstChild("Cross", true).Visible, "a red cross when off")
				t.ok(not row:FindFirstChild("Tick", true).Visible)
				seen("settings-off")
				tap(world, c, "WhatsNew", 1)
				seen("whatsnew")
				tap(world, c, "Close", 1)

				tap(world, c, "Play", 2)
				-- the filter is under the day's two cards, below the fold on a small phone
				c:reveal(c:find({ Name = "Ways" }))
				world:advance(0.3)
				tap(world, c, "WayPractice", 1)
				t.ok(not c:find({ Name = "TicTacToe", ClassName = "TextButton" }), "no practice in it")
				seen("home-practice")
				tap(world, c, "WayAgainst CPU", 1)
				t.ok(c:find({ Name = "TicTacToe", ClassName = "TextButton" }), c:tree())
				tap(world, c, "SeeAll", 1)
				seen("allgames-cpu")
				tap(world, c, "WayAgainst Others", 1)
				tap(world, c, "WayAll", 1)
				seen("allgames")
				tap(world, c, "Back", 1)

				tap(world, c, "SeeAll", 1)
				tap(world, c, "TicTacToe", 1)
				tap(world, c, "Medium", 0.5)
				tap(world, c, "PlayCpu", 2)
				t.ok(c:find({ Name = "Match" }), "Play starts it")
				t.ok(not c:find({ Name = "HowTo" }), "switched off, it does not open itself")
			end)
		end
	end
end
