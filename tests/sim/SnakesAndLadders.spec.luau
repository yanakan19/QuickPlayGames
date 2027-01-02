--!nocheck
-- Snakes and Ladders inside the real app against the CPU, played with real taps and keys.
return function(t)
	local RUNS = {
		{ "phone", Vector2.new(390, 844), "light" },
		{ "pc", Vector2.new(1280, 800), "dark" },
		{ "small", Vector2.new(360, 640), "dark" },
		{ "small", Vector2.new(360, 640), "light", true },
	}

	local function open(viewport, theme, less)
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = viewport })
		world:advance(3)
		c:run(function()
			local Store = c:require(c.ctx.playerScripts.Client.Core.Store)
			local settings = table.clone(Store.get("settings"))
			settings.howToSeen = setmetatable({}, {
				__index = function()
					return true
				end,
			})
			Store.set("settings", settings)
		end)
		-- the phone plays with the uploaded picture, the rest with frames
		if viewport.X == 390 then
			c:run(function()
				c:require(c.ctx.playerScripts.Client.Ui.Images).sheets["play-snakes"] =
					"rbxasset://harness/play-snakes.png"
			end)
		end
		c:run(c:require(c.ctx.playerScripts.Client.Ui.Theme).set, theme)
		if less then
			c:run(function()
				c:require(c.ctx.playerScripts.Client.Ui.Motion).less = true
			end)
		end
		for _, s in c:findAll({ ClassName = "ScrollingFrame" }) do
			s.CanvasPosition = Vector2.new()
		end
		world:advance(0.2)
		local card = c:find({ Name = "SnakesAndLadders", ClassName = "TextButton" })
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
		c:tap(c:find({ Name = "Medium", ClassName = "TextButton" }) or c:find({ Text = "Medium" }))
		world:advance(0.3)
		c:tap(c:find({ Name = "PlayCpu" }))
		world:advance(4.5)
		return world, c
	end

	for _, run in RUNS do
		local name = `snakes_{run[1]}_{run[3]}{if run[4] then "_less" else ""}`
		t.test(name, function()
			local world, c = open(run[2], run[3], run[4])
			local view = c:find({ Name = "SnakesAndLadders", ClassName = "Frame" })
			local function find(label)
				return view:FindFirstChild(label, true)
			end
			local shots = {}
			local function shot(tag)
				if not shots[tag] then
					shots[tag] = true
					c:shot(name .. "_" .. tag)
				end
			end
			local function over()
				return c:find({ Name = "Result" }) or c:findText("See result") or c:findText("Rematch")
			end
			shot("start")
			local rolls = 0
			for _ = 1, 1500 do
				if over() then
					break
				end
				local roll = find("Roll")
				if roll.Active then
					c:tap(roll)
					rolls += 1
					world:advance(0.4)
					shot("die")
					world:advance(0.6)
					shot("hop")
				end
				world:advance(0.4)
				local status = find("Status").Text
				if string.find(status, "ladder") then
					shot("ladder")
				elseif string.find(status, "snake!") then
					shot("snake")
				end
				if rolls == 8 then
					shot("mid")
				end
			end
			t.ok(rolls >= 3)
			t.ok(over(), "the match did not end")
			world:advance(3)
			shot("result")
		end)
	end
end
