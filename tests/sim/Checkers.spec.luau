-- Mounts the checkers view on its own and plays it with real taps and drags
-- against the real Rules, then once through the whole app.

local PHONE = { name = "phone", viewport = Vector2.new(390, 844), area = Vector2.new(358, 430) }
local SMALL = { name = "small", viewport = Vector2.new(320, 568), area = Vector2.new(288, 340) }
local PC = { name = "pc", viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) }

-- How to Play opens on a first game; MatchFrame.spec covers it.
local function seenHowTo(c)
	c:run(function()
		local Store = c:require(c.ctx.playerScripts.Client.Core.Store)
		local settings = table.clone(Store.get("settings"))
		settings.howToSeen = setmetatable({}, {
			__index = function()
				return true
			end,
		})
		Store.set("settings", settings)
	end)
end

-- The home screen scrolls down, and its rows sideways.
local function reveal(world, card)
	local scroll = card.Parent
	while scroll do
		if scroll:IsA("ScrollingFrame") then
			local at = card.AbsolutePosition - scroll.AbsolutePosition
			local past = at + card.AbsoluteSize - scroll.AbsoluteSize
			scroll.CanvasPosition += Vector2.new(math.max(0, past.X + 8), math.max(0, past.Y + 80))
			world:advance(0.2)
		end
		scroll = scroll.Parent
	end
end

return function(t)
	local function stage(screen, seat, first, theme)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(3)

		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.Checkers.Rules)
		local Board = client:require(shared.Games.Checkers.Board)
		local View = client:require(scripts.Games.CheckersView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, Rules = Rules, Board = Board, sent = {} }
		s.state = Rules.new(1, first)
		local queue, busy = {}, false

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
		local function pump()
			if busy then
				return
			end
			busy = true
			while queue[1] do
				local item = table.remove(queue, 1)
				if item.state.turn ~= seat then
					s.view.setTurn(false)
				end
				s.view.update(item.state, item.events)
				s.view.setTurn(item.state.turn == seat and not item.state.done)
			end
			busy = false
		end
		function s.push(events)
			table.insert(queue, { state = copy(Rules.view(s.state, seat)), events = copy(events) })
			globals.task.delay(0.1, pump)
		end
		local function square(name)
			return (tonumber(string.sub(name, 2, 2)) - 1) * 8
				+ string.find("abcdefgh", string.sub(name, 1, 1))
		end
		s.index = square
		local function action(text)
			return { from = square(string.sub(text, 1, 2)), to = square(string.sub(text, 3, 4)) }
		end
		function s.act(who, move)
			t.ok(Rules.validate(s.state, who, move, 1), "view or test sent an illegal move")
			s.push(Rules.apply(s.state, who, move, 1))
		end
		function s.opp(text)
			s.act(3 - seat, action(text))
			world:advance(1.2)
		end
		-- A position to look at: lists of squares, a K suffix for a king.
		function s.set(up, down, turn)
			s.state.board = table.create(64, 0)
			for sign, list in { [1] = up, [2] = down } do
				for _, name in list do
					local worth = if string.sub(name, 3) == "K" then 2 else 1
					s.state.board[square(name)] = if sign == 1 then worth else -worth
				end
			end
			s.state.turn = turn
			s.push({ { kind = "resync" } })
			world:advance(1.2)
		end

		client:run(function()
			client.player.PlayerGui:ClearAllChildren()
			Theme.set(theme)
			local gui = globals.Instance.new("ScreenGui")
			gui.Name = "Stage"
			local back = globals.Instance.new("Frame")
			back.Position = UDim2.fromOffset(0, -100)
			back.Size = UDim2.new(1, 0, 1, 200)
			back.BorderSizePixel = 0
			Theme.bind(back, { BackgroundColor3 = "bg" })
			back.Parent = gui
			local area = globals.Instance.new("Frame")
			area.Name = "Area"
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
				act = function(move)
					table.insert(s.sent, move)
					if s.refuse then
						s.push({ { kind = "resync" } })
					else
						s.act(seat, move)
					end
				end,
				now = function()
					return world:now()
				end,
			})
			s.view.setTurn(s.state.turn == seat)
		end)
		world:advance(1)

		function s.square(name)
			return client:find(function(x)
				return x.Name == name and x.ClassName == "TextButton" and x:IsDescendantOf(s.area)
			end)
		end
		function s.tap(name)
			local button = s.square(name)
			t.ok(button, "no square " .. name)
			client:tap(button)
			world:advance(0.5)
		end
		function s.centre(name)
			local button = s.square(name)
			return button.AbsolutePosition + button.AbsoluteSize / 2
		end
		function s.count(name)
			return #client:findAll(function(x)
				return x.Name == name and x:IsDescendantOf(s.area)
			end)
		end
		function s.note()
			return client:find(function(x)
				return x.Name == "Note" and x:IsDescendantOf(s.area)
			end).Text
		end
		function s.shot(name)
			client:shot(`checkers-{screen.name}-{theme}-{name}`)
		end
		return s
	end

	t.test("tap to move, lit squares, and your side sits at the bottom", function()
		local s = stage(PHONE, 1, 1, "light")
		s.shot("start")
		t.ok(s.square("a1").AbsoluteSize.X >= 44, "squares are big enough to tap")
		t.ok(s.centre("a1").Y > s.centre("a8").Y)
		t.eq(s.count("Piece"), 24)
		s.tap("c3")
		t.eq(s.count("Target"), 2)
		s.shot("selected")
		s.tap("c3")
		t.eq(s.count("Target"), 0, "tapping again deselects")
		s.tap("c3")
		s.tap("d4")
		t.eq(#s.sent, 1)
		t.eq(s.state.board[s.index("d4")], 1)
		s.opp("f6e5")
		t.eq(s.note(), "You must jump")
		t.eq(s.count("Must"), 1)
		s.tap("a3")
		t.eq(s.count("Target"), 0, "only the jump is allowed")
		s.shot("must")
		s.tap("d4")
		s.tap("f6")
		t.eq(s.state.taken[1], 1)
		s.world:advance(0.5)
		t.eq(s.count("Piece"), 23)

		local other = stage(PHONE, 2, 1, "dark")
		t.ok(other.centre("h8").Y > other.centre("a1").Y)
		other.shot("other-start")
	end)

	t.test("drag and drop, and a refused move snaps back", function()
		local s = stage(PHONE, 1, 1, "dark")
		s.client:drag({ s.centre("c3"), s.centre("c4"), s.centre("d4") }, 0.3)
		s.world:advance(0.5)
		t.eq(s.sent[1], { from = 19, to = 28 })
		s.opp("b6a5")
		s.client:drag({ s.centre("d4"), s.centre("d5"), s.centre("d6") }, 0.3)
		s.world:advance(0.5)
		t.eq(#s.sent, 1, "no move to an unlit square")
		s.refuse = true
		s.tap("g3")
		s.tap("h4")
		s.world:advance(1)
		s.refuse = false
		s.tap("g3")
		t.eq(s.count("Target"), 2, "the piece is back")
		t.eq(s.count("Piece"), 24)
	end)

	t.test("a run of jumps, crowning and kings", function()
		for _, screen in { PHONE, SMALL, PC } do
			for _, theme in { "light", "dark" } do
				local s = stage(screen, 1, 1, theme)
				s.set({ "a1", "g1", "h4K" }, { "b2", "d4", "f6", "c7K" }, 1)
				s.shot("kings")
				s.tap("a1")
				s.tap("c3")
				t.eq(s.note(), "Jump again!")
				t.eq(s.count("Target"), 1, "the jumping piece stays picked")
				s.tap("g1")
				t.eq(s.count("Target"), 1)
				s.shot("again")
				s.tap("e5")
				s.tap("g7")
				t.eq(s.state.taken[1], 3)
				s.world:advance(0.5)
				t.eq(s.count("Piece"), 4)
			end
		end
		local s = stage(PHONE, 1, 1, "light")
		s.set({ "b6" }, { "c7", "e7" }, 1)
		s.tap("b6")
		s.tap("d8")
		t.eq(s.count("Crown"), 1)
		t.eq(s.state.turn, 2)
	end)

	t.test("the end of the game, and less movement", function()
		local s = stage(PHONE, 1, 1, "dark")
		s.client:run(function()
			s.client:require(s.client.ctx.playerScripts.Client.Ui.Motion).less = true
		end)
		s.set({ "c3" }, { "d4" }, 1)
		s.tap("c3")
		s.tap("e5")
		s.world:advance(1.5)
		t.eq(s.Rules.result(s.state), { winner = 1, reason = "all taken" })
		s.shot("won")
		s.tap("e5")
		t.eq(s.count("Target"), 0, "nothing to do after the end")
	end)

	t.test("plays in the app against the hard CPU", function()
		for _, screen in { SMALL, PHONE, PC } do
			local world = t.World.new()
			local server = world:startServer()
			local a = server:join({ UserId = 1, Name = "Robin", viewport = screen.viewport })
			world:advance(3)
			seenHowTo(a)
			local function find(name)
				return a:find({ Name = name, ClassName = "TextButton" })
					or a:find({ Text = name, ClassName = "TextButton" })
			end
			local card = find("Checkers")
			if not card then
				for _, scroller in a:findAll({ ClassName = "ScrollingFrame" }) do
					scroller.CanvasPosition = Vector2.new(0, 2000)
				end
				world:advance(0.3)
				card = find("Checkers")
			end
			reveal(world, card)
			a:tap(card)
			world:advance(1)
			a:tap(find("Hard"))
			world:advance(0.3)
			a:tap(find("PlayCpu"))
			world:advance(8)
			local c3 = find("c3")
			t.ok(c3, "board is up")
			a:tap(c3)
			world:advance(0.5)
			a:tap(find("d4"))
			world:advance(8)
			a:shot("checkers-app-" .. screen.name)
		end
	end)
end
