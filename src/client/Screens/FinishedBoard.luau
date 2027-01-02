--!strict
-- The last board of a lobby game, to look at after its results are put away.
-- (Elsewhere the finished board is still on screen under the result popup.)
local Common = require(script.Parent.Common)
local Games = require(script.Parent.Parent.Core.Games)
local Layout = require(script.Parent.Parent.Core.Layout)
local Router = require(script.Parent.Parent.Core.Router)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Theme = require(script.Parent.Parent.Ui.Theme)

local FinishedBoard = {}

-- What the game screen knew when it closed.
export type Kept = {
	gameId: string,
	seat: number,
	state: any,
	at: number, -- the game's clock then
	styles: any,
	colourBlind: boolean,
	opponent: string,
}

local NAME = "FinishedBoard"

function FinishedBoard.close()
	local open = Router.find(NAME)
	if open then
		open.close()
	end
end

-- `leave` asks about leaving the lobby; the button under the board goes back.
function FinishedBoard.open(kept: Kept, leave: () -> ())
	Router.push(NAME, "none", function(screen)
		local page = screen.frame
		local head =
			Kit.group({ Size = UDim2.new(1, -32, 0, 48), Position = UDim2.fromOffset(16, 8), Parent = page })
		Common.backButton(leave, { Name = "Leave", Position = UDim2.fromOffset(3, 2), Parent = head })
		Kit.text(Games.title(kept.gameId), Theme.Size.Heading, {
			Position = UDim2.fromOffset(56, 0),
			Size = UDim2.new(1, -112, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = head,
		})
		local area = Kit.group({ Name = "GameArea", Position = UDim2.fromOffset(8, 64), Parent = page })
		screen.maid:add(Layout.watch(function()
			area.Size = UDim2.new(1, -16, 1, -128)
		end))
		local results = Common.button("See result", "plain", screen.close, {
			Name = "SeeResult",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.fromOffset(112, 36),
			TextSize = Theme.Size.Label,
			Parent = page,
		})
		Theme.bind(results, { TextColor3 = "quiet" })
		local view = Games.view(kept.gameId).mount({
			parent = area,
			seat = kept.seat,
			state = kept.state,
			act = function() end,
			now = function()
				return kept.at
			end,
			colourBlind = kept.colourBlind,
			styles = kept.styles,
			cpu = false,
			opponent = kept.opponent,
		} :: any)
		view.setTurn(false)
		screen.maid:add(function()
			view.destroy()
		end)
	end)
end

return FinishedBoard
