--!strict
-- Rolls, then picks a token. Easy picks any. Medium takes a capture, a way home
-- or a token out when it can. Hard also weighs who could hit it afterwards.
local Rules = require("./Rules")
local Types = require("../../Types")

local Cpu = {}

-- Enemy tokens up to six squares behind `square`.
local function threats(state: Rules.State, seat: number, square: number): number
	local count = 0
	local other = 3 - seat
	for _, progress in state.at[other] do
		local at = Rules.square(other, progress)
		if at then
			local behind = (square - at) % Rules.TRACK
			if behind >= 1 and behind <= 6 then
				count += 1
			end
		end
	end
	return count
end

local function worth(state: Rules.State, seat: number, token: number, hard: boolean): number
	local from = state.at[seat][token]
	local to = Rules.target(from, state.die) :: number
	local score = to / 10
	if to == Rules.HOME then
		score += 20
	elseif to > 51 and from <= 51 then
		score += 8
	end
	if from == 0 then
		score += 12
	end
	local square = Rules.square(seat, to)
	local other = 3 - seat
	if square and not Rules.SAFE[square] then
		for _, progress in state.at[other] do
			if Rules.square(other, progress) == square then
				score += 25 + progress / 5
			end
		end
	end
	if hard then
		if square then
			score += if Rules.SAFE[square] then 6 else -threats(state, seat, square) * (4 + to / 8)
		end
		local now = Rules.square(seat, from)
		if now and not Rules.SAFE[now] then
			score += threats(state, seat, now) * (4 + from / 8)
		end
	end
	return score
end

function Cpu.next(
	state: Rules.State,
	seat: number,
	level: Types.Level,
	rng: any,
	_now: number
): (number, any?)
	if Rules.turn(state) ~= seat then
		return 0.2, nil
	end
	if not state.moving then
		return rng:range(0.5, 0.9), { roll = true }
	end
	local choices = Rules.moves(state, seat, state.die)
	local best = choices[rng:int(1, #choices)]
	if level ~= "easy" then
		local top = -math.huge
		for _, token in choices do
			local score = worth(state, seat, token, level == "hard")
			if score > top then
				best, top = token, score
			end
		end
	end
	return rng:range(0.4, 0.8), { token = best }
end

return Cpu
