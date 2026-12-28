-- Mounts the Word Bits view on its own and drags pieces with real Rules.

local SMALL = { viewport = Vector2.new(320, 568), area = Vector2.new(304, 390) }
local PHONE = { viewport = Vector2.new(390, 844), area = Vector2.new(366, 500) }
local PC = { viewport = Vector2.new(1280, 800), area = Vector2.new(640, 640) }

return function(t)
	local function stage(screen, theme, solved)
		local world = t.World.new()
		local server = world:startServer()
		local client = server:join({ UserId = 7, Name = "Tester", viewport = screen.viewport })
		world:advance(1)
		local globals = client.ctx.globals
		local shared = globals.game:GetService("ReplicatedStorage").Shared
		local scripts = client.ctx.playerScripts.Client
		local Rules = client:require(shared.Games.WordBits.Rules)
		local Board = client:require(shared.Games.WordBits.Board)
		local Rng = client:require(shared.Rng)
		local View = client:require(scripts.Games.WordBitsView)
		local Theme = client:require(scripts.Ui.Theme)

		local s = { world = world, client = client, sent = {} }
		s.state = Rules.new(5, 1)
		if solved then
			-- the dealt answer, all but the first piece (which starts in a clear spot)
			local deal = Board.generate(Rng.new(5))
			local solution = deal.solution
			s.state.pieces = deal.pieces
			for i, spot in deal.start do
				s.state.at[1][i] = { spot[1], spot[2] }
			end
			for i = 2, #solution do
				s.state.at[1][i] = { solution[i][1], solution[i][2] }
			end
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
				seat = 1,
				state = Rules.view(s.state, 1),
				act = function(action)
					table.insert(s.sent, action)
					t.ok(Rules.validate(s.state, 1, action, 1), "view sent an illegal move")
					Rules.apply(s.state, 1, action, 1)
				end,
				now = function()
					return 1
				end,
			})
			s.view.setTurn(true)
		end)
		world:advance(0.2)
		function s.find(name)
			return s.area:FindFirstChild(name, true)
		end
		return s
	end

	for _, case in { { "small", SMALL, "light" }, { "phone", PHONE, "dark" }, { "pc", PC, "light" } } do
		local tag, screen, theme = case[1], case[2], case[3]
		t.test("layout " .. tag, function()
			local s = stage(screen, theme, true)
			local grid = s.find("Grid")
			local low, high = s.area.AbsolutePosition, s.area.AbsolutePosition + s.area.AbsoluteSize
			t.ok(grid.AbsolutePosition.X >= low.X - 1 and grid.AbsolutePosition.Y >= low.Y - 1)
			t.ok(grid.AbsolutePosition.X + grid.AbsoluteSize.X <= high.X + 1)
			t.ok(grid.AbsolutePosition.Y + grid.AbsoluteSize.Y <= high.Y + 1)
			s.client:shot("bits_" .. tag)
		end)
	end

	t.test("dragging a piece moves it and sends the move", function()
		local s = stage(PHONE, "light", false)
		local piece = s.find("Piece1")
		local cell = s.find("Grid").AbsoluteSize.X / 8
		local from = piece.AbsolutePosition + Vector2.new(cell / 2, cell / 2)
		s.client:drag({ from, from + Vector2.new(0, 3 * cell) }, 0.3)
		s.world:advance(0.5)
		t.eq(#s.sent, 1)
		t.eq(s.sent[1].piece, 1)
		s.client:shot("bits_dragged")
	end)
end
