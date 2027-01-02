-- Mounts the Word Rescue view on its own and drives it with real Rules.

local CASES = {
	{ name = "tiny", viewport = Vector2.new(320, 568), area = Vector2.new(288, 340) },
	{ name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) },
	{ name = "pc", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) },
}

return function(t)
	local function stage(case, options)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = case.viewport })
		world:advance(1)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.WordRescue.Rules)
		local Words = client:require(shared.Games.WordRescue.Words)
		local View = client:require(scripts.Games.WordRescueView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, Rules = Rules, sent = {} }
		s.state = Rules.new(4, 1, options)
		local queue, busy = {}, false
		local function pump()
			if busy then
				return
			end
			busy = true
			while queue[1] do
				local item = table.remove(queue, 1)
				s.view.update(item.state, item.events)
			end
			busy = false
		end
		function s.push(events)
			local mine = {}
			for _, event in events do
				if event.only == nil or event.only == 1 then
					table.insert(mine, event)
				end
			end
			table.insert(queue, { state = Rules.view(s.state, 1), events = mine })
			globals.task.delay(0.1, pump)
		end
		function s.act(seat, action)
			t.ok(Rules.validate(s.state, seat, action, 1), "an illegal move was sent")
			s.push(Rules.apply(s.state, seat, action, 1))
		end
		function s.word(seat)
			return Words[s.state.order[s.state.seats[seat].at]].word
		end

		client:run(function()
			local gui = globals.Instance.new("ScreenGui")
			gui.Name = "Stage"
			gui.DisplayOrder = 100
			local back = globals.Instance.new("TextButton")
			back.Text = ""
			back.AutoButtonColor = false
			back.Size = UDim2.fromScale(1, 1)
			Theme.bind(back, { BackgroundColor3 = "bg" })
			back.Parent = gui
			local area = globals.Instance.new("Frame")
			area.BackgroundTransparency = 1
			area.AnchorPoint = Vector2.new(0.5, 0.5)
			area.Position = UDim2.fromScale(0.5, 0.5)
			area.Size = UDim2.fromOffset(case.area.X, case.area.Y)
			area.Parent = back
			gui.Parent = client.player.PlayerGui
			s.area = area
			s.view = View.mount({
				parent = area,
				seat = 1,
				state = Rules.view(s.state, 1),
				act = function(action)
					table.insert(s.sent, action)
					s.act(1, action)
				end,
				now = function()
					return 1
				end,
			})
			s.view.setTurn(true)
		end)
		world:advance(0.3)

		function s.find(name)
			return client:find(function(x)
				return x.Name == name and x:IsDescendantOf(s.area)
			end)
		end
		function s.theme(name)
			client:run(function()
				Theme.set(name)
			end)
			world:advance(0.4)
		end
		function s.tap(letter)
			client:tap(s.find("Key" .. string.upper(letter)))
			world:advance(0.4)
		end
		function s.shown()
			local text = ""
			for i = 1, 9 do
				local slot = s.find("Slot" .. i)
				if slot then
					local letter = slot:FindFirstChild("Letter").Text
					text ..= if letter == "" then "_" else string.lower(letter)
				end
			end
			return text
		end
		return s
	end

	local function wrongOnes(word)
		local out = {}
		for letter in string.gmatch("qzxjvkwyfbghmp", ".") do
			if not string.find(word, letter, 1, true) then
				table.insert(out, letter)
			end
		end
		return out
	end

	for _, case in CASES do
		t.test("WordRescue " .. case.name .. ": fits, taps, pops, solves, loses, ends", function()
			local s = stage(case)
			local low = s.area.AbsolutePosition
			local high = low + s.area.AbsoluteSize
			for letter in string.gmatch("QWERTYUIOPASDFGHJKLZXCVBNM", ".") do
				local key = s.find("Key" .. letter)
				local at, size = key.AbsolutePosition, key.AbsoluteSize
				t.ok(size.X >= 24 and size.Y >= 44, "key too small")
				t.ok(at.X >= low.X - 0.5 and at.Y + size.Y <= high.Y + 0.5, "key outside")
			end
			local first = s.word(1)
			t.eq(s.shown(), string.rep("_", #first))
			s.theme("dark")
			s.client:shot(`wordrescue_{case.name}_start_dark`)
			s.tap(wrongOnes(first)[1])
			s.tap(wrongOnes(first)[2])
			s.tap(string.sub(first, 1, 1))
			t.eq(string.sub(s.shown(), 1, 1), string.sub(first, 1, 1))
			local taps = #s.sent
			s.client:key(Enum.KeyCode[string.upper(string.sub(first, 1, 1))])
			t.eq(#s.sent, taps, "a used key does nothing")
			s.client:shot(`wordrescue_{case.name}_mid_dark`)
			s.theme("light")
			s.client:shot(`wordrescue_{case.name}_mid_light`)
			for letter in string.gmatch(first, ".") do
				if not string.find(s.state.seats[1].hit, letter, 1, true) and s.state.seats[1].at == 1 then
					s.client:key(Enum.KeyCode[string.upper(letter)])
					s.world:advance(0.3)
				end
			end
			t.eq(s.state.seats[1].solved, 1)
			s.client:shot(`wordrescue_{case.name}_solved_light`)
			s.world:advance(1.5)
			t.eq(s.shown(), string.rep("_", #s.word(1)))
			local second = s.word(1)
			for i = 1, 6 do
				s.tap(wrongOnes(second)[i])
			end
			s.world:advance(1.5)
			t.eq(s.state.seats[1].at, 3)
			-- the other player's balloons move
			local other = s.word(2)
			s.act(2, { letter = wrongOnes(other)[1], word = 1 })
			s.world:advance(0.5)
			s.push(s.Rules.finish(s.state, 120))
			s.world:advance(0.5)
			t.ok(s.find("Missed"), "the words are listed")
			s.client:shot(`wordrescue_{case.name}_end_light`)
			s.theme("dark")
			s.client:shot(`wordrescue_{case.name}_end_dark`)
		end)
	end

	t.test("WordRescue practice: no opponent, a lost word is shown, rounds remount", function()
		local s = stage(CASES[1], { solo = true })
		s.theme("dark")
		t.ok(not s.find("Them"))
		local word = s.word(1)
		for i = 1, 6 do
			s.tap(wrongOnes(word)[i])
		end
		t.eq(s.shown(), word)
		s.client:shot("wordrescue_solo_lost_dark")
		s.world:advance(2)
		t.eq(s.shown(), string.rep("_", #s.word(1)))
		s.client:shot("wordrescue_solo_dark")
	end)
end
