--!nocheck
-- Game effects: every call names one in Sound's table, and a blank asset ID plays the cue.
return function(t)
	local CUES = { tap = true, place = true, good = true, bad = true, turn = true, win = true, lose = true }

	local function open()
		local world = t.World.new()
		local c = world:startServer():join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) })
		world:advance(3)
		local Sound
		c:run(function()
			Sound = c:require(c.ctx.playerScripts.Client.Ui.Sound)
		end)
		local function play(...)
			local args = table.pack(...)
			local before = #(c.soundsPlayed or {})
			c:run(function()
				Sound.play(table.unpack(args, 1, args.n))
			end)
			world:advance(0.3)
			return (c.soundsPlayed or {})[before + 1]
		end
		return world, c, Sound, play
	end

	-- The arguments of each `Sound.play(...)` in a source file, split at the top level.
	local function calls(source: string)
		local out = {}
		for from in string.gmatch(source, "Sound%.play%(()") do
			local depth, args, start = 0, {}, from
			for i = from, #source do
				local ch = string.sub(source, i, i)
				if ch == "(" or ch == "{" or ch == "[" then
					depth += 1
				elseif (ch == ")" or ch == "}" or ch == "]") and depth > 0 then
					depth -= 1
				elseif depth == 0 and (ch == "," or ch == ")") then
					table.insert(args, string.sub(source, start, i - 1))
					start = i + 1
					if ch == ")" then
						break
					end
				end
			end
			table.insert(out, args)
		end
		return out
	end

	-- The names an argument can come to: its strings, less the ones only compared with.
	local function names(arg: string)
		local out = {}
		for name in string.gmatch((string.gsub(arg, '[=~]=%s*"%w*"', "")), '"(%w+)"') do
			table.insert(out, name)
		end
		return out
	end

	t.test("every game's sounds are in the table", function()
		local world, _, Sound = open()
		local used, count = {}, 0
		for path, file in world.files do
			if string.match(path, "^client/") and path ~= "client/Ui/Sound.luau" then
				for _, args in calls(file.source) do
					count += 1
					for _, cue in names(args[1]) do
						t.ok(CUES[cue], `{path}: no cue called {cue}`)
					end
					for _, sfx in names(args[2] or "") do
						t.ok(Sound.ids[sfx], `{path}: no effect called {sfx}`)
						used[sfx] = true
					end
				end
			end
		end
		t.ok(count > 150, "found the calls")
		-- flap is for Bumble Dash
		for sfx in Sound.ids do
			t.ok(used[sfx] or sfx == "flap", `nothing plays {sfx}`)
		end
	end)

	t.test("a blank ID plays the cue, and an uploaded one plays the effect", function()
		local _, _, Sound, play = open()
		for sfx in Sound.ids do
			Sound.ids[sfx] = ""
			t.eq(play("place", sfx).id, "rbxasset://sounds/snap.mp3", sfx)
		end
		t.eq(play("good").id, "rbxasset://sounds/electronicpingshort.wav")
		for sfx in Sound.ids do
			Sound.ids[sfx] = "42"
			local heard = play("place", sfx)
			t.eq(heard.name, sfx)
			t.eq(heard.id, "rbxassetid://42")
		end
		Sound.level = "off"
		t.ok(not play("place", "wood"), "off is silent")
	end)

	t.test("effects are quieter when soft, few at once, and reused", function()
		local world, c, Sound, play = open()
		Sound.ids.billiard = "rbxassetid://7"
		local function voices()
			local out = {}
			c:run(function()
				for _, child in game:GetService("SoundService"):GetChildren() do
					if child.Name == "billiard" then
						table.insert(out, child)
					end
				end
			end)
			return out
		end
		play("tap", "billiard")
		local loud = voices()[1]
		t.ok(loud.Volume == 0.5 and loud.PlaybackSpeed > 0.93 and loud.PlaybackSpeed < 1.07)
		Sound.level = "soft"
		play("tap", "billiard", 0)
		t.near(voices()[2].Volume, 0.5 * 0.4 * 0.4, 0.001)
		world:advance(1)
		local before = #c.soundsPlayed
		c:run(function()
			for _ = 1, 20 do
				Sound.play("tap", "billiard")
			end
		end)
		t.eq(#c.soundsPlayed, before + 1, "too close together")
		for _ = 1, 10 do
			play("tap", "billiard")
		end
		t.eq(#voices(), 3)
	end)
end
