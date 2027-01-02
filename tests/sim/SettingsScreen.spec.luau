--!nocheck
-- Settings does what it says and is saved; What's New opens by itself only after
-- an update, and only for someone who has played.
local PHONE = Vector2.new(390, 844)
local WIDE = Vector2.new(1440, 810)

return function(t)
	local function button(c, name)
		return c:find({ Name = name, ClassName = "TextButton" })
	end

	local function tap(world, c, name, settle)
		local found = button(c, name)
		t.ok(found, "no button " .. name .. "\n" .. c:tree())
		c:reveal(found)
		c:tap(found)
		world:advance(settle or 0.6)
	end

	local function saved(server)
		local out
		server:run(function()
			out = require(game:GetService("ServerScriptService").Server.Systems.Profiles).data(1).settings
		end)
		return out
	end

	local function module(c, folder, name)
		local out
		c:run(function()
			local from = game:GetService("Players").LocalPlayer.PlayerScripts
			for _, found in from:GetDescendants() do
				if found.Name == name and found.Parent.Name == folder then
					out = require(found)
				end
			end
		end)
		return out
	end

	for _, case in { { "phone", PHONE }, { "wide", WIDE } } do
		t.test("settings on " .. case[1], function()
			local world = t.World.new()
			local server = world:startServer()
			local c = server:join({ UserId = 1, Name = "Robin", viewport = case[2] })
			world:advance(3)
			t.ok(not c:findText("First release"), "nothing to catch up on for someone new")
			tap(world, c, "Settings", 1)
			c:shot("settings-light-" .. case[1])

			tap(world, c, "Dark")
			t.eq(saved(server).theme, "dark")
			t.eq(module(c, "Ui", "Theme").name, "dark")
			c:shot("settings-dark-" .. case[1])
			local function level(row, name)
				local found = c:find({ Name = row, ClassName = "Frame" })
				t.ok(found, "no row " .. row .. "\n" .. c:tree())
				local pill = found:FindFirstChild(name, true)
				c:reveal(pill)
				c:tap(pill)
				world:advance(0.6)
			end
			level("GameSounds", "Soft")
			t.eq(saved(server).sound, "soft")
			t.eq(module(c, "Ui", "Sound").level, "soft")
			level("GameSounds", "Off")
			t.eq(saved(server).sound, "off")
			level("Music", "Loud")
			t.eq(saved(server).music, "loud")
			t.eq(module(c, "Ui", "Music").level, "loud")
			tap(world, c, "Vibration")
			t.eq(saved(server).haptics, false)
			tap(world, c, "Less Movement")
			t.eq(saved(server).lessMovement, true)
			t.eq(module(c, "Ui", "Motion").less, true)
			tap(world, c, "Colour-Blind Symbols")
			t.eq(saved(server).colourBlind, true)
			tap(world, c, "Nobody")
			t.eq(saved(server).invites, "nobody")
			tap(world, c, "Show Me on Leaderboards")
			t.eq(saved(server).leaderboards, false)
			tap(world, c, "Quick Messages from Opponents")
			t.eq(saved(server).quickMessages, false)
			-- Off, then on again: every game's How to Play will show once more.
			saved(server).howToSeen.Chess = true
			tap(world, c, "How to Play Popups")
			t.eq(saved(server).howTo, false)
			tap(world, c, "How to Play Popups")
			t.eq(saved(server).howTo, true)
			t.eq(saved(server).howToSeen, {})
			tap(world, c, "GameGuide", 1)
			t.ok(c:find({ Name = "XpInfo" }), c:tree())
			c:shot("game-guide-" .. case[1])
			tap(world, c, "Close", 1)
			tap(world, c, "WhatsNew", 1)
			t.ok(c:findText("First release"), c:tree())
			c:shot("whats-new-" .. case[1])
			tap(world, c, "Close", 1)
			t.ok(not c:findText("First release"))
		end)
	end

	for _, case in { { "phone", PHONE }, { "wide", WIDE } } do
		for _, theme in { "light", "dark" } do
			t.test(`pictures on, {case[1]} {theme}`, function()
				local world = t.World.new({ pictures = true })
				local server = world:startServer()
				local c = server:join({ UserId = 1, Name = "Robin", viewport = case[2] })
				world:advance(3)
				tap(world, c, "Settings", 1)
				if theme == "dark" then
					tap(world, c, "Dark")
				end
				c:shot(`pic-settings-{case[1]}-{theme}`)
				tap(world, c, "WhatsNew", 1)
				c:shot(`pic-news-{case[1]}-{theme}`)
				tap(world, c, "Close", 1)
				tap(world, c, "Play", 1)
				c:shot(`pic-home-{case[1]}-{theme}`)
			end)
		end
	end

	t.test("sound levels set the volumes, and the music loops its list", function()
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(3)
		local function heard(name)
			local out
			c:run(function()
				out = game:GetService("SoundService"):FindFirstChild(name)
			end)
			return out
		end
		local shipped = module(c, "Ui", "Music").tracks
		t.ok(#shipped > 0, "there is music to play")
		t.eq(heard("Music").SoundId, shipped[1])

		-- Someone who turned music off hears none when they come back.
		server:run(function()
			local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
			Profiles.data(1).settings.music = "off"
		end)
		c:leave()
		world:advance(10)
		c = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(3)
		local Sound, Music = module(c, "Ui", "Sound"), module(c, "Ui", "Music")
		t.ok(not heard("Music"), "silent when off")
		local function volume(level)
			c:run(function()
				Sound.level = level
				Sound.play("win")
			end)
			return heard("win").Volume
		end
		t.eq(volume("loud"), 0.45)
		t.near(volume("soft"), 0.18, 0.001)
		c:run(function()
			Music.tracks = {}
			Music.set("soft")
		end)
		t.ok(not heard("Music"), "silent with no tracks")
		c:run(function()
			Music.tracks = { "rbxassetid://1", "rbxassetid://2" }
			Music.set("soft")
		end)
		world:advance(1)
		local music = heard("Music")
		t.eq(music.SoundId, "rbxassetid://1")
		t.eq(music.Volume, 0.15)
		c:run(function()
			Music.set("loud")
		end)
		t.eq(music.Volume, 0.35)
		-- The harness never gives a length, as a track that failed to load would not.
		world:advance(20)
		t.eq(music.SoundId, "rbxassetid://2")
		-- After a whole round of failures it waits a minute, then starts again.
		world:advance(80)
		t.eq(music.SoundId, "rbxassetid://1")
		c:run(function()
			Music.set("off")
		end)
		t.eq(music.IsPlaying, false)
	end)

	t.test("what's new opens once for someone who has played", function()
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(3)
		server:run(function()
			local Profiles = require(game:GetService("ServerScriptService").Server.Systems.Profiles)
			local data = Profiles.data(1)
			data.xp, data.settings.whatsNew = 100, "0.9"
		end)
		local newest = server:run(function()
			return require(game:GetService("ReplicatedStorage").Shared.Versions)[1]
		end)
		c:leave()
		world:advance(10)
		c = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(5)
		t.ok(c:findText(newest.title), c:tree())
		tap(world, c, "Close", 1)
		t.eq(saved(server).whatsNew, newest.version)
		c:leave()
		world:advance(10)
		c = server:join({ UserId = 1, Name = "Robin", viewport = PHONE })
		world:advance(5)
		t.ok(not c:findText(newest.title), "only once")
	end)
end
