-- Mounts the Basketball view on its own and throws with real drags.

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

	local function stage(screen, seat, theme, prepare, pictures)
		local world = t.World.new({ pictures = pictures })
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(1)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.Basketball.Rules)
		local View = client:require(scripts.Games.BasketballView)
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
		function s.drag(x, y)
			local from = s.area.AbsolutePosition + s.area.AbsoluteSize / 2 + Vector2.new(0, 80)
			client:drag({ from, from + Vector2.new(x, y), from + Vector2.new(x + 0.1, y) }, 0.3)
		end
		return s
	end

	local function midGame(state)
		state.shots = { { true, false, true }, { false, false, true } }
		state.score = { 2, 1 }
		state.taken = 6
		state.hoop = { x = -0.45, far = 0.6 }
	end

	for _, case in { { "small", SMALL, "light" }, { "phone", PHONE, "dark" }, { "pc", PC, "light" } } do
		local tag, screen, theme = case[1], case[2], case[3]
		t.test("layout " .. tag, function()
			local s = stage(screen, 1, theme, midGame)
			local field = s.find("Field")
			local bottom = field.AbsolutePosition.Y + field.AbsoluteSize.Y
			t.ok(bottom <= s.area.AbsolutePosition.Y + s.area.AbsoluteSize.Y + 1)
			s.client:shot("basket_start_" .. tag)
		end)
	end

	t.test("a drag throws, the ball flies, a drag back down does not", function()
		local s = stage(PHONE, 1, "light")
		s.drag(0, 60)
		t.eq(#s.sent, 0)
		s.drag(0, -130)
		t.eq(#s.sent, 1)
		t.ok(math.abs(s.sent[1].aim) < 0.05)
		s.world:advance(0.2)
		local ball = s.find("Ball")
		local first = ball.AbsolutePosition.Y
		s.client:shot("basket_flight")
		s.world:advance(0.4)
		t.ok(ball.AbsolutePosition.Y < first, "it goes up")
		s.world:advance(0.3)
		s.client:shot("basket_at_hoop")
		s.world:advance(0.4)
		s.client:shot("basket_net")
		s.world:advance(0.4)
		s.client:shot("basket_floor")
		s.world:advance(3)
	end)

	t.test("drawn pictures, and a throw off the rim", function()
		local s = stage(PHONE, 1, "dark", midGame, true)
		s.client:shot("basket_pic_start")
		s.drag(-60, -100)
		s.world:advance(0.45)
		s.client:shot("basket_pic_flight")
		s.world:advance(0.55)
		s.client:shot("basket_pic_hoop")
		s.world:advance(0.5)
		s.client:shot("basket_pic_after")
		s.world:advance(3)
	end)

	t.test("their throw is aimed, then flown, then the hoop moves", function()
		local s = stage(PHONE, 1, "light", function(state)
			state.taken, state.turn = 1, 2
			state.shots = { { true }, {} }
			state.score = { 1, 0 }
		end)
		s.act(2, { n = 1, aim = 0, power = s.Rules.need(0.1) })
		s.world:advance(0.5)
		t.ok(s.find("Aim").Visible, "their aim is shown")
		s.client:shot("basket_theirs")
		s.world:advance(2.3)
		s.client:shot("basket_in")
		s.world:advance(3)
		t.ok(s.find("Ball").Visible, "our ball waits")
		s.client:shot("basket_next")
	end)
end
