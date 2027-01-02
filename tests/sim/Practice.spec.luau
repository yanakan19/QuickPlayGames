--!nocheck
-- Practice on the games whose two-player match is a race: nothing of theirs is drawn,
-- their absence ends nothing, and your own best is kept. Real app, on a phone.
return function(t)
	local function open(id)
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
		world:advance(3)
		local Store = c:require(c.ctx.playerScripts.Client.Core.Store)
		c:run(function()
			local settings = table.clone(Store.get("settings"))
			settings.howToSeen = setmetatable({}, {
				__index = function()
					return true
				end,
			})
			Store.set("settings", settings)
		end)
		for _, s in c:findAll({ ClassName = "ScrollingFrame" }) do
			s.CanvasPosition = Vector2.new()
		end
		world:advance(0.2)
		local card = c:find({ Name = id, ClassName = "TextButton" })
		local scroll = card.Parent
		while scroll do
			if scroll:IsA("ScrollingFrame") then
				local at = card.AbsolutePosition - scroll.AbsolutePosition
				local past = at + card.AbsoluteSize - scroll.AbsoluteSize
				scroll.CanvasPosition += Vector2.new(math.max(0, past.X + 8), math.max(0, past.Y + 80))
				world:advance(0.2)
			end
			scroll = scroll.Parent
		end
		c:tap(card)
		world:advance(0.8)
		c:tap(c:find({ Name = "Practice", ClassName = "TextButton" }))
		world:advance(4.5)
		t.ok(not c:find({ Name = "Opponent" }), "there is an opponent bar")
		t.eq(c:find({ Name = "ToBeat" }).Text, "No best yet")
		local view = c:find({ Name = id, ClassName = "Frame" })
		return world, c, view, Store
	end

	local function over(c)
		return c:find({ Name = "Result" })
	end

	local function wait(world, c, seconds)
		for _ = 1, seconds * 2 do
			if over(c) then
				break
			end
			world:advance(0.5)
		end
		world:advance(3)
		t.ok(over(c), "the game did not end")
	end

	local function best(Store, id)
		local mark = Store.get("profile").marks[id .. "/practice"]
		-- a car left in its lane can crash on the first row, for a best of 0
		t.ok(mark and mark.all, "no practice best")
		t.ok(not Store.get("profile").marks[id], "it was kept as one against people")
	end

	t.test("lane dodger", function()
		local world, c, view, Store = open("LaneDodger")
		-- an open road at first: a game of a few seconds does not count
		local shared = c.ctx.globals.game:GetService("ReplicatedStorage").Shared
		local Rules = c:require(shared.Games.LaneDodger.Rules)
		local row = Rules.row
		Rules.row = function(seed, i)
			return if i < 8 then { false, false, false } else row(seed, i)
		end
		t.ok(not view:FindFirstChild("TheirCar", true).Visible)
		c:shot("practice_lanedodger")
		wait(world, c, 100)
		c:shot("practice_lanedodger_result")
		best(Store, "LaneDodger")
		t.ok(Store.get("profile").marks["LaneDodger/practice"].all >= 7)
	end)

	t.test("brick breaker", function()
		local world, c, view, Store = open("BrickBreaker")
		t.ok(not view:FindFirstChild("Rival", true).Parent.Visible)
		world:advance(3)
		c:shot("practice_brickbreaker")
		wait(world, c, 100)
		c:shot("practice_brickbreaker_result")
		best(Store, "BrickBreaker")
	end)

	t.test("stop the clock", function()
		local world, c, view, Store = open("StopTheClock")
		t.ok(not view:FindFirstChild("Theirs", true).Visible)
		local stops, shot = 0, false
		for _ = 1, 600 do
			if over(c) then
				break
			end
			local stop = view:FindFirstChild("Stop", true)
			if stop.Active then
				-- on the target: the label says what to count to
				local target = tonumber(string.match(view:FindFirstChild("Target", true).Text, "[%d%.]+$"))
				world:advance(target)
				c:tap(stop)
				stops += 1
				world:advance(2)
				if not shot then
					shot = true
					t.ok(not view:FindFirstChild("TheirsTime", true).Visible)
					t.ok(not c:findText("Them"), "they are named")
					c:shot("practice_clock")
				end
			end
			world:advance(0.25)
		end
		world:advance(3)
		t.eq(stops, 5, "every round is played")
		c:shot("practice_clock_result")
		best(Store, "StopTheClock")
	end)

	t.test("minesweeper", function()
		local world, c, view, Store = open("Minesweeper")
		t.ok(not view:FindFirstChild("Theirs", true).Visible)
		c:shot("practice_mines")
		for i = 1, 81 do
			local cell = view:FindFirstChild("Cell" .. i, true)
			if not over(c) and cell.Text == "" and not cell:FindFirstChild("Marker") then
				c:tap(cell)
				world:advance(0.2)
				if cell:FindFirstChild("Marker") then
					world:advance(10)
				end
			end
		end
		wait(world, c, 5)
		c:shot("practice_mines_result")
		best(Store, "Minesweeper")
	end)

	t.test("fruit slicer", function()
		local world, c, view, Store = open("FruitSlicer")
		local board = view.AbsoluteSize
		local at = view.AbsolutePosition
		for _ = 1, 140 do
			if over(c) then
				break
			end
			for _, y in { 0.3, 0.55 } do
				c:drag({ at + board * Vector2.new(0.15, y), at + board * Vector2.new(0.85, y) }, 0.1)
			end
			world:advance(0.4)
		end
		wait(world, c, 5)
		c:shot("practice_fruit_result")
		best(Store, "FruitSlicer")
	end)

	t.test("every game is Practice or Against CPU, never both", function()
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin" })
		world:advance(3)
		local Games = c:require(c.ctx.playerScripts.Client.Core.Games)
		local alone, against = 0, 0
		for _, info in Games.available() do
			t.ok(Games.solo(info.id) ~= Games.hasCpu(info.id), info.id)
			if Games.solo(info.id) then
				alone += 1
				t.ok(info.best or info.practiceBest, info.id .. " keeps no best")
			else
				against += 1
			end
		end
		t.ok(alone > 0 and against > 0)
		local reply
		c:run(function()
			local remotes = game:GetService("ReplicatedStorage").Remotes
			reply = remotes.Call:InvokeServer("CpuResult", {
				gameId = "LaneDodger",
				level = "hard",
				outcome = "win",
				seconds = 60,
			})
		end)
		world:advance(0.5)
		t.ok(not reply.ok, "no CPU to have beaten")
	end)
end
