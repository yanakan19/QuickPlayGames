-- The daily challenge: one solo game a day, the same puzzle for everyone, one
-- scored try. Days are UTC. Pure data and logic, used by both sides.
local Catalog = require("./Catalog")

local Daily = {}

-- One of these a day, in turn. Each is played alone, has one number to beat and
-- can be run entirely by the server.
Daily.games = { "WordGuess", "ColourSort", "Backwords", "Game2048", "Sudoku" }

-- Above any score or count of seconds.
local SPAN = 100000

function Daily.day(time: number): number
	return math.floor(time / 86400)
end

-- `has` says whether a game can be played here. nil when none of them can.
function Daily.pick(day: number, has: (string) -> boolean): string?
	local count = #Daily.games
	for step = 0, count - 1 do
		local id = Daily.games[(day + step) % count + 1]
		if has(id) then
			return id
		end
	end
	return nil
end

-- Whether a smaller score is the better one.
function Daily.low(gameId: string): boolean
	local info = Catalog.byId[gameId]
	return info ~= nil and (info.best or info.practiceBest) == "low"
end

function Daily.unit(gameId: string): string
	local info = Catalog.byId[gameId]
	return (info and info.unit) or "points"
end

-- A score and the seconds it took, as one number to sort by: the score decides,
-- then the quicker of two equal scores.
function Daily.key(gameId: string, value: number, seconds: number): number
	local time = math.clamp(math.floor(seconds), 0, SPAN - 1)
	local whole = math.clamp(math.floor(value + 0.5), 0, SPAN - 1)
	return whole * SPAN + (if Daily.low(gameId) then time else SPAN - 1 - time)
end

function Daily.value(key: number): number
	return math.floor(key / SPAN)
end

return Daily
