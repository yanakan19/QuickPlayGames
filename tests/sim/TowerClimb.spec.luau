-- Mounts the Tower Climb view on its own and plays it with real taps.

local SMALL = { viewport = Vector2.new(320, 568), area = Vector2.new(304, 390) }
local PHONE = { viewport = Vector2.new(390, 844), area = Vector2.new(366, 500) }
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

	local function stage(screen, seat, theme, prepare)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(1)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.TowerClimb.Rules)
		local View = client:require(scripts.Games.TowerClimbView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, Rules = Rules, sent = {} }
		s.state = Rules.new(5, 1)
		if prepare then
			prepare(s.state)
		end
		local queue, busy = {}, false
		local function pump()
			if busy then
				return
			end
			busy = true
			while queue[1] do
				local item = table.remove(queue, 1)
				s.view.update(item.state, item.events)
				s.view.setTurn(item.state.turn == seat)
			end
			busy = false
		end
		function s.act(who, action)
			t.ok(Rules.validate(s.state, who, action, 1), "view or test sent an illegal move")
			local events = Rules.apply(s.state, who, action, 1)
			table.insert(queue, { state = copy(Rules.view(s.state, seat)), events = copy(events) })
			globals.task.delay(0.1, pump)
		end
		client:run(function()
			Theme.set(theme)
			local gui = globals.Instance.new("ScreenGui")
			gui.DisplayOrder = 100
			local back = globals.Instance.new("Frame")
			back.Size = UDim2.fromScale(1, 1)
			Theme.bind(back, { BackgroundColor3 = "bg" })
			back.Parent = gui
			local area = globals.Instance.new("Frame")
			area.BackgroundTransparency = 1
			area.AnchorPoint = Vector2.new(0.5, 0.5)
			area.Position = UDim2.fromScale(0.5, 0.5)
			area.Size = UDim2.fromOffset(screen.area.X, screen.area.Y)
			area.Parent = back
			gui.Parent = client.player.PlayerGui
			s.area = area
			s.view = View.mount({
				parent = area,
				seat = seat,
				state = Rules.view(s.state, seat),
				act = function(action)
					table.insert(s.sent, action)
					s.act(seat, action)
				end,
				now = function()
					return 1
				end,
			})
			s.view.setTurn(s.state.turn == seat)
		end)
		world:advance(0.3)
		function s.find(name)
			return s.area:FindFirstChild(name, true)
		end
		return s
	end

	local function midGame(state)
		state.height, state.safe = { 7, 9 }, { 4, 9 }
		state.streak, state.actions = 2, 12
	end

	for _, case in { { "small", SMALL, "light" }, { "phone", PHONE, "dark" }, { "pc", PC, "light" } } do
		local tag, screen, theme = case[1], case[2], case[3]
		t.test("layout " .. tag, function()
			local s = stage(screen, 1, theme, midGame)
			local rest = s.find("Rest")
			local bottom = rest.AbsolutePosition.Y + rest.AbsoluteSize.Y
			t.ok(bottom <= s.area.AbsolutePosition.Y + s.area.AbsoluteSize.Y + 1)
			s.client:shot("climb_mid_" .. tag)
		end)
	end

	t.test("tap climbs, rest keeps it, their turn is shown", function()
		local s = stage(PHONE, 1, "light")
		s.client:tap(s.find("Climb"))
		s.world:advance(2)
		t.eq(#s.sent, 1)
		if s.state.turn == 1 then
			s.client:tap(s.find("Rest"))
			s.world:advance(1.5)
			t.eq(#s.sent, 2)
		end
		t.eq(s.state.turn, 2)
		s.act(2, { n = s.state.actions, at = 0 })
		s.world:advance(0.5)
		s.client:shot("climb_theirs")
		for n = 1, 4 do
			s.world:advance(0.15)
			s.client:shot("climb_pose_" .. n)
		end
		s.world:advance(1.4)
		t.eq(s.state.height[2], 2)
		s.client:shot("climb_after")
		s.act(2, { n = s.state.actions, at = 1 })
		s.world:advance(1.3)
		s.client:shot("climb_fall")
		for n = 5, 7 do
			s.world:advance(0.2)
			s.client:shot("climb_pose_" .. n)
		end
		s.world:advance(2)
		t.ok(s.find("Climb"))
	end)
end
