--!strict
-- Reaction Duel: the panel says Wait, turns green after a random 1.5 to 5 seconds,
-- and the faster tap takes the round. Most rounds wins. Both play at once.
-- Action: { round = current round, ms = time measured from green on that device }
--      or { round = current round, early = true }
-- The server never tells when green comes: it turns the panel green itself, in tick.
-- A time must fit inside what the server has seen go by since then, and one claimed
-- far shorter than that is raised to it, so waiting and then lying gains nothing.
local Rounds = require("../../Rounds")
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type State = {
	delays: { number }, -- seconds of Wait in each round
	round: number,
	total: number,
	phase: "wait" | "go" | "result",
	phaseAt: number, -- in "go": when it turned green
	picks: { number }, -- this round: 0 not tapped, -1 too soon, else ms
	winner: number, -- of the round shown
	wins: { number },
	best: { number }, -- fastest ms, -1 none
	times: { number }, -- practice: seat 1's pick each go
	done: boolean,
	solo: boolean,
}

local Rules = {
	MIN_MS = 100, -- quicker than this is a guess: too soon
	MAX_MS = 3000,
	ANSWER = 3, -- seconds after green before the round is decided without you
	MAX_LAG = 0.8, -- the most delay, there and back, that costs nothing
	SLACK = 0.05, -- clocks on the two sides do not tick quite alike
	REVEAL = 2.5,
	SOLO = 5,
	CONFIG = { choices = { 3, 5, 7 }, usual = 5 } :: Rounds.Config,
}

function Rules.need(total: number): number
	return total // 2 + 1
end

function Rules.new(seed: number, _first: number, options: Types.Options?): State
	local solo = options ~= nil and options.solo == true
	local total = if solo then Rules.SOLO else Rounds.count(Rules.CONFIG, options)
	local rng = Rng.new(seed)
	local delays = {}
	for i = 1, total do
		delays[i] = rng:range(1.5, 5)
	end
	return {
		delays = delays,
		round = 1,
		total = total,
		phase = "wait",
		phaseAt = 0,
		picks = { 0, 0 },
		winner = 0,
		wins = { 0, 0 },
		best = { -1, -1 },
		times = {},
		done = false,
		solo = solo,
	}
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.done or state.phase == "result" or (seat ~= 1 and seat ~= 2) or (state.solo and seat ~= 1) then
		return false
	end
	if now < 0 or state.picks[seat] ~= 0 or type(action) ~= "table" then
		return false
	end
	local a = action :: any
	if a.round ~= state.round then
		return false
	elseif a.early == true then
		return true
	end
	return state.phase == "go"
		and Check.number(a.ms, 0, Rules.MAX_MS)
		and a.ms <= (now - state.phaseAt + Rules.SLACK) * 1000
end

local function decide(state: State, now: number): Types.Event
	local a, b = state.picks[1], state.picks[2]
	local winner = 0
	if not state.solo then
		if a == -1 or b == -1 then
			winner = if a == -1 then 2 else 1
		elseif a ~= b then
			winner = if b == 0 or (a ~= 0 and a < b) then 1 else 2
		end
		if winner ~= 0 then
			state.wins[winner] += 1
		end
	else
		state.times[state.round] = a
	end
	state.winner = winner
	state.phase, state.phaseAt = "result", now
	return { kind = "decided", winner = winner, round = state.round }
end

function Rules.apply(state: State, seat: number, action: any, now: number): { Types.Event }
	local early = action.early == true or action.ms < Rules.MIN_MS
	if early then
		state.picks[seat] = -1
	else
		local least = (now - state.phaseAt - Rules.MAX_LAG) * 1000
		local ms = math.floor(math.max(action.ms, least) + 0.5)
		state.picks[seat] = ms
		if state.best[seat] < 0 or ms < state.best[seat] then
			state.best[seat] = ms
		end
	end
	local events: { Types.Event } = { { kind = "tap", seat = seat } }
	-- Too soon settles it at once.
	if early or state.solo or (state.picks[1] ~= 0 and state.picks[2] ~= 0) then
		table.insert(events, decide(state, now))
	end
	return events
end

local function over(state: State): boolean
	local need = Rules.need(state.total)
	return state.round >= state.total or (not state.solo and (state.wins[1] >= need or state.wins[2] >= need))
end

function Rules.tick(state: State, now: number): { Types.Event }
	if state.done then
		return {}
	end
	if state.phase == "wait" then
		if now >= state.phaseAt + state.delays[state.round] then
			state.phase, state.phaseAt = "go", now
			return { { kind = "go" } }
		end
	elseif state.phase == "go" then
		if now >= state.phaseAt + Rules.ANSWER + Rules.MAX_LAG then
			return { decide(state, now) }
		end
	elseif now >= state.phaseAt + Rules.REVEAL then
		if over(state) then
			state.done = true
			return { { kind = "done" } }
		end
		state.round += 1
		state.phase, state.phaseAt = "wait", now
		state.picks = { 0, 0 }
		state.winner = 0
		return { { kind = "round", round = state.round } }
	end
	return {}
end

function Rules.result(state: State): Types.Result?
	if not state.done then
		return nil
	end
	if state.solo then
		return { winner = 1, reason = "goes", score = { math.max(state.best[1], 0), 0 } }
	end
	local a, b = state.wins[1], state.wins[2]
	local winner = if a == b then 0 elseif a > b then 1 else 2
	return { winner = winner, reason = "rounds", score = { a, b } }
end

function Rules.best(state: State, seat: number): number?
	return if state.best[seat] > 0 then state.best[seat] else nil
end

function Rules.view(state: State, seat: number): any
	local shown = state.phase == "result"
	local other = 3 - seat
	return {
		round = state.round,
		rounds = state.total,
		need = Rules.need(state.total),
		phase = state.phase,
		pick = state.picks[seat],
		-- Their time only once the round is over, or it could be undercut.
		theirs = if shown then state.picks[other] else 0,
		theyTapped = state.picks[other] ~= 0,
		winner = state.winner,
		score = if state.solo then { math.max(state.best[1], 0), 0 } else table.clone(state.wins),
		best = state.best[seat],
		times = if state.solo then table.clone(state.times) else nil,
		series = if state.solo
			then nil
			else {
				-- A mode of its own: the view shows its own rounds, so no card from the frame.
				mode = "reaction",
				round = state.round,
				total = state.total,
				wins = table.clone(state.wins),
				over = false,
				winner = 0,
			},
		done = state.done,
		solo = if state.solo then true else nil,
	}
end

return Rules
