--!strict
-- The popup for one game: what it is, your best, and every way to play it.
local Common = require(script.Parent.Common)
local GameCard = require(script.Parent.GameCard)
local Icons = require(script.Parent.Icons)
local Sheets = require(script.Parent.Sheets)
local Bests = require(script.Parent.Parent.Core.Bests)
local Games = require(script.Parent.Parent.Core.Games)
local Layout = require(script.Parent.Parent.Core.Layout)
local Router = require(script.Parent.Parent.Core.Router)
local Store = require(script.Parent.Parent.Core.Store)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Settings = require(game:GetService("ReplicatedStorage").Shared.Settings)
local Xp = require(game:GetService("ReplicatedStorage").Shared.Xp)

local LEVELS = { "Easy", "Medium", "Hard" }
-- What a game's length is counted in, where it is not "Games".
local COUNTED = {
	MathBattle = "Best of",
	TicTacToe = "First to",
	TwentyOne = "Points to win",
	MiniGolf = "Holes",
	Flags = "Questions",
	HigherLower = "Questions",
	Capitals = "Questions",
	OddOneOut = "Questions",
	CountryShapes = "Questions",
	EmojiRiddles = "Questions",
	MysteryAnimal = "Questions",
	MapPin = "Places",
	Bowling = "Frames",
	Archery = "Turns",
	Darts = "Turns",
	PenaltyShootout = "Shots each",
	WordGuess = "Rounds",
	Backwords = "Words",
	WordHunt = "Rounds",
	Anagrams = "Rounds",
	NameThemAll = "Categories",
	Sudoku = "Grid: 4x4, 6x6 or 9x9",
	ElementSymbols = "Questions",
	Shuffleboard = "First to",
	Basketball = "Balls each",
	TowerClimb = "Ledges to the top",
	Minesweeper = "Field",
}
-- Choices that are named rather than counted.
local NAMED: { [string]: { [number]: string } } = {
	Sudoku = { [4] = "Easy", [6] = "Medium", [9] = "Hard" },
	Minesweeper = { [9] = "9x9", [12] = "9x12", [15] = "9x15" },
}

local GamePage = {}

-- The CPU level last chosen for each game.
local chosenLevels: { [string]: number } = {}

-- The length last chosen for each game.
local chosenRounds: { [string]: number } = {}

function GamePage.rounds(gameId: string): number?
	local game = Settings.rounds[gameId]
	local value = chosenRounds[gameId]
	return if game and value ~= game.usual then value else nil
end

-- The label and the choices, when a game has more than one length. Also the lobby's.
function GamePage.roundsPicker(
	parent: Instance,
	gameId: string,
	value: number?,
	onPick: ((number) -> ())?,
	order: number
): Frame?
	local game = Settings.rounds[gameId]
	if not game or #game.choices < 2 then
		return nil
	end
	local box =
		Kit.group({ Name = "Rounds", Size = UDim2.new(1, 0, 0, 70), LayoutOrder = order, Parent = parent })
	local now = value or game.usual
	local named = NAMED[gameId] or {}
	local title = Kit.text(COUNTED[gameId] or "Games", 14, {
		Size = UDim2.new(1, 0, 0, 18),
		Theme = { TextColor3 = "quiet" },
		Parent = box,
	})
	if not onPick then
		box.Size = UDim2.new(1, 0, 0, 18)
		title.Text = `{title.Text}: {named[now] or now}`
		return box
	end
	local labels = {}
	for i, choice in game.choices do
		labels[i] = named[choice] or tostring(choice)
	end
	Common.pills(box, labels, table.find(game.choices, now), function(i)
		onPick(game.choices[i])
	end, { Position = UDim2.fromOffset(0, 26) })
	return box
end

-- Whether "Time limit: Off" was last chosen for a game that offers it.
local chosenUntimed: { [string]: boolean } = {}

function GamePage.untimed(gameId: string): boolean
	return Settings.untimable[gameId] == true and chosenUntimed[gameId] == true
end

-- "Time limit" On or Off, for the games that can do without. Also the room's and
-- the lobby's; without `onPick` it only says what was chosen.
function GamePage.timePicker(
	parent: Instance,
	gameId: string,
	untimed: boolean,
	onPick: ((boolean) -> ())?,
	order: number,
	note: string?
): Frame?
	if not Settings.untimable[gameId] then
		return nil
	end
	local box = Kit.group({
		Name = "TimeLimit",
		Size = UDim2.new(1, 0, 0, if onPick then 44 else 18),
		LayoutOrder = order,
		Parent = parent,
	})
	Kit.text(if onPick then "Time limit" else `Time limit: {if untimed then "Off" else "On"}`, 14, {
		Size = UDim2.new(1, -120, 0, if onPick and not note then 44 else 18),
		Position = UDim2.fromOffset(0, if onPick and note then 4 else 0),
		Theme = { TextColor3 = "quiet" },
		Parent = box,
	})
	if onPick then
		if note then
			Kit.text(note, 12, {
				Name = "Note",
				Position = UDim2.fromOffset(0, 24),
				Size = UDim2.new(1, -120, 0, 16),
				Theme = { TextColor3 = "quiet" },
				Parent = box,
			})
		end
		Common.pills(box, { "On", "Off" }, if untimed then 2 else 1, function(i)
			onPick(i == 2)
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 0) }, true)
	end
	return box
end

local NOBODY = "No games against people yet"

-- "Your best: 8 guesses", or your record against people.
local function standing(gameId: string): string
	local profile = Store.get("profile")
	local info = Games.info(gameId) :: any
	if info.best then
		local today, all = Bests.score(profile, gameId)
		local line = Common.bests("score", today, all)
		if info.daily then
			line = if line == "" then "Same for everyone today" else "Daily · " .. line
		end
		if line ~= "" then
			return line
		end
	end
	local record = profile and profile.games[gameId]
	return if record then "You: " .. Common.record(record) else NOBODY
end

function GamePage.open(app: any, gameId: string)
	local family = Games.family(gameId)
	local base = family[1]
	local info = Games.info(base)
	if not info then
		return
	end
	local chosen = Sheets.variant(gameId)
	Router.sheet("Game", function(content, sheet)
		-- A short phone gets a small picture and tight rows, so Play is in reach.
		local short = Layout.size().Y < 700
		local picture = if short then 48 else 96
		local tall = if short then 44 else 52
		local top = Kit.group({ Size = UDim2.new(1, 0, 0, picture), LayoutOrder = 1, Parent = content })
		Icons.draw(base, picture, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Parent = top,
		})
		local star = GameCard.star(app, base, sheet.maid, { Position = UDim2.fromOffset(3, 3), Parent = top })
		star.BackgroundTransparency = 0
		Theme.bind(star, { BackgroundColor3 = "card" })
		Kit.new("UICorner", { CornerRadius = UDim.new(0, Theme.Corner.button), Parent = star })
		Kit.outline(star)
		local close = Kit.new("TextButton", {
			Name = "Close",
			Text = "×",
			TextSize = 28,
			FontFace = Theme.Title,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -3, 0, 3),
			Size = UDim2.fromOffset(44, 44),
			Corner = Theme.Corner.button,
			Theme = { BackgroundColor3 = "card", TextColor3 = "text" },
			Parent = top,
		})
		Kit.outline(close)
		if Icons.centre(close, "close", 16, "text") then
			close.Text = ""
		end
		Common.tappable(close, sheet.close)

		Common.centered(info.name, 28, nil, { LayoutOrder = 2, Parent = content })
		if not short then
			Common.centered(info.blurb, 14, "quiet", { LayoutOrder = 3, Parent = content })
		end

		local body = Kit.group({
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 5,
			Parent = content,
		}, {
			Kit.stack("y", if short then 8 else 16, Enum.HorizontalAlignment.Center),
			Kit.pad(Theme.Gap.xs),
		})
		local drawn = sheet.maid:add(Maid.new())

		-- Everything below follows the chosen way of playing.
		local function draw()
			drawn:clean()
			local id = chosen
			local function add<T>(instance: T): T
				drawn:add(instance :: any)
				return instance
			end

			local record = standing(id)
			if not short or record ~= NOBODY then
				add(Common.centered(record, 14, nil, { Name = "Standing", LayoutOrder = 1, Parent = body }))
			end
			local rounds = GamePage.roundsPicker(body, id, chosenRounds[id], function(value)
				chosenRounds[id] = value
			end, 2)
			if rounds then
				add(rounds)
			end
			local timing = GamePage.timePicker(body, id, chosenUntimed[id] == true, function(off)
				chosenUntimed[id] = off
			end, 3, "Not for quick match")
			if timing then
				add(timing)
			end

			local function friend()
				app.play("friend", id)
			end
			sheet.primary = friend
			add(
				Common.centered(
					Xp.peopleLine(),
					12,
					"good",
					{ Name = "PeopleXp", LayoutOrder = 4, Parent = body }
				)
			)
			add(Common.button("Play a Friend", "brand", friend, {
				Name = "Play a friend",
				LayoutOrder = 5,
				Size = UDim2.new(1, 0, 0, tall),
				Parent = body,
			}))

			local find = add(Common.button("", "main", function()
				app.play("find", id)
			end, {
				Name = "FindOpponent",
				LayoutOrder = 6,
				Size = UDim2.new(1, 0, 0, tall),
				Parent = body,
			}))
			local label = Kit.text("Find an Opponent", 20, {
				Size = UDim2.fromScale(1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				Theme = { TextColor3 = "onAccent" },
				Parent = find,
			})
			local count = Kit.text("", 12, {
				Position = UDim2.fromOffset(0, tall - 22),
				Size = UDim2.new(1, 0, 0, 16),
				TextXAlignment = Enum.TextXAlignment.Center,
				Theme = { TextColor3 = "onAccent" },
				Parent = find,
			})
			drawn:add(Store.watch("counts", function(counts)
				local entry = counts and counts[id]
				local text = if entry and entry.waiting > 0
					then `{entry.waiting} waiting: play instantly`
					elseif entry and entry.playing > 0 then `{entry.playing} playing now`
					else ""
				count.Text = text
				label.Size = UDim2.new(1, 0, 1, if text == "" then 0 else -16)
			end))

			-- On a short phone the levels' heading says it instead.
			local levels = Games.hasCpu(id) and id ~= "TwentyOne"
			if (Games.solo(id) or Games.hasCpu(id)) and not (short and levels) then
				add(
					Common.centered(
						Xp.soloLine(),
						12,
						"quiet",
						{ Name = "SoloXp", LayoutOrder = 7, Parent = body }
					)
				)
			end

			if Games.solo(id) then
				add(Common.button("Practise", "plain", function()
					app.play("practice", id)
				end, { Name = "Practice", LayoutOrder = 8, Parent = body }))
			elseif Games.hasCpu(id) then
				if id == "TwentyOne" then
					-- One CPU, with a printed rule: there is no level to choose.
					add(Common.button("Play the CPU", "plain", function()
						app.play("cpu", id, "medium")
					end, { Name = "Medium", LayoutOrder = 8, Parent = body }))
				else
					local box = add(
						Kit.group({ Size = UDim2.new(1, 0, 0, 80 + tall), LayoutOrder = 8, Parent = body })
					)
					Kit.text(
						if short then Xp.soloLine() else "Practise against the CPU",
						if short then 12 else 14,
						{
							Size = UDim2.new(1, 0, 0, 18),
							Theme = { TextColor3 = "quiet" },
							Parent = box,
						}
					)
					-- Choosing a level only selects it; Play starts.
					Common.pills(box, LEVELS, chosenLevels[id] or 2, function(i)
						chosenLevels[id] = i
					end, { Position = UDim2.fromOffset(0, 26) })
					Common.button("Play  ›", "brand", function()
						app.play("cpu", id, string.lower(LEVELS[chosenLevels[id] or 2]))
					end, {
						Name = "PlayCpu",
						Position = UDim2.fromOffset(0, 76),
						Size = UDim2.new(1, 0, 0, tall),
						Parent = box,
					})
				end
			end
		end

		if #family > 1 then
			Common.segmented(content, Sheets.variants(family), table.find(family, chosen), function(i)
				chosen = family[i]
				Sheets.remember(chosen)
				draw()
			end, 4)
		end
		draw()
	end, nil, true)
end

return GamePage
