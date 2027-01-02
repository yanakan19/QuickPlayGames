--!strict
-- easy: looks one turn ahead and sometimes just moves something.
-- medium: thinks of the reply, with a little fuzziness.
-- hard: three turns ahead and seldom careless.
local Board = require("./Board")
local Rules = require("./Rules")
local Search = require("./Search")

local Cpu = {}

-- How often each level moves without looking, then how it searches when it does.
local LEVELS: { [string]: { slip: number, depth: number, noise: number } } = {
	easy = { slip = 0.2, depth = 2, noise = 60 },
	medium = { slip = 0.1, depth = 2, noise = 30 },
	hard = { slip = 0.04, depth = 3, noise = 20 },
}

local function think(state: Rules.State, seat: number, level: string, rng: any): Board.Hop
	local side = Rules.side(state, seat)
	local how = LEVELS[level] or LEVELS.medium
	if rng:chance(how.slip) then
		return rng:pick(Board.hops(state.board, side, state.chain))
	end
	return Search.best(state.board, side, state.chain, {
		depth = how.depth,
		noise = how.noise,
		nodes = 5000,
		rng = rng,
		history = state.keys,
	})
end

function Cpu.next(state: Rules.State, seat: number, level: string, rng: any, _now: number): (number, any?)
	if state.done or state.turn ~= seat then
		return 0.3, nil
	end
	-- Long enough for the last move to glide home.
	local wait = rng:range(0.6, 1.2)
	local began = os.clock()
	local hop = think(state, seat, level, rng)
	return math.max(0.4, wait - (os.clock() - began)), { from = hop.from, to = hop.to }
end

return Cpu
