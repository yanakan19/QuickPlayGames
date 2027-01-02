-- Mystery Animal's view, driven by its real Rules: real taps and keys, both themes,
-- small phone to desktop.
local LATENCY = 0.1

return function(t)
	-- Plays the engine's part for one view.
	local function mount(game: string, viewport, size, seed: number, options: any?)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 1, Name = "Alice", viewport = viewport })
		world:advance(0.5)
		local scripts = "Players.Alice.PlayerScripts.Client."
		local Kit = client:require(scripts .. "Ui.Kit")
		local Theme = client:require(scripts .. "Ui.Theme")
		local Rules = client:require(`ReplicatedStorage.Shared.Games.{game}.Rules`)
		local View = client:require(scripts .. "Games." .. game .. "View")

		local m = { world = world, client = client, Rules = Rules, Theme = Theme, sent = {}, refused = 0 }
		m.state = Rules.new(seed, 1, options)
		local start = world:now()
		local function now()
			return world:now() - start
		end
		m.now = now
		local function copy(value)
			if type(value) ~= "table" then
				return value
			end
			local out = {}
			for k, v in value do
				out[k] = copy(v)
			end
			return out
		end
		local inbox = {} -- { due, action }
		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			local screen = Kit.new("ScreenGui", { Name = "Test", Parent = client.player.PlayerGui })
			Kit.new("Frame", {
				Position = UDim2.fromOffset(0, -100),
				Size = UDim2.new(1, 0, 1, 200),
				Theme = { BackgroundColor3 = "bg" },
				Parent = screen,
			})
			m.parent = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(size.X, size.Y),
				BackgroundTransparency = 1,
				Parent = screen,
			})
			m.view = View.mount({
				parent = m.parent,
				seat = 1,
				state = copy(Rules.view(m.state, 1)),
				act = function(action)
					table.insert(m.sent, action)
					table.insert(inbox, { due = now() + LATENCY, action = action })
				end,
				now = now,
			})
			m.view.setTurn(true)
		end)

		function m.push(events)
			client:run(function()
				m.view.update(copy(Rules.view(m.state, 1)), events)
			end)
		end
		function m.play(seat: number, action)
			t.ok(Rules.validate(m.state, seat, action, now()), "rules refused a scripted move")
			m.push(Rules.apply(m.state, seat, action, now()))
		end
		function m.run(seconds: number)
			local target = world:now() + seconds
			local nextTick = 0
			while world:now() < target - 1e-6 do
				world:advance(0.05)
				while inbox[1] and inbox[1].due <= now() do
					local action = table.remove(inbox, 1).action
					if Rules.validate(m.state, 1, action, now()) then
						m.push(Rules.apply(m.state, 1, action, now()))
					else
						m.refused += 1
						m.push({ { kind = "resync" } })
					end
				end
				if Rules.tick and now() >= nextTick then
					nextTick = now() + 0.2
					local events = Rules.tick(m.state, now())
					if #events > 0 then
						m.push(events)
					end
				end
			end
		end
		function m.theme(name: string)
			client:run(Theme.set, name)
			m.run(0.3)
		end
		function m.find(name: string)
			return client:find({ Name = name })
		end
		function m.tap(name: string)
			client:tap(m.find(name))
		end
		m.run(0.6)
		m.theme("dark") -- after the app has applied its own saved setting
		return m
	end

	local CASES = {
		{ name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) },
		{ name = "small", viewport = Vector2.new(320, 568), area = Vector2.new(296, 300) },
		{ name = "desktop", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) },
	}
	for _, case in CASES do
		t.test(`a match on {case.name}`, function()
			local m = mount("MysteryAnimal", case.viewport, case.area, 7)
			for i = 1, 8 do
				local size = m.find("Choice" .. i).AbsoluteSize
				t.ok(size.Y >= 43 and size.X >= 130, `small answer button {size}`)
			end
			local round = m.state.rounds[1]
			local wrong = round.answer % 8 + 1
			t.ok(m.client:findText(round.clues[1]))
			t.eq(m.client:findText(round.clues[2]), nil)
			m.client:shot(`animal_{case.name}_ask`)
			m.run(4)
			t.ok(m.client:findText(round.clues[2]), "second clue")
			m.tap("Choice" .. wrong)
			m.run(0.6)
			t.ok(m.client:findText("Wrong. Wait for a clue"))
			m.play(2, { round = 1, choice = round.answer })
			m.run(0.4)
			t.ok(m.client:findText("They got it"))
			t.eq(m.client:findText(round.clues[3]), nil)
			m.client:shot(`animal_{case.name}_locked`)
			m.tap("Choice" .. round.answer) -- still locked: nothing is sent
			t.eq(#m.sent, 1)
			m.run(8)
			m.theme("light")
			m.client:shot(`animal_{case.name}_light`)
			m.tap("Choice" .. round.answer)
			m.run(0.6)
			t.eq(m.state.phase, "reveal")
			t.ok(m.client:findText(`It was {round.choices[round.answer]} · +40`))
			t.ok(m.client:findText(round.clues[5]))
			m.client:shot(`animal_{case.name}_reveal`)
			m.run(3.2)
			t.eq(m.state.round, 2)
			t.eq(m.client:findText(round.clues[1]), nil)
			t.eq(m.refused, 0)
		end)
	end

	t.test("the longest clues and names fit on a small phone", function()
		local m = mount("MysteryAnimal", Vector2.new(320, 568), Vector2.new(296, 300), 7)
		local round = m.state.rounds[1]
		local clues, names = {}, {}
		for _, animal in m.Rules.animals do
			for _, clue in animal.clues do
				table.insert(clues, clue)
			end
			table.insert(names, animal.name)
		end
		local function longest(a, b)
			return #a > #b
		end
		table.sort(clues, longest)
		table.sort(names, longest)
		for i = 1, 5 do
			round.clues[i] = clues[i]
		end
		for i = 1, 8 do
			round.choices[i] = names[i]
		end
		m.state.clue = 5
		m.push({ { kind = "resync" } })
		m.client:shot("animal_small_long")
	end)

	t.test("practice runs to the end with the keys", function()
		local m = mount("MysteryAnimal", Vector2.new(390, 844), Vector2.new(358, 430), 3, { solo = true })
		local keys = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight" }
		for _ = 1, 10 do
			m.client:key(Enum.KeyCode[keys[m.state.rounds[m.state.round].answer]])
			m.run(3.8)
		end
		t.ok(m.state.done, "did not finish")
		t.eq(m.state.score[1], 1000)
		t.eq(m.refused, 0)
		m.client:shot("animal_solo_end")
	end)
end
