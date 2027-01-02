-- Mounts the Shuffleboard view on its own and plays it with real drags against
-- the real Rules.

local SMALL = { viewport = Vector2.new(320, 568), area = Vector2.new(304, 340) }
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

	local function stage(screen, seat, theme, pictures, prepare)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(1)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		if pictures then
			client:require(scripts.Ui.Images).sheets["play-shuffle"] = "rbxasset://harness/play-shuffle.png"
		end
		local Rules = client:require(shared.Games.Shuffleboard.Rules)
		local View = client:require(scripts.Games.ShuffleboardView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, Rules = Rules, sent = {} }
		s.state = Rules.new(1, 1)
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
			area.Name = "Area"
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
				state = copy(Rules.view(s.state, seat)),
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
		world:advance(0.4)

		function s.find(name)
			return client:find(function(x)
				return x.Name == name and x:IsDescendantOf(s.area)
			end)
		end
		function s.all(pattern)
			return client:findAll(function(x)
				return x:IsDescendantOf(s.area) and string.match(x.Name, pattern) ~= nil
			end)
		end
		-- board units to screen pixels
		function s.screen(x, y)
			local field = s.find("Field")
			local unit = field.AbsoluteSize.X / 104
			return field.AbsolutePosition + field.AbsoluteSize / 2 + Vector2.new(x, y) * unit
		end
		-- drags from the waiting puck's line by (x, y) board units
		function s.drag(x0, y0, x, y)
			local from, to = s.screen(x0, y0), s.screen(x0 + x, y0 + y)
			client:drag({ from, to, to + Vector2.new(0.1, 0) }, 0.3)
		end
		-- marks a landing spot, in board units, and launches
		function s.throw(x, y)
			client:drag({ s.screen(x, y) }, 0.2)
			world:advance(0.1)
			client:tap(s.find("Launch"))
		end
		return s
	end

	local function midRound(state)
		state.zones = { 6, 4, 7, 3, 2, 10 }
		state.thrown, state.turn, state.round = 4, 1, 2
		state.score = { 18, 23 }
		state.pucks = {
			{ x = -12, y = 2, seat = 1 },
			{ x = 8, y = -28, seat = 2 },
			{ x = 41, y = 10, seat = 1 },
			{ x = -5, y = 30, seat = 2 },
		}
	end

	local function inside(s, instance)
		local low, high = s.area.AbsolutePosition, s.area.AbsolutePosition + s.area.AbsoluteSize
		local at, size = instance.AbsolutePosition, instance.AbsoluteSize
		t.ok(
			at.X >= low.X - 0.5
				and at.Y >= low.Y - 0.5
				and at.X + size.X <= high.X + 0.5
				and at.Y + size.Y <= high.Y + 0.5,
			`{instance.Name} sticks out: {at} {size}`
		)
	end

	for _, case in
		{
			{ "small_light", SMALL, "light", true },
			{ "small_frames", SMALL, "dark", false },
			{ "phone_dark", PHONE, "dark", true },
			{ "phone_frames", PHONE, "light", false },
			{ "pc_light", PC, "light", true },
			{ "pc_dark", PC, "dark", false },
		}
	do
		local tag, screen, theme, pictures = case[1], case[2], case[3], case[4]
		t.test("layout " .. tag, function()
			local s = stage(screen, 1, theme, pictures, midRound)
			for _, name in { "Field", "Board", "MyRow", "TheirRow", "Goal", "Round" } do
				inside(s, s.find(name))
			end
			for _, number in s.all("^Number") do
				inside(s, number)
				t.ok(number.TextBounds.X <= number.AbsoluteSize.X + 0.5, "number cut: " .. number.Text)
			end
			inside(s, s.find("Hint"))
			t.eq(#s.all("^MyPuck$"), 3, "two down and one waiting")
			t.eq(#s.all("^TheirPuck$"), 2)
			s.client:shot("shuffle_start_" .. tag)
			inside(s, s.find("Launch"))
			t.ok(not s.find("Launch").Active, "nothing marked yet")
			s.client:drag({ s.screen(0, 30), s.screen(12, 12) }, 0.5)
			t.eq(#s.sent, 0, "letting go throws nothing")
			t.ok(s.find("Target") and s.find("Launch").Active)
			s.client:shot("shuffle_aim_" .. tag)
			s.client:tap(s.find("Launch"))
			t.eq(#s.sent, 1)
			s.world:advance(0.5)
			s.client:shot("shuffle_slide_" .. tag)
			s.world:advance(3)
		end)
	end

	t.test("on the smallest phone the words stay clear of the counters", function()
		local s = stage(SMALL, 1, "light", false, midRound)
		local function rect(gui)
			return gui.AbsolutePosition, gui.AbsolutePosition + gui.AbsoluteSize
		end
		for row, label in { MyRow = "Round", TheirRow = "Goal" } do
			local _, last = rect(s.find(row):FindFirstChild("Pip4"))
			local words = s.find(label)
			t.ok(words.TextFits, words.Text .. " is cut")
			local from = words.AbsolutePosition.X + words.AbsoluteSize.X - words.TextBounds.X
			t.ok(from >= last.X + 6, `{words.Text} starts at {from}, over the counters to {last.X}`)
		end
		local _, hintEnd = rect(s.find("Hint"))
		local _, rowEnd = rect(s.find("TheirRow"))
		t.ok(s.find("Hint").AbsolutePosition.Y >= rowEnd.Y, `hint over the counters, to {hintEnd.Y}`)
		s.client:shot("shuffle_start_small_light")
	end)

	t.test("sliding, marking and launching; the puck stops on the mark", function()
		local s = stage(PHONE, 1, "dark", false)
		s.drag(0, 60, 25, 1)
		t.eq(#s.sent, 0, "sliding throws nothing")
		t.ok(not s.find("Launch").Active)
		s.drag(25, 60, 0, 8)
		t.ok(not s.find("Target"), "off the board marks nothing")
		s.client:drag({ s.screen(-10, 12) }, 0.2)
		t.eq(#s.sent, 0)
		s.client:tap(s.find("Launch"))
		t.eq(#s.sent, 1)
		local shot = s.sent[1]
		t.ok(math.abs(shot.x - 25) < 2, "from where it was slid: " .. shot.x)
		t.ok(shot.dx < 0 and shot.dy < 0)
		local rest = s.state.pucks[1]
		t.ok(math.abs(rest.x + 10) < 1.2 and math.abs(rest.y - 12) < 1.2, `rests at {rest.x} {rest.y}`)
		s.world:advance(4)
		t.eq(#s.all("^MyPuck$"), #(function()
			local own = {}
			for _, p in s.state.pucks do
				if p.seat == 1 then
					table.insert(own, p)
				end
			end
			return own
		end)())
	end)

	t.test("theirs replay, a round scores, seat 2 sees its end at the bottom", function()
		local s = stage(PHONE, 2, "light", true, function(state)
			midRound(state)
			state.thrown, state.turn = 7, 2
		end)
		local field = s.find("Field")
		s.throw(0, 20)
		t.eq(#s.sent, 1)
		s.world:advance(2.6)
		t.ok(s.find("Points1"), "points over the pucks")
		s.client:shot("shuffle_tally")
		s.world:advance(4)
		t.eq(s.find("Points1"), nil)
		t.eq(s.state.round, 3)
		t.eq(#s.all("^MyPuck$") + #s.all("^TheirPuck$"), 1, "only the next one waiting")
		s.act(s.state.turn, { n = 0, x = 0, dx = 0, dy = -1, power = 0.35 })
		s.world:advance(5)
		t.ok(field.Parent)
		s.client:shot("shuffle_theirs")
	end)
end
