--!nocheck
-- The welcome: only for someone brand new, once, skippable, ending in a game.
local SMALL = Vector2.new(320, 568)
local PC = Vector2.new(1440, 810)

return function(t)
	local function boot(viewport)
		local world = t.World.new({ welcome = true })
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = viewport or SMALL })
		world:advance(4)
		return world, server, c
	end

	local function tap(world, c, name, settle)
		local found = c:find({ Name = name })
		t.ok(found, "no " .. name .. "\n" .. c:tree())
		c:reveal(found)
		c:tap(found)
		world:advance(settle or 0.8)
	end

	for tag, size in { small = SMALL, pc = PC } do
		t.test("three cards, then an easy game, and never again: " .. tag, function()
			local world, server, c = boot(size)
			t.ok(c:find({ Name = "WelcomeSheet" }), c:tree())
			c:shot("welcome_1_" .. tag)
			tap(world, c, "WelcomeNext")
			tap(world, c, "WelcomeNext")
			t.eq(c:find({ Name = "WelcomeNext" }).Text, "Play My First Game")
			c:shot("welcome_3_" .. tag)
			tap(world, c, "WelcomeNext", 2)
			t.ok(c:find({ Name = "Match" }), c:tree())
			c:leave()
			world:advance(5)
			c = server:join({ UserId = 1, Name = "Robin", viewport = size })
			world:advance(5)
			t.ok(not c:find({ Name = "WelcomeSheet" }), "shown twice")
		end)
	end

	t.test("Skip closes it for good", function()
		local world, server, c = boot()
		tap(world, c, "WelcomeSkip")
		t.ok(not c:find({ Name = "WelcomeSheet" }) and not c:find({ Name = "Match" }))
		c:leave()
		world:advance(5)
		c = server:join({ UserId = 1, Name = "Robin", viewport = SMALL })
		world:advance(5)
		t.ok(not c:find({ Name = "WelcomeSheet" }), "shown twice")
	end)

	t.test("someone who has played before never sees it", function()
		local world = t.World.new({ welcome = true })
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = SMALL })
		world:advance(4)
		server:run(function()
			local data = require(game:GetService("ServerScriptService").Server.Systems.Profiles).data(1)
			data.played, data.xp = 3, 90
			data.settings.welcomed, data.settings.whatsNew = nil, ""
		end)
		c:leave()
		world:advance(5)
		c = server:join({ UserId = 1, Name = "Robin", viewport = SMALL })
		world:advance(5)
		t.ok(not c:find({ Name = "WelcomeSheet" }))
	end)
end
