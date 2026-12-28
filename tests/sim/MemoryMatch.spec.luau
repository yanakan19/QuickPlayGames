--!nocheck
-- Memory Match in the real match screen against the computer: every size on a
-- small phone, a phone and a PC, then the view against the Rules.
local SCREENS = {
	{ "small", Vector2.new(320, 568), "light" },
	{ "phone", Vector2.new(390, 844), "dark" },
	{ "pc", Vector2.new(1440, 810), "light" },
}

return function(t)
	local function boot(viewport, theme)
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin", viewport = viewport })
		world:advance(3)
		local scripts = c.ctx.playerScripts.Client
		local s = { world = world, c = c }
		local Store = c:require(scripts.Core.Store)
		s.Session = c:require(scripts.Core.Session)
		s.Match = c:require(scripts.Screens.Match)
		local Theme = c:require(scripts.Ui.Theme)
		c:run(function()
			Theme.set(theme)
			local settings = table.clone(Store.get("settings"))
			settings.howToSeen = { MemoryMatch = true }
			Store.set("settings", settings)
		end)
		function s.open(pairs)
			local app = { overlay = c.gui, versus = {} }
			function app.warmupKind()
				return nil
			end
			function app.roomCode()
				return nil
			end
			for _, name in { "mainMenu", "closeMatch", "react", "rematch", "changeGame", "changeOpponent" } do
				app[name] = function() end
			end
			c:run(function()
				s.session = s.Session.cpu("MemoryMatch", "medium", pairs)
				s.match = s.Match.open(app, s.session, nil)
			end)
			world:advance(4.5)
		end
		return s
	end

	-- Taps cards as someone with a perfect memory of this board would.
	local function play(s, count, known)
		local state = s.session.state
		for cell = 1, count do
			if state.cards[cell] ~= 0 then
				known[cell] = state.cards[cell]
			end
		end
		local first = state.up[1]
		local pick
		for cell = 1, count do
			if state.owner[cell] == 0 and cell ~= first and known[cell] then
				if first and known[cell] == known[first] then
					pick = cell
				elseif not first then
					for other = cell + 1, count do
						if state.owner[other] == 0 and known[other] == known[cell] then
							pick = cell
						end
					end
				end
			end
		end
		if not pick then
			for cell = 1, count do
				if state.owner[cell] == 0 and cell ~= first and not known[cell] then
					pick = pick or cell
				end
			end
		end
		return pick
	end

	for _, screen in SCREENS do
		local tag, viewport, theme = screen[1], screen[2], screen[3]
		for _, pairs in { 8, 10, 18 } do
			t.test(`a whole match, {pairs} pairs, {tag}`, function()
				local s = boot(viewport, theme)
				s.open(pairs)
				local count = pairs * 2
				for cell = 1, count do
					local card = s.c:find({ Name = "Card" .. cell })
					local low, size = card.AbsolutePosition, card.AbsoluteSize
					t.ok(size.X >= 44 and size.Y >= 44, "card too small: " .. size.X)
					t.ok(low.X >= 0 and low.X + size.X <= viewport.X, "off screen")
					t.ok(low.Y >= 0 and low.Y + size.Y <= viewport.Y, "off screen")
				end
				s.c:shot(`memory_start_{tag}_{pairs}`)
				local known, shot, steps = {}, 0, 0
				while not s.session.ended and s.session.state and not s.session.state.done do
					steps += 1
					t.ok(steps < 600, "never finished")
					local state = s.session.state
					if s.session.turn == 1 then
						local cell = play(s, count, known)
						-- Miss on purpose now and then, so both sides get a go.
						if state.up[1] and steps % 3 == 0 then
							for other = 1, count do
								if
									state.owner[other] == 0
									and other ~= state.up[1]
									and known[other] ~= known[state.up[1]]
								then
									cell = other
								end
							end
						end
						s.c:tap(s.c:find({ Name = "Card" .. cell }))
					end
					s.world:advance(0.7)
					play(s, count, known)
					local taken = s.session.state.score[1] + s.session.state.score[2]
					if shot == 0 and taken >= pairs // 2 and #s.session.state.up == 1 then
						shot = 1
						s.world:advance(0.3)
						s.c:shot(`memory_mid_{tag}_{pairs}`)
					end
				end
				s.world:advance(4)
				local score = s.session.state.score
				t.eq(score[1] + score[2], pairs)
				s.c:shot(`memory_end_{tag}_{pairs}`)
			end)
		end
	end

	t.test("a tap shows nothing until the server does, and only once", function()
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 7, Name = "Tester" })
		world:advance(5)
		local globals = c.ctx.globals
		local Rules = c:require(globals.game:GetService("ReplicatedStorage").Shared.Games.MemoryMatch.Rules)
		local View = c:require(c.ctx.playerScripts.Client.Games.MemoryMatchView)
		local state = Rules.new(2, 1)
		local sent, view, area = {}, nil, nil
		c:run(function()
			c.player.PlayerGui:ClearAllChildren()
			local gui = globals.Instance.new("ScreenGui")
			area = globals.Instance.new("Frame")
			area.Size = UDim2.fromOffset(358, 430)
			area.Parent = gui
			gui.Parent = c.player.PlayerGui
			view = View.mount({
				parent = area,
				seat = 1,
				state = Rules.view(state, 1),
				act = function(action)
					table.insert(sent, action)
				end,
				now = function()
					return world:now()
				end,
			})
			view.setTurn(true)
		end)
		world:advance(0.5)
		local function card(cell)
			return c:find({ Name = "Card" .. cell })
		end
		c:tap(card(1))
		world:advance(0.5)
		c:tap(card(2))
		world:advance(0.5)
		t.eq(sent, { { cell = 1 } }, "one tap on its way at a time")
		t.eq(card(1):GetAttribute("Symbol"), 0)

		local function apply(cell)
			local events = Rules.apply(state, state.turn, { cell = cell }, 0)
			c:run(function()
				-- Not waited for: it holds a miss up while it is read.
				task.spawn(view.update, Rules.view(state, 1), events)
			end)
		end
		apply(1)
		world:advance(0.5)
		t.eq(card(1):GetAttribute("Symbol"), state.cards[1])
		local wrong = 2
		while state.cards[wrong] == state.cards[1] do
			wrong += 1
		end
		apply(wrong)
		world:advance(0.5)
		t.eq(card(wrong):GetAttribute("Symbol"), state.cards[wrong], "both are read")
		world:advance(2)
		t.eq(card(1):GetAttribute("Symbol"), 0)
		t.eq(card(wrong):GetAttribute("Symbol"), 0)
		c:tap(card(3))
		t.eq(#sent, 1, "not my turn")

		c:run(function()
			view.update(Rules.view(state, 1), { { kind = "resync" } })
		end)
		world:advance(0.5)
		t.eq(card(1):GetAttribute("Symbol"), 0)
		c:run(function()
			view.destroy()
		end)
	end)
end
