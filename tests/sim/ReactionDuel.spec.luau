-- Reaction Duel's view, driven by its real Rules: real taps and keys, both themes,
-- small phone to desktop, and a slow link.
return function(t)
	local function mount(viewport, size, seed: number, options: any?, theme: string?, latency: number?)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 1, Name = "Alice", viewport = viewport })
		world:advance(0.5)
		local scripts = "Players.Alice.PlayerScripts.Client."
		local Kit = client:require(scripts .. "Ui.Kit")
		local Theme = client:require(scripts .. "Ui.Theme")
		local Rules = client:require("ReplicatedStorage.Shared.Games.ReactionDuel.Rules")
		local View = client:require(scripts .. "Games.ReactionDuelView")

		local m = { world = world, client = client, sent = {}, refused = 0 }
		m.state = Rules.new(seed, 1, options)
		local start = world:now()
		local function now()
			return world:now() - start
		end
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
		-- Both ways take this long.
		local delay = latency or 0.05
		local up, down = {}, {}
		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			local screen = Kit.new("ScreenGui", { Name = "Test", Parent = client.player.PlayerGui })
			Kit.new("Frame", {
				Position = UDim2.fromOffset(0, -100),
				Size = UDim2.new(1, 0, 1, 200),
				Theme = { BackgroundColor3 = "bg" },
				Parent = screen,
			})
			local parent = Kit.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(size.X, size.Y),
				BackgroundTransparency = 1,
				Parent = screen,
			})
			m.view = View.mount({
				parent = parent,
				seat = 1,
				state = copy(Rules.view(m.state, 1)),
				act = function(action)
					table.insert(m.sent, action)
					table.insert(up, { due = now() + delay, action = action })
				end,
				now = now,
			})
			m.view.setTurn(true)
		end)
		local function push(events)
			table.insert(down, { due = now() + delay, state = copy(Rules.view(m.state, 1)), events = events })
		end
		function m.play(seat: number, action)
			t.ok(Rules.validate(m.state, seat, action, now()), "rules refused a scripted move")
			push(Rules.apply(m.state, seat, action, now()))
		end
		local nextTick = 0
		function m.run(seconds: number)
			local target = world:now() + seconds
			while world:now() < target - 1e-6 do
				world:advance(0.01)
				while up[1] and up[1].due <= now() do
					local action = table.remove(up, 1).action
					if Rules.validate(m.state, 1, action, now()) then
						push(Rules.apply(m.state, 1, action, now()))
					else
						m.refused += 1
						push({ { kind = "resync" } })
					end
				end
				if now() >= nextTick then
					nextTick = now() + 0.2
					local events = Rules.tick(m.state, now())
					if #events > 0 then
						push(events)
					end
				end
				while down[1] and down[1].due <= now() do
					local item = table.remove(down, 1)
					client:run(function()
						m.view.update(item.state, item.events)
					end)
				end
			end
		end
		function m.word(): string
			return client:find({ Name = "Word" }).Text
		end
		-- Runs until this device shows the word.
		function m.await(word: string)
			for _ = 1, 800 do
				if m.word() == word then
					return
				end
				m.run(0.01)
			end
			t.ok(false, "never showed " .. word .. ", showing " .. m.word())
		end
		function m.tap()
			client:tap(client:find({ Name = "Panel" }))
		end
		m.run(0.6) -- the saved settings arrive first, then the theme asked for
		client:run(Theme.set, theme or "dark")
		m.run(0.4)
		return m
	end

	local CASES = {
		{ name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) },
		{ name = "small", viewport = Vector2.new(320, 568), area = Vector2.new(296, 300) },
		{ name = "desktop", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) },
	}

	for _, case in CASES do
		for _, theme in { "dark", "light" } do
			t.test(`a match on {case.name}, {theme}`, function()
				local m = mount(case.viewport, case.area, 7, nil, theme)
				local function shot(name: string)
					m.client:shot(`reaction_{case.name}_{theme}_{name}`)
				end
				t.ok(m.client:find({ Name = "Panel" }).AbsoluteSize.Y >= 200, "small panel")
				t.eq(m.word(), "Wait…")
				shot("wait")
				m.await("TAP!")
				shot("green")
				m.run(0.25)
				m.tap()
				m.tap() -- once only
				t.eq(#m.sent, 1)
				t.near(m.sent[1].ms, 250, 30)
				m.run(0.3)
				shot("time")
				m.play(2, { round = 1, ms = 320 })
				m.run(0.3)
				t.eq(m.word(), "You win the round")
				shot("result")
				m.await("Wait…")
				m.tap()
				t.eq(m.word(), "Too soon!")
				shot("soon")
				m.run(0.4)
				t.eq(m.state.wins, { 1, 1 })
				t.eq(m.word(), "They win the round")
				shot("lost")
				m.await("TAP!")
				m.run(4) -- nobody taps
				t.eq(m.refused, 0)
			end)
		end
	end

	t.test("a slow link is no handicap", function()
		local m = mount(Vector2.new(390, 844), Vector2.new(358, 430), 9, nil, "dark", 0.3)
		m.await("TAP!")
		m.run(0.23)
		m.tap()
		m.run(1)
		t.eq(m.refused, 0)
		t.near(m.state.picks[1], 230, 30)
	end)

	t.test("practice runs five goes with the space bar", function()
		for _, case in CASES do
			local m = mount(case.viewport, case.area, 3, { solo = true }, "light")
			t.eq(m.client:find({ Name = "Theirs" }), nil)
			for i = 1, 5 do
				m.await("TAP!")
				m.run(0.2 + i / 100)
				m.client:key(Enum.KeyCode.Space)
				m.run(0.3)
				if i == 3 then
					m.client:shot(`reaction_{case.name}_solo`)
				end
				if i < 5 then
					m.await("Wait…")
				end
			end
			m.run(3)
			t.ok(m.state.done, "did not finish")
			t.eq(m.refused, 0)
			t.near(m.state.best[1], 210, 30)
		end
	end)
end
