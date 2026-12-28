--!strict
-- A small alpha-beta search over whole turns. A position with a jump waiting is
-- never judged: the search plays it out first.
local Breathe = require("../../Breathe")
local Board = require("./Board")

export type Options = {
	depth: number, -- deepest to look
	nodes: number?, -- stop deepening after about this many positions
	noise: number?, -- random points added to each choice
	rng: any?,
	history: { string }?, -- earlier positions, so a draw by repeating is seen
}

local Search = {}

local WIN = 100000
local SLICE = 150 -- positions between pauses

local nodes, limit = 0, 0
local stopped = false

local function judge(board: { number }, side: number): number
	local score, material = 0, 0
	local kings: { number } = {}
	local others: { number } = {}
	local count = 0
	for square = 1, 64 do
		local piece = board[square]
		if piece ~= 0 then
			local sign = if piece > 0 then 1 else -1
			local file, rank = (square - 1) % 8, (square - 1) // 8
			local worth
			count += 1
			if piece == sign then
				local advanced = if sign > 0 then rank else 7 - rank
				-- The back row guards against crowning.
				worth = 100 + advanced * 3 + (if advanced == 0 then 10 else 0)
				material += sign * 100
			else
				worth = 165
				material += sign * 165
			end
			if file >= 2 and file <= 5 and rank >= 2 and rank <= 5 then
				worth += 5
			end
			score += sign * worth
		end
	end
	-- Ahead with few pieces left: kings go and fetch the others, to finish it.
	if count <= 10 and material ~= 0 then
		local lead = if material > 0 then 1 else -1
		for square = 1, 64 do
			local piece = board[square]
			if piece * lead == 2 then
				table.insert(kings, square)
			elseif piece * lead < 0 then
				table.insert(others, square)
			end
		end
		for _, a in kings do
			local near = 14
			for _, b in others do
				local far =
					math.max(math.abs((a - 1) % 8 - (b - 1) % 8), math.abs((a - 1) // 8 - (b - 1) // 8))
				near = math.min(near, far)
			end
			score -= lead * near * 4
		end
		score += lead * (10 - count) * 8
	end
	return score * side
end

local function negamax(board: { number }, side: number, depth: number, alpha: number, beta: number): number
	nodes += 1
	if nodes % SLICE == 0 then
		Breathe()
	end
	if limit > 0 and nodes > limit then
		stopped = true
		return 0
	end
	local turns = Board.turns(board, side, 0)
	if #turns == 0 then
		return -WIN - depth
	end
	if depth <= 0 and not turns[1].takes then
		return judge(board, side)
	end
	for _, turn in turns do
		local score = -negamax(turn.board, -side, depth - 1, -beta, -alpha)
		if score >= beta then
			return score
		end
		alpha = math.max(alpha, score)
	end
	return alpha
end

-- The first hop of the best turn. There must be at least one.
function Search.best(board: { number }, side: number, chain: number, options: Options): Board.Hop
	local turns = Board.turns(board, side, chain)
	if #turns == 1 then
		return turns[1].hops[1]
	end
	local rng = options.rng
	local seen: { [string]: number } = {}
	for _, key in options.history or {} do
		seen[key] = (seen[key] or 0) + 1
	end
	local noise: { number } = {}
	for i = 1, #turns do
		noise[i] = if rng and options.noise then rng:range(0, options.noise) else 0
	end

	nodes, limit, stopped = 0, 0, false
	local best = turns[1]
	-- Deepen a step at a time so a node budget still leaves a whole answer.
	for depth = 1, options.depth do
		-- The first depth always finishes.
		limit = if depth > 1 then options.nodes or 0 else 0
		local found: Board.Turn? = nil
		local top = -math.huge
		for i, turn in turns do
			local score
			if (seen[Board.key(turn.board, -side)] or 0) >= 2 then
				score = 0
			else
				-- Only choices within reach of the best need an exact score.
				local floor = top - (options.noise or 0) - 1
				score = -negamax(turn.board, -side, depth - 1, -math.huge, -floor)
			end
			if stopped then
				break
			end
			score += noise[i]
			if score > top then
				found, top = turn, score
			end
		end
		if stopped or not found then
			break
		end
		best = found :: Board.Turn
	end
	return best.hops[1]
end

return Search
