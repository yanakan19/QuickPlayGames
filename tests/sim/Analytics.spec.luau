--!nocheck
-- ONLINE-012: the play records, from the real app.
return function(t)
	local function named(world, name)
		local out = {}
		for _, entry in world.analytics or {} do
			if entry.name == name then
				table.insert(out, entry)
			end
		end
		return out
	end

	local function setup()
		local world = t.World.new()
		local server = world:startServer()
		-- the harness skips the welcome for every other spec
		server:run(function()
			game:GetService("ServerScriptService"):SetAttribute("SkipWelcome", false)
		end)
		local c = server:join({ UserId = 1, Name = "Robin" })
		world:advance(4)
		local function call(op, payload)
			local reply
			c:run(function()
				reply = game:GetService("ReplicatedStorage").Remotes.Call:InvokeServer(op, payload)
			end)
			world:advance(1.5)
			return reply
		end
		return world, server, c, call
	end

	t.test("a newcomer's first steps, then a game started, finished and quit", function()
		local world, _, c, call = setup()
		call("Settings", { welcomed = true })
		call("Playing", { gameId = "TicTacToe", step = "start" })
		call("CpuResult", { gameId = "TicTacToe", level = "easy", outcome = "win", seconds = 30 })
		local steps = {}
		for _, entry in named(world, "Onboarding") do
			table.insert(steps, entry.step)
		end
		t.eq(steps, { 1, 2, 3, 4 })
		call("Playing", { gameId = "Sudoku", step = "start" })
		call("Playing", { gameId = "Sudoku", step = "quit" })
		call("Playing", { gameId = "Sudoku", step = "quit" })
		t.eq(#named(world, "GameStarted"), 2)
		t.eq(#named(world, "GameFinished"), 1)
		local quits = named(world, "GameQuit")
		t.eq(#quits, 1, "only once")
		t.eq(quits[1].fields, { CustomField01 = "Sudoku", CustomField02 = "practice" })
		for _, entry in world.analytics do
			for _, value in entry.fields or {} do
				t.ok(value ~= "Robin", "no names")
			end
		end
		-- leaving with a game on counts as quitting it
		call("Playing", { gameId = "Chess", step = "start" })
		c:leave()
		world:advance(3)
		t.eq(#named(world, "GameQuit"), 2)
	end)

	t.test("the daily reward and the Shop are counted", function()
		local world, _, _, call = setup()
		call("Claim")
		call("ShopRefresh")
		t.eq(#named(world, "DailyClaimed"), 1)
		t.eq(#named(world, "ShopOpened"), 1)
	end)

	t.test("a device left alone in a game tells of its start and its leaving", function()
		local world, _, c = setup()
		c:run(function()
			local Client = c.ctx.playerScripts.Client
			local Session = c:require(Client.Core.Session)
			local session = Session.cpu("TicTacToe", "easy")
			task.wait(2)
			session.destroy()
		end)
		world:advance(5)
		t.eq(#named(world, "GameStarted"), 1)
		t.eq(#named(world, "GameQuit"), 1)
	end)
end
