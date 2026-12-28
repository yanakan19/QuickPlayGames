--!nocheck
-- Minesweeper in the real match screen: every size on every screen, with taps,
-- flags, a mine and a cleared field.
local SIZES = {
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
		s.Store = c:require(scripts.Core.Store)
		s.Session = c:require(scripts.Core.Session)
		s.Match = c:require(scripts.Screens.Match)
		local Theme = c:require(scripts.Ui.Theme)
		-- The field as the match's own rules made it, so the test knows the mines.
		local Rules =
			c:require(c.ctx.globals.game:GetService("ReplicatedStorage").Shared.Games.Minesweeper.Rules)
		local new = Rules.new
		Rules.new = function(...)
			s.state = new(...)
			return s.state
		end
		c:run(function()
			Theme.set(theme)
			local settings = table.clone(s.Store.get("settings"))
			settings.howToSeen = { Minesweeper = true }
			s.Store.set("settings", settings)
		end)
		function s.open(rows)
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
				s.session = s.Session.cpu("Minesweeper", "easy", rows)
				s.match = s.Match.open(app, s.session, nil)
			end)
			world:advance(4.5)
		end
		function s.find(name)
			return c:find({ Name = name })
		end
		function s.tap(name)
			c:tap(s.find(name))
			world:advance(0.15)
		end
		function s.hidden(mined)
			for i, value in s.state.seen[1] do
				if value == -1 and (s.state.mines[i] == true) == mined then
					return i
				end
			end
		end
		return s
	end

	-- Whole, on the screen, inside the game area, and nothing over anything else.
	local function laidOut(s, rows, viewport)
		local names = { "Field", "Open", "Flag", "Note", "Mine", "Theirs" }
		local view = s.find("Minesweeper")
		for i, name in names do
			local a = s.find(name)
			local low, high = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
			t.ok(low.X >= 0 and high.X <= viewport.X and high.Y <= viewport.Y, name .. " off screen")
			t.ok(
				low.Y >= view.AbsolutePosition.Y - 1
					and high.Y <= view.AbsolutePosition.Y + view.AbsoluteSize.Y + 1,
				name .. " outside the game area"
			)
			for j = i + 1, #names do
				local b = s.find(names[j])
				local from, to = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
				t.ok(
					high.X <= from.X + 0.5
						or to.X <= low.X + 0.5
						or high.Y <= from.Y + 0.5
						or to.Y <= low.Y + 0.5,
					name .. " overlaps " .. names[j]
				)
			end
		end
		local note = s.find("Note")
		t.ok(note.TextBounds.X <= note.AbsoluteSize.X + 0.5, "note is cut off")
		print(
			`{viewport.X}: 9x{rows} view {view.AbsoluteSize.X}x{view.AbsoluteSize.Y}, square {s.find("Cell1").AbsoluteSize.X + 2}`
		)
	end

	for _, screen in SIZES do
		local name, viewport, theme = screen[1], screen[2], screen[3]
		for _, rows in { 9, 12, 15 } do
			t.test(`9x{rows} ({name})`, function()
				local s = boot(viewport, theme)
				s.open(rows)
				laidOut(s, rows, viewport)
				s.c:shot(`mines_{name}_{rows}_start`)

				-- a flag guards its square, both ways of placing one
				local bomb = s.hidden(true)
				s.tap("Flag")
				s.tap("Cell" .. bomb)
				t.ok(s.find("Cell" .. bomb):FindFirstChild("Flag").Visible, "no flag")
				s.tap("Open")
				s.tap("Cell" .. bomb)
				t.eq(s.state.hits[1], 0, "a flagged square was opened")
				s.c:run(function() end)
				local at = s.find("Cell" .. bomb).AbsolutePosition + s.find("Cell" .. bomb).AbsoluteSize / 2
				s.c:drag({ at, at }, 0.8) -- hold: takes the flag off, and opens nothing
				s.world:advance(0.2)
				t.ok(not s.find("Cell" .. bomb):FindFirstChild("Flag").Visible, "hold did not unflag")
				t.eq(s.state.hits[1], 0, "a hold opened the square")

				for _ = 1, 4 do
					local i = s.hidden(false)
					if i then
						s.tap("Cell" .. i)
					end
				end
				s.tap("Cell" .. bomb)
				t.eq(s.state.hits[1], 1)
				s.world:advance(0.5)
				t.ok(s.find("Frozen"), "no word of the wait")
				local safe = s.hidden(false)
				s.tap("Cell" .. safe)
				t.eq(s.state.seen[1][safe], -1, "opened while frozen")
				s.c:shot(`mines_{name}_{rows}_mine`)
				s.world:advance(10)
				t.ok(not s.find("Frozen"), "the wait never ended")

				while not s.c:findText("You won!") do
					local i = s.hidden(false)
					if not i then
						break
					end
					s.tap("Cell" .. i)
					t.ok(s.state.seen[1][i] ~= -1, "a tap did nothing")
				end
				s.world:advance(3)
				t.ok(s.c:findText("You won!"), "no win\n" .. s.c:tree())
				t.ok(s.c:findText("Cleared the field first"))
				s.c:shot(`mines_{name}_{rows}_won`)
			end)
		end
	end
end
