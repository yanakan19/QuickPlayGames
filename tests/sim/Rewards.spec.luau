--!nocheck
-- The daily reward and the win streak rewards: counted and saved by the server.
local PHONE = Vector2.new(390, 844)
local SMALL = Vector2.new(320, 568)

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
			reply = game:GetService("ReplicatedStorage").Remotes.Call:InvokeServer(op, payload or {})
		end)
		world:advance(0.5)
		return reply
	end

	t.test("once a day by the server's clock, kept over a rejoin, unlocking at 3 days", function()
		local world, server, a = boot()
		local first = call(world, a, "Claim")
		t.ok(first.ok, first.err)
		t.eq(first.data.claim.streak, 1)
		t.ok(not call(world, a, "Claim").ok, "twice in a day")
		a:leave()
		world:advance(5)
		a = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(5)
		t.ok(not call(world, a, "Claim").ok, "rejoining gives no second claim")
		for day = 2, 3 do
			world:advance(86400, { dt = 30 })
			local reply = call(world, a, "Claim")
			t.eq(reply.data.claim.streak, day)
			t.eq(reply.data.unlocked, if day == 3 then { "Regular flair" } else {})
		end
		t.ok(call(world, a, "SetFlairs", { flairs = { "regular" } }).ok)
		t.ok(not call(world, a, "SetFlairs", { flairs = { "devoted" } }).ok)
		t.ok(not call(world, a, "Settings", { theme = "sunset" }).ok, "not unlocked yet")
		-- a missed day starts again
		world:advance(2 * 86400, { dt = 60 })
		t.eq(call(world, a, "Claim").data.claim.streak, 1)
	end)

	t.test("14 days unlock the Sunset theme, and it can be chosen in Settings", function()
		local world, server, a = boot()
		server:run(function()
			local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
			Profiles.data(1).claim = { day = math.floor(os.time() / 86400) - 1, streak = 13, best = 13 }
		end)
		local reply = call(world, a, "Claim")
		t.eq(reply.data.unlocked, { "Sunset theme" })
		t.ok(call(world, a, "Settings", { theme = "sunset" }).ok)
		t.ok(call(world, a, "Settings", { theme = "light" }).ok)
	end)

	t.test("the card claims with one tap and fits a small phone", function()
		for _, size in { SMALL, PHONE } do
			local world, _, a = boot(size)
			local card = a:find({ Name = "RewardCard" })
			t.ok(card, a:tree())
			t.eq(a:find({ Name = "RewardChip" }).Text, "Claim")
			a:reveal(card)
			a:tap(card)
			world:advance(1.5)
			t.eq(a:find({ Name = "RewardChip" }).Text, "Claimed")
			local line = a:find({ Name = "RewardLine" })
			t.ok(line.Text:find("1 Day in a Row"), line.Text)
			t.ok(line.TextFits, "cut: " .. line.Text)
			a:shot(`reward_{size.X}`)
		end
	end)

	t.test("a win the other player gave up does not move the win streak rewards", function()
		local world, server, a, b = boot(PHONE, { "Ann", "Bob" })
		server:run(function()
			local Records = require(game:GetService("ServerScriptService").Server.Systems.Records)
			local function play(quitter, seconds)
				Records.record({
					gameId = "TicTacToe",
					players = { { userId = 1, name = "Ann" }, { userId = 2, name = "Bob" } },
					result = { winner = 1, reason = "x" },
					seconds = seconds,
					quitter = quitter,
				})
			end
			local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
			local data = Profiles.data(1)
			play(2, 100)
			assert(data.fairRun == 0, "a forfeit counted")
			play(nil, 5)
			assert(data.fairRun == 0, "a five second game counted")
			play(nil, 60)
			assert(data.fairRun == 1, "a played win did not count")
			for _ = 1, 5 do
				play(nil, 60)
			end
			assert(data.fairRun == 1, "the same person over and over counted: " .. data.fairRun)
		end)
		t.eq(#world.errors, 0)
	end)
end
