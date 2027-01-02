-- The Mancala view, driven by its real Rules and CPU through real taps and drags.

local SMALL = { viewport = Vector2.new(320, 568), area = Vector2.new(288, 330) }
local PHONE = { viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) }
local PC = { viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) }

return function(t)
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

	local function stage(screen, theme: string, seat: number, first: number, pictures: boolean?)
		local world = t.World.new({ pictures = pictures })
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(5)

		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.Mancala.Rules)
		local Cpu = client:require(shared.Games.Mancala.Cpu)
		local Rng = client:require(shared.Rng)
		local View = client:require(scripts.Games.MancalaView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, Rules = Rules, sent = {}, seat = seat }
		s.state = Rules.new(1, first)
		local rng = Rng.new(3)
		local queue, busy = {}, false
		local function pump()
			if busy then
				return
			end
			busy = true
			while queue[1] do
				local item = table.remove(queue, 1)
				s.view.update(item.state, item.events)
				s.view.setTurn(item.state.turn == seat and not item.state.done)
			end
			busy = false
		end
		function s.push(events)
			table.insert(queue, { state = copy(Rules.view(s.state, seat)), events = events })
			globals.task.delay(0.1, pump)
		end
		function s.act(who: number, action)
			t.ok(Rules.validate(s.state, who, action, 1), "illegal move from the view or test")
			s.push(Rules.apply(s.state, who, action, 1))
		end
		function s.cpu()
			local action
			client:run(function()
				local _, chosen = Cpu.next(s.state, s.state.turn, "medium", rng, 0)
				action = chosen
			end)
			s.act(s.state.turn, action)
		end
		function s.mount()
			client:run(function()
				s.view = View.mount({
					parent = s.area,
					seat = seat,
					state = copy(Rules.view(s.state, seat)),
					act = function(action)
						table.insert(s.sent, action)
						if s.refuse then
							s.push({ { kind = "resync" } })
						else
							s.act(seat, action)
						end
					end,
					now = function()
						return world:now()
					end,
				})
				s.view.setTurn(s.state.turn == seat and not s.state.done)
			end)
			world:advance(0.5)
			s.root = s.area:FindFirstChild("Mancala")
		end

		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			Theme.set(theme)
			local gui = globals.Instance.new("ScreenGui")
			local back = globals.Instance.new("Frame")
			back.Position = UDim2.fromOffset(0, -100)
			back.Size = UDim2.new(1, 0, 1, 200)
			back.BorderSizePixel = 0
			Theme.bind(back, { BackgroundColor3 = "bg" })
			back.Parent = gui
			local area = globals.Instance.new("Frame")
			area.BackgroundTransparency = 1
			area.AnchorPoint = Vector2.new(0.5, 0.5)
			area.Position = UDim2.fromScale(0.5, 0.5)
			area.Size = UDim2.fromOffset(screen.area.X, screen.area.Y)
			area.Parent = gui
			gui.Parent = client.player.PlayerGui
			s.area = area
		end)
		s.mount()
		return s
	end

	local function pit(s, n: number)
		return s.root:FindFirstChild("Pit" .. n)
	end

	local function shownCounts(s): { number }
		local out = {}
		for i = 1, 14 do
			out[i] = tonumber(s.root:FindFirstChild("Place" .. i).Count.Text)
		end
		return out
	end

	local function mine(s): { number }
		local out = {}
		for i = 1, 14 do
			out[if s.seat == 1 then i else (i + 6) % 14 + 1] = s.state.pits[i]
		end
		return out
	end

	local function middle(button): Vector2
		return button.AbsolutePosition + button.AbsoluteSize / 2
	end

	for _, case in
		{
			{ "small", "light", SMALL },
			{ "phone", "dark", PHONE },
			{ "pc", "light", PC },
			{ "picsmall", "dark", SMALL, true },
			{ "picphone", "dark", PHONE, true },
			{ "picpc", "light", PC, true },
		}
	do
		local name, theme, screen, pictures = case[1], case[2], case[3], case[4]
		t.test(`{name} {theme}: taps, the CPU's replies and the end`, function()
			local s = stage(screen, theme, 1, 1, pictures)
			t.ok(s.root:FindFirstChild("Note").Text == "Tap one of your pits")
			for n = 1, 6 do
				t.ok(pit(s, n).AbsoluteSize.X >= 44 and pit(s, n).AbsoluteSize.Y >= 44, "small target")
			end
			s.client:shot(`mancala_{name}_{theme}_start`)
			s.client:tap(pit(s, 3))
			s.world:advance(0.3)
			s.client:shot(`mancala_{name}_{theme}_sowing`)
			s.world:advance(3)
			t.eq(s.sent[1], { pit = 3 })
			t.eq(shownCounts(s), mine(s))

			local moves = 0
			while not s.state.done and moves < 200 do
				if s.state.turn == 1 then
					local open
					for n = 1, 6 do
						if s.state.pits[n] > 0 then
							open = n
						end
					end
					s.client:tap(pit(s, open))
				else
					s.cpu()
				end
				s.world:advance(8)
				t.eq(shownCounts(s), mine(s))
				moves += 1
				if moves == 8 then
					s.client:shot(`mancala_{name}_{theme}_mid`)
				end
			end
			t.ok(s.state.done, "not finished")
			s.client:shot(`mancala_{name}_{theme}_end`)
		end)
	end

	t.test("dark small and light phone as seat 2: hint, drag and cancel", function()
		for _, case in { { "small", "dark", SMALL }, { "phone", "light", PHONE } } do
			local s = stage(case[3], case[2], 2, 1)
			s.act(1, { pit = 2 })
			s.world:advance(4)
			t.eq(shownCounts(s), mine(s))
			-- Held over a pit the hint shows; letting go away from the row plays nothing.
			local from = middle(pit(s, 3))
			s.client:drag({ from, from - Vector2.new(0, 220) }, 0.3)
			s.world:advance(0.3)
			t.eq(#s.sent, 0)
			-- Dragged from one pit to another, the last one is played.
			s.client:drag({ from, middle(pit(s, 4)) }, 0.3)
			s.world:advance(0.5)
			t.eq(s.sent[1], { pit = 4 })
			s.world:advance(4)
			t.eq(shownCounts(s), mine(s))
			s.client:shot(`mancala_{case[1]}_{case[2]}_seat2`)
		end
	end)

	t.test("a refused move is put back, and captures show", function()
		local s = stage(PHONE, "light", 1, 1)
		s.refuse = true
		s.client:tap(pit(s, 1))
		s.world:advance(3)
		t.eq(shownCounts(s), mine(s))
		s.refuse = false
		s.state.pits = { 1, 0, 1, 0, 0, 0, 10, 2, 2, 2, 2, 5, 2, 21 }
		s.client:run(function()
			s.view.destroy()
		end)
		s.mount()
		s.client:run(function()
			local began = pit(s, 1)
			t.ok(began)
		end)
		s.client:tap(pit(s, 1))
		s.world:advance(0.45)
		s.client:shot("mancala_phone_light_capture")
		s.world:advance(3)
		t.eq(shownCounts(s), mine(s))
		t.eq(s.state.pits[7], 16)
	end)
end
