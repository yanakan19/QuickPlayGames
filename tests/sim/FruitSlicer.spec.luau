-- The FruitSlicer view on its own, played with real input against the real Rules and CPU.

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
		local Rules = client:require(shared.Games.FruitSlicer.Rules)
		local Cpu = client:require(shared.Games.FruitSlicer.Cpu)
		local Rng = client:require(shared.Rng)
		-- the phone plays with the uploaded pictures, the rest with frames
		if screen == PHONE then
			client:require(scripts.Ui.Images).sheets["play-fruit"] = "rbxasset://harness/play-fruit.png"
		end
		local View = client:require(scripts.Games.FruitSlicerView)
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
			client:shot(`fruitslicer_{screen.name}_{theme}_{name}`)
		end
		function s.count()
			return #s.area:GetDescendants()
		end
		return s
	end

	local LOOKS =
		{ { SMALL, "light" }, { PHONE, "dark" }, { PC, "light" }, { PC, "dark" }, { SMALL, "dark" } }

	local function drive(s)
		local field = s.find("Field")
		local Rules = s.Rules
		local function at(x, y)
			return field.AbsolutePosition
				+ Vector2.new(field.AbsoluteSize.X * x / Rules.W, field.AbsoluteSize.Y * y / Rules.H)
		end
		return function()
			local player = s.state.players[1]
			for i, item in Rules.items(s.state.seed) do
				local age = s.now() - item.t
				if
					not item.bomb
					and age > item.life * 0.4
					and age < item.life * 0.8
					and not table.find(player.cut, i)
				then
					local x, y = Rules.at(item, s.now() + 0.05)
					s.client:drag({ at(x - 10, y), at(x, y), at(x + 10, y) }, 0.08)
					return
				end
			end
		end
	end

	for _, look in LOOKS do
		t.test(`slicing by swiping ({look[1].name}, {look[2]})`, function()
			local s = stage(look[1], look[2], 9)
			s.run(8)
			s.shot("start")
			local each = drive(s)
			local most = 0
			s.run(14, function()
				each()
				most = math.max(most, s.count())
			end)
			t.ok(s.state.players[1].points > 5, "points " .. s.state.players[1].points)
			t.ok(s.state.players[2].points > 0)
			local had, took = #s.state.players[1].cut, false
			s.run(6, function()
				each()
				if not took and #s.state.players[1].cut > had then
					took = true
					s.world:advance(0.1)
					s.shot("cut")
				end
			end)
			s.run(40, each)
			s.world:advance(1)
			s.shot("end")
			t.ok(s.Rules.result(s.state))
			t.ok(most < 900, "instances " .. most)
		end)
	end

	t.test("one held blade keeps cutting for five seconds", function()
		local s = stage(PHONE, "dark", 9)
		s.alone(true)
		s.run(5)
		local field = s.find("Field")
		local path = {}
		for k = 0, 36 do
			local x = if k % 2 == 0 then 0.04 else 0.96
			local y = 0.2 + 0.5 * math.abs((k % 10) - 5) / 5
			table.insert(path, field.AbsolutePosition + field.AbsoluteSize * Vector2.new(x, y))
		end
		s.client:drag(path, 5)
		local player = s.state.players[1]
		t.ok(#s.sent >= 4, "strokes " .. #s.sent)
		t.ok(s.sent[#s.sent].at - s.sent[1].at > 3, "still cutting long after it began")
		t.ok(#player.cut >= 6, "cut " .. #player.cut)
		s.shot("held")
	end)

	t.test("a refused stroke is put right", function()
		local s = stage(PHONE, "dark", 9, true)
		s.refuse = true
		s.run(3)
		local each = drive(s)
		s.run(3, each)
		t.ok(#s.sent > 0)
		t.eq(#s.state.players[1].cut, 0)
	end)
end
