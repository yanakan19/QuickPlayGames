-- The Ludo view on its own, played with real taps against the real Rules and CPU.

local SMALL = { name = "small", viewport = Vector2.new(320, 568), area = Vector2.new(304, 420) }
local PHONE = { name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(366, 560) }
local PC = { name = "pc", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 680) }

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

	local function stage(screen, seat, theme, less, prepare)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(2)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.Ludo.Rules)
		local Cpu = client:require(shared.Games.Ludo.Cpu)
		local Rng = client:require(shared.Rng)
		local View = client:require(scripts.Games.LudoView)
		local Theme = client:require(scripts.Ui.Theme)
		local Motion = client:require(scripts.Ui.Motion)

		local s = { world = world, client = client, Rules = Rules, Cpu = Cpu, View = View }
		s.state = Rules.new(5, seat)
		if prepare then
			prepare(s.state)
		end
		s.rng = Rng.new(9)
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
			t.ok(Rules.validate(s.state, who, action, 1), "an illegal move")
			local events = Rules.apply(s.state, who, action, 1)
			table.insert(queue, { state = copy(Rules.view(s.state, seat)), events = copy(events) })
			globals.task.delay(0.05, pump)
		end
		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			Theme.set(theme)
			Motion.less = less == true
			local gui = globals.Instance.new("ScreenGui")
			local back = globals.Instance.new("Frame")
			back.Position = UDim2.fromOffset(0, -100)
			back.Size = UDim2.new(1, 0, 1, 200)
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
			s.view = View.mount({
				parent = area,
				seat = seat,
				state = copy(Rules.view(s.state, seat)),
				act = function(action)
					s.act(seat, action)
				end,
				now = function()
					return 1
				end,
				opponent = "Sam",
			})
			s.view.setTurn(s.state.turn == seat)
		end)
		world:advance(0.3)
		function s.find(name)
			return client:find(function(x)
				return x.Name == name and x:IsDescendantOf(s.area)
			end)
		end
		return s
	end

	t.test("the track is a closed ring of fifty two squares", function()
		local s = stage(PHONE, 1, "light")
		local track = s.View.TRACK
		t.eq(#track, 52)
		local seen = {}
		for i, at in track do
			local nextAt = track[i % 52 + 1]
			t.ok(math.max(math.abs(at[1] - nextAt[1]), math.abs(at[2] - nextAt[2])) == 1, "gap after " .. i)
			t.ok(not seen[at[1] * 100 + at[2]], "twice at " .. i)
			seen[at[1] * 100 + at[2]] = true
		end
		-- seat 2 starts opposite seat 1
		local a, b = track[1], track[27]
		t.eq(a[1] + b[1], 14)
		t.eq(a[2] + b[2], 14)
	end)

	for _, case in { { SMALL, 1, "light" }, { PHONE, 2, "dark" }, { PC, 1, "dark", true } } do
		local screen, seat, theme, less = case[1], case[2], case[3], case[4]
		t.test(`playing by tapping ({screen.name}, seat {seat})`, function()
			local s = stage(screen, seat, theme, less, function(state)
				state.at = { { 0, 4, 20, 53 }, { 0, 0, 9, 57 } }
			end)
			s.client:shot(`ludo_{screen.name}_start`)
			local tapped, shot = 0, false
			for _ = 1, 160 do
				if s.state.winner then
					break
				end
				local turn = s.state.turn
				if turn ~= seat then
					local _, action = s.Cpu.next(s.state, turn, "medium", s.rng, 1)
					s.act(turn, action)
				elseif not s.state.moving then
					s.client:tap(s.find("Roll"))
				else
					local token = s.Rules.moves(s.state, seat, s.state.die)[1]
					if not shot then
						shot = true
						s.world:advance(1)
						s.client:shot(`ludo_{screen.name}_choose`)
					end
					s.client:tap(s.find(`Token{seat}_{token}`))
					tapped += 1
				end
				s.world:advance(2.4)
			end
			t.ok(s.state.rolls > 30, "rolls " .. s.state.rolls)
			t.ok(tapped > 2, "chose " .. tapped)
			s.client:shot(`ludo_{screen.name}_late`)
		end)
	end
end
