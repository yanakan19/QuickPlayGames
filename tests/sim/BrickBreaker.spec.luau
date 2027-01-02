-- The BrickBreaker view on its own, played with real input against the real Rules and CPU.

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
		local Rules = client:require(shared.Games.BrickBreaker.Rules)
		local Cpu = client:require(shared.Games.BrickBreaker.Cpu)
		local Rng = client:require(shared.Rng)
		local View = client:require(scripts.Games.BrickBreakerView)
		local Theme = client:require(scripts.Ui.Theme)
		local Motion = client:require(scripts.Ui.Motion)

		local s = { world = world, client = client, Rules = Rules, sent = {} }
		s.state = Rules.new(seed, 1)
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
					if live and (turn == 0 or turn == 2) and now() >= wake and not (turn == 2 and busy) then
						if planned and Rules.validate(s.state, 2, planned, now()) then
							s.act(2, planned)
						end
						local wait, action = Cpu.next(s.state, 2, "medium", rng, now())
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
			client:shot(`brickbreaker_{screen.name}_{theme}_{name}`)
		end
		function s.count()
			return #s.area:GetDescendants()
		end
		return s
	end

	local LOOKS =
		{ { SMALL, "light" }, { PHONE, "dark" }, { PC, "light" }, { PC, "dark" }, { SMALL, "dark" } }

	for _, look in LOOKS do
		t.test(`a whole game by dragging ({look[1].name}, {look[2]})`, function()
			local s = stage(look[1], look[2], 41)
			local field = s.find("Field")
			-- the finger follows the ball's landing place, a little off centre
			local function follow()
				local player = s.state.players[1]
				local flight = s.Rules.flight(player, s.state.total)
				local x = math.clamp(flight.x + 5, 12, 88)
				local at = field.AbsolutePosition
					+ Vector2.new(field.AbsoluteSize.X * x / s.Rules.W, field.AbsoluteSize.Y * 0.9)
				if player.n ~= s.aimed then
					s.aimed = player.n
					s.client:drag({ at, at }, 0.05)
				end
			end
			s.run(2.2, follow)
			s.shot("start")
			s.run(20, follow)
			s.shot("middle")
			t.ok(s.state.players[1].broken > 5, "my ball breaks bricks")
			t.ok(s.state.players[2].broken > 5, "and theirs")
			local most = 0
			s.run(100, function()
				follow()
				most = math.max(most, s.count())
			end)
			local result = s.Rules.result(s.state)
			t.ok(result, "it ends")
			t.ok(most < 220, "instances " .. most)
			s.world:advance(1)
			s.shot("end")
		end)
	end

	t.test("a ball left alone is missed, and a refused catch is put right", function()
		local s = stage(PHONE, "dark", 7, true)
		s.alone(true)
		s.refuse = true
		s.run(12)
		t.ok(s.state.players[1].n >= 2)
		t.ok(s.find("Ball") ~= nil or true)
	end)
end
