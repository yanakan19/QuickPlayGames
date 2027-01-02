--!nocheck
-- PLAY-041: every game opened from the app, Practice or against the CPU, then left
-- alone until it ends; and every game left part way through.
return function(t)
	local function start(id)
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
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
		world:advance(0.3)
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
		world:advance(1)
		local button = c:find({ Name = "Practice", ClassName = "TextButton" })
			or c:find({ Name = "PlayCpu" })
			or c:find({ Name = "Medium", ClassName = "TextButton" })
		t.ok(button, "nothing to press")
		c:reveal(button)
		c:tap(button)
		world:advance(6)
		t.ok(c:find({ Name = "Match" }), "no match on screen")
		return world, c
	end

	local function ids()
		local world = t.World.new()
		local server = world:startServer()
		local out = {}
		server:run(function()
			for _, info in require(game:GetService("ReplicatedStorage").Shared.Catalog).list do
				if not info.variantOf then
					table.insert(out, info.id)
				end
			end
		end)
		return out
	end

	local function each(name, play)
		t.test(name, function()
			local failed = {}
			for _, id in ids() do
				local ok, err = pcall(play, id)
				if not ok then
					table.insert(failed, `{id}: {err}`)
				end
			end
			t.ok(#failed == 0, table.concat(failed, "\n"))
		end)
	end

	each("every game ends when left alone", function(id)
		local world, c = start(id)
		for _ = 1, 900 do
			if c:find({ Name = "Result" }) then
				break
			end
			world:advance(1, { dt = 0.25 })
		end
		t.ok(c:find({ Name = "Result" }), "it did not end")
		world:advance(5)
	end)

	each("every game can be left part way through", function(id)
		local world, c = start(id)
		c:tap(c:find({ Name = "Leave", ClassName = "TextButton" }))
		world:advance(1)
		-- (Map Pin has a Confirm of its own, under the sheet.)
		for _, button in c:findAll({ Name = "Confirm", ClassName = "TextButton" }) do
			if button:FindFirstAncestor("Sheets") then
				c:tap(button)
				break
			end
		end
		world:advance(2)
		t.ok(not c:find({ Name = "Match" }), "still in the match")
		-- nothing of the game goes on behind the menu
		world:advance(30, { dt = 0.25 })
		t.ok(not c:find({ Name = "Result" }), "a result turned up later")
	end)
end
