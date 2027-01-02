-- The BumbleDash view on its own, played with real input against the real Rules and CPU.

local SMALL = { name = "small", viewport = Vector2.new(320, 568), area = Vector2.new(288, 330) }
local PHONE = { name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) }
local PC = { name = "pc", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) }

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

	local function stage(screen, theme: string, seed: number, less: boolean?)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(4)

		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.BumbleDash.Rules)
		local Cpu = client:require(shared.Games.BumbleDash.Cpu)
		local Rng = client:require(shared.Rng)
		local View = client:require(scripts.Games.BumbleDashView)
		local Theme = client:require(scripts.Ui.Theme)
		local Motion = client:require(scripts.Ui.Motion)

		local s = { world = world, client = client, Rules = Rules, sent = {} }
		s.state = Rules.new(seed, 1, if less == nil then nil else { solo = less })
		local rng = Rng.new(seed + 5)
		local started, queue, busy, live = 0, {}, false, true
		local function now()
			return world:now() - started
		end
		s.now = now
		local function pump()
			if busy then
				return
			end
			busy = true
			while queue[1] do
				local item = table.remove(queue, 1)
				s.view.update(item.state, item.events)
				s.view.setTurn(not Rules.result(s.state) and (item.turn == 0 or item.turn == 1))
			end
			busy = false
		end
		local function push(events)
			local mine = {}
			for _, event in events do
				if event.only == nil or event.only == 1 then
					table.insert(mine, copy(event))
				end
			end
			table.insert(
				queue,
				{ state = copy(Rules.view(s.state, 1)), events = mine, turn = Rules.turn(s.state) }
			)
			globals.task.delay(0.05, pump)
		end
		function s.act(seat, action)
			t.ok(Rules.validate(s.state, seat, action, now()), "an illegal move from seat " .. seat)
			push(Rules.apply(s.state, seat, action, now()))
		end

		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			Theme.set(theme)
			Motion.less = less == true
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
			started = world:now()
			s.view = View.mount({
				parent = area,
				seat = 1,
				state = copy(Rules.view(s.state, 1)),
				act = function(action)
					table.insert(s.sent, action)
					if s.refuse then
						push({ { kind = "resync" } })
					else
						s.act(1, action)
					end
				end,
				now = now,
				opponent = "Sam",
			})
			s.view.setTurn(Rules.turn(s.state) == 0 or Rules.turn(s.state) == 1)
		end)

		-- the engine's loop, and the CPU in the other seat
		local wake, planned, ticked = 0, nil, 0
		function s.run(seconds: number, each: (() -> ())?)
			local stop = now() + seconds
			while now() < stop and not Rules.result(s.state) do
				client:run(function()
					local turn = Rules.turn(s.state)
					if
						live
						and not s.state.solo
						and (turn == 0 or turn == 2)
						and now() >= wake
						and not (turn == 2 and busy)
					then
						if planned and Rules.validate(s.state, 2, planned, now()) then
							s.act(2, planned)
						end
						local wait, action = Cpu.next(s.state, 2, "hard", rng, now())
						planned, wake = action, now() + math.max(wait, 0.05)
					end
					if Rules.tick and now() >= ticked then
						ticked = now() + 0.2
						local events = Rules.tick(s.state, now())
						if #events > 0 or Rules.result(s.state) then
							push(events)
						end
					end
					if Rules.duration and now() >= Rules.duration and not Rules.result(s.state) then
						push(Rules.finish(s.state, now()))
					end
				end)
				if each then
					each()
				end
				world:advance(1 / 30)
			end
		end
		function s.alone(on: boolean)
			live = not on
		end
		function s.find(name)
			return client:find(function(x)
				return x.Name == name and x:IsDescendantOf(s.area)
			end)
		end
		function s.centre(item)
			return item.AbsolutePosition + item.AbsoluteSize / 2
		end
		function s.shot(name)
			client:shot(`bumble_{screen.name}_{theme}_{name}`)
		end
		function s.count()
			return #s.area:GetDescendants()
		end
		return s
	end

	local LOOKS =
		{ { SMALL, "light" }, { PHONE, "dark" }, { PC, "light" }, { PC, "dark" }, { SMALL, "dark" } }

	-- taps when the bee would sink too low in the next gap, as a player would
	local function drive(s)
		local zone = s.find("Zone")
		local Cpu = s.client:require(
			s.client.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.BumbleDash.Cpu
		)
		return function()
			local _, action = Cpu.next(s.state, 1, "hard", nil, s.now())
			if action then
				local at = zone.AbsolutePosition + zone.AbsoluteSize / 2
				s.client:drag({ at, at }, 0.02)
			end
		end
	end

	for i, look in LOOKS do
		t.test(`flying by tapping ({look[1].name}, {look[2]})`, function()
			-- one of them practices alone
			local s = stage(look[1], look[2], 12, if i == 3 then true else nil)
			local each = drive(s)
			s.run(1, each)
			s.shot("start")
			s.run(9, each)
			s.shot("middle")
			t.ok(s.state.players[1].passed >= 3, "got " .. s.state.players[1].passed)
			t.ok(#s.sent > 8)
			local most = s.count()
			s.run(100) -- hands off
			s.world:advance(1)
			s.shot("end")
			t.ok(s.Rules.result(s.state))
			t.ok(most < 900, "instances " .. most)
		end)
	end

	t.test("Space flaps, and a refused flap is put right", function()
		local s = stage(PC, "dark", 3)
		s.refuse = true
		s.run(0.5)
		s.client:key(s.client.ctx.globals.Enum.KeyCode.Space)
		s.run(0.5)
		t.eq(#s.sent, 1)
		t.eq(#s.state.players[1].flaps, 0)
	end)
end
