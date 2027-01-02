--!nocheck
-- The daily challenge: one try a day, picked, run and scored by the server.
local PHONE = Vector2.new(390, 844)
local SMALL = Vector2.new(320, 568)
local PC = Vector2.new(1440, 810)

return function(t)
	local function boot(viewport, names)
		local world = t.World.new()
		local server = world:startServer()
		local clients = {}
		for i, name in names or { "Robin" } do
			clients[i] = server:join({ UserId = i, Name = name, viewport = viewport or PHONE })
		end
		world:advance(3)
		return world, server, table.unpack(clients)
	end

	local function call(world, c, op, payload)
		local reply
		c:run(function()
			local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
			reply = remotes.Call:InvokeServer(op, payload)
		end)
		world:advance(0.5)
		return reply
	end

	local function find(c, name)
		return c:find({ Name = name })
	end

	local function tap(world, c, name, settle)
		local found = find(c, name)
		t.ok(found, "no " .. name .. "\n" .. c:tree())
		c:reveal(found)
		c:tap(found)
		world:advance(settle or 0.8)
	end

	t.test("one scored try a day, the same puzzle for everyone, and a new one tomorrow", function()
		local world, server, a, b = boot(PHONE, { "Robin", "Sam" })
		local first = call(world, a, "Daily")
		t.ok(first.ok and not first.data.played, "not played yet")
		local startA = call(world, a, "DailyStart")
		local startB = call(world, b, "DailyStart")
		t.ok(startA.ok and startB.ok)
		t.eq(startA.data.gameId, startB.data.gameId)
		t.eq(startA.data.state, startB.data.state, "the same puzzle")
		t.ok(startA.data.state.answer == nil and startA.data.state.seed == nil, "nothing secret is sent")
		t.ok(not call(world, a, "DailyStart").ok, "no second try")
		t.ok(call(world, a, "Daily").data.played)
		t.ok(call(world, a, "DailyQuit", { matchId = startA.data.matchId }).ok)
		t.ok(not call(world, a, "DailyStart").ok, "quitting spends it")
		-- gone and back again: still spent
		a:leave()
		world:advance(5)
		local back = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(5)
		t.ok(not call(world, back, "DailyStart").ok, "rejoining gives no new try")
		world:advance(86400, { dt = 30 })
		local again = call(world, back, "DailyStart")
		t.ok(again.ok, again.err)
		t.ok(again.data.gameId ~= startA.data.gameId, "another game")
	end)

	t.test("a data store outage closes the challenge without spending the try", function()
		local world, _, a = boot()
		world.dataStoreFailure = function(_, store)
			return if store == "Daily1" then "down" else nil
		end
		local reply = call(world, a, "DailyStart")
		t.ok(not reply.ok)
		t.ok(reply.err:find("couldn't load"), reply.err)
		t.ok(not call(world, a, "Daily").data.played)
		world.dataStoreFailure = nil
		t.ok(call(world, a, "DailyStart").ok)
	end)

	t.test("a finished run is scored by the server and listed for the day", function()
		local world, server, a = boot()
		local score
		server:run(function()
			local Shared = require(game:GetService("ReplicatedStorage").Shared.Daily)
			Shared.games = { "Game2048" }
		end)
		local reply = call(world, a, "DailyStart")
		t.ok(reply.ok, reply.err)
		local ended
		a:run(function()
			local remotes = game:GetService("ReplicatedStorage").Remotes
			remotes.Push.OnClientEvent:Connect(function(kind, payload)
				if kind == "end" then
					ended = payload
				end
			end)
		end)
		world:advance(3.5)
		-- made-up numbers are refused; real swipes count
		a:run(function()
			local remotes = game:GetService("ReplicatedStorage").Remotes
			remotes.Act:FireServer(reply.data.matchId, { dir = 9, n = 1 })
			for n, dir in { 1, 3, 2, 4, 1, 3, 2, 4 } do
				remotes.Act:FireServer(reply.data.matchId, { dir = dir, n = n })
				task.wait(0.2)
			end
		end)
		world:advance(130)
		t.ok(ended, "never ended")
		score = ended.value
		t.ok(score == ended.result.score[1] or score == nil)
		t.ok(score and score > 0, "no points")
		t.eq(ended.xp.gained, 0)
		t.eq(call(world, a, "Daily").data.value, score)
		local board = call(world, a, "DailyBoard").data
		t.eq(#board.rows, 1)
		t.eq(board.rows[1].value, score)
		t.eq(board.rank, 1)
	end)

	t.test("someone hidden from leaderboards is not listed", function()
		local world, server, a = boot()
		server:run(function()
			local Shared = require(game:GetService("ReplicatedStorage").Shared.Daily)
			Shared.games = { "Game2048" }
		end)
		t.ok(call(world, a, "Settings", { leaderboards = false }).ok)
		local reply = call(world, a, "DailyStart")
		world:advance(3.5)
		a:run(function()
			local remotes = game:GetService("ReplicatedStorage").Remotes
			for n, dir in { 1, 3, 2, 4 } do
				remotes.Act:FireServer(reply.data.matchId, { dir = dir, n = n })
				task.wait(0.2)
			end
		end)
		world:advance(130)
		local board = call(world, a, "DailyBoard").data
		t.eq(#board.rows, 0)
		t.ok(board.hidden)
	end)

	for tag, size in { small = SMALL, phone = PHONE, pc = PC } do
		t.test("the card, the popup and the game: " .. tag, function()
			local world, _, a = boot(size)
			local card = find(a, "DailyCard")
			t.ok(card, a:tree())
			t.ok(find(a, "DailyLine").Text:find("One Try a Day"), find(a, "DailyLine").Text)
			t.ok(find(a, "DailyLine").TextFits, "card line cut")
			a:shot("daily_home_" .. tag)
			tap(world, a, "DailyCard", 1)
			t.ok(find(a, "DailySheet"), a:tree())
			a:shot("daily_sheet_" .. tag)
			tap(world, a, "DailyPlay", 1.5)
			t.ok(find(a, "Match"), a:tree())
			t.ok(not find(a, "HowTo"), "nothing covers the countdown")
			world:advance(4)
			a:shot("daily_match_" .. tag)
			tap(world, a, "Leave", 1)
			t.ok(a:findText("Leaving ends today's try"), a:tree())
			a:tap(a:find({ Text = "Leave Game", ClassName = "TextButton" }))
			world:advance(1.5)
			t.ok(find(a, "DailyLine").Text:find("Done Today"), find(a, "DailyLine").Text)
			t.eq(find(a, "DailyChip").Text, "Scores")
			tap(world, a, "DailyCard", 1)
			t.ok(not find(a, "DailyPlay"), "no second try")
			t.ok(find(a, "DailyMine"), a:tree())
		end)
	end

	t.test("the result of a finished run offers the scores, not another go", function()
		local world, server, a = boot(SMALL)
		server:run(function()
			require(game:GetService("ReplicatedStorage").Shared.Daily).games = { "Game2048" }
		end)
		tap(world, a, "DailyCard", 1)
		tap(world, a, "DailyPlay", 1.5)
		world:advance(130)
		t.ok(find(a, "DailyScores"), a:tree())
		t.ok(not find(a, "PlayAgain") and not find(a, "ChangeOpponent") and not find(a, "BoardRematch"))
		a:shot("daily_result_small")
	end)
end
