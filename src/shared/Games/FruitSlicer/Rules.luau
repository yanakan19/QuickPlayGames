--!strict
-- Fruit Slicer: the same fruit and bombs are thrown up for both; each cuts their
-- own. Where everything is at any moment follows from the seed, so a player only
-- sends a short stroke and when it was made, and what it cut is worked out here.
-- Action: { at, x1, y1, x2, y2 }.
local Check = require("../../Check")
local Rng = require("../../Rng")
local Types = require("../../Types")

export type Item = { t: number, life: number, x: number, vx: number, vy: number, bomb: boolean, kind: number }
export type Player = {
	cut: { number }, -- items already sliced, by place in the list
	points: number,
	last: number, -- time of the latest stroke
	recent: { number }, -- stroke times within the last second
}
export type State = { seed: number, over: boolean, players: { Player } }

local Rules = {
	duration = 45,
	W = 100,
	H = 130,
	G = 70,
	FRUIT = 8, -- reach around a fruit's centre
	BOMB = 6, -- and a bomb's, a little kinder
	KINDS = 12,
	STROKE = 40, -- the longest one message may be
	PENALTY = 3,
}

local START = 140 -- below the bottom edge
local LATE, EARLY = 0.6, 0.1
local PER_SECOND = 14

local lists: { [number]: { Item } } = {}

function Rules.items(seed: number): { Item }
	local known = lists[seed]
	if known then
		return known
	end
	local rng = Rng.new(seed)
	local list: { Item } = {}
	local t = 0.4
	while t < Rules.duration - 1.5 do
		local many = rng:int(2, if t < 12 then 2 else 3)
		local bombs = 0
		for n = 1, many do
			local vy = math.sqrt(2 * Rules.G * (START - rng:range(18, 62)))
			local life = 2 * vy / Rules.G
			local x = rng:range(12, 88)
			local bomb = rng:float() < 0.17 and t > 3 and (many == 1 or bombs < many - 1)
			bombs += if bomb then 1 else 0
			table.insert(list, {
				t = t + (n - 1) * 0.14,
				life = life,
				x = x,
				vx = (50 - x) / life * rng:range(0.1, 1.2),
				vy = vy,
				bomb = bomb,
				kind = rng:int(1, Rules.KINDS),
			})
		end
		t += math.max(0.85, 1.3 - t * 0.012)
	end
	lists[seed] = list
	return list
end

function Rules.at(item: Item, now: number): (number, number)
	local t = now - item.t
	return item.x + item.vx * t, START - item.vy * t + Rules.G / 2 * t * t
end

local function near(px: number, py: number, x1: number, y1: number, x2: number, y2: number): number
	local dx, dy = x2 - x1, y2 - y1
	local long = dx * dx + dy * dy
	local f = if long > 0 then math.clamp(((px - x1) * dx + (py - y1) * dy) / long, 0, 1) else 0
	local ox, oy = px - x1 - dx * f, py - y1 - dy * f
	return math.sqrt(ox * ox + oy * oy)
end

-- What a stroke at a moment cuts, among what is still whole for this player.
function Rules.hits(player: Player, seed: number, stroke: any): { number }
	local out = {}
	local at = stroke.at
	for i, item in Rules.items(seed) do
		if item.t > at then
			break
		end
		if at <= item.t + item.life and not table.find(player.cut, i) then
			local x, y = Rules.at(item, at)
			local reach = if item.bomb then Rules.BOMB else Rules.FRUIT
			if y < Rules.H and near(x, y, stroke.x1, stroke.y1, stroke.x2, stroke.y2) <= reach then
				table.insert(out, i)
			end
		end
	end
	return out
end

-- Cut them. Returns the bonus for three or more fruit in one stroke.
function Rules.slice(player: Player, seed: number, stroke: any, hits: { number }): number
	local fruit, bombs = 0, 0
	for _, i in hits do
		table.insert(player.cut, i)
		if Rules.items(seed)[i].bomb then
			bombs += 1
		else
			fruit += 1
		end
	end
	local bonus = if fruit >= 3 then 1 else 0
	player.points = math.max(0, player.points + fruit + bonus - bombs * Rules.PENALTY)
	player.last = stroke.at
	table.insert(player.recent, stroke.at)
	while player.recent[1] < stroke.at - 1 do
		table.remove(player.recent, 1)
	end
	return bonus
end

function Rules.new(seed: number, _first: number, _options: Types.Options?): State
	local function player(): Player
		return { cut = {}, points = 0, last = 0, recent = {} }
	end
	return { seed = seed, over = false, players = { player(), player() } }
end

function Rules.turn(_state: State): number
	return 0
end

function Rules.validate(state: State, seat: number, action: unknown, now: number): boolean
	if state.over or type(action) ~= "table" then
		return false
	end
	local a: any = action
	local player = state.players[seat]
	if
		not Check.number(a.at, 0, Rules.duration)
		or not Check.number(a.x1, -5, Rules.W + 5)
		or not Check.number(a.x2, -5, Rules.W + 5)
		or not Check.number(a.y1, -5, Rules.H + 5)
		or not Check.number(a.y2, -5, Rules.H + 5)
	then
		return false
	end
	local dx, dy = a.x2 - a.x1, a.y2 - a.y1
	if dx * dx + dy * dy > Rules.STROKE * Rules.STROKE + 1e-6 then
		return false
	end
	if a.at < now - LATE or a.at > now + EARLY or a.at < player.last then
		return false
	end
	-- a hand cannot make strokes without end
	local lately = 0
	for _, at in player.recent do
		if at > a.at - 1 then
			lately += 1
		end
	end
	return lately < PER_SECOND and #Rules.hits(player, state.seed, a) > 0
end

function Rules.apply(state: State, seat: number, action: any, _now: number): { Types.Event }
	local player = state.players[seat]
	local hits = Rules.hits(player, state.seed, action)
	local bonus = Rules.slice(player, state.seed, action, hits)
	return { { kind = "slice", seat = seat, at = action.at, items = hits, bonus = bonus } }
end

function Rules.finish(state: State, _now: number): { Types.Event }
	state.over = true
	return { { kind = "time" } }
end

function Rules.result(state: State): Types.Result?
	if not state.over then
		return nil
	end
	local a, b = state.players[1].points, state.players[2].points
	local winner = if a > b then 1 elseif b > a then 2 else 0
	return { winner = winner, reason = if winner == 0 then "equal" else "points", score = { a, b } }
end

-- Practice keeps the most points.
function Rules.best(state: State, seat: number): number?
	local points = state.players[seat].points
	return if state.over and points > 0 then points else nil
end

function Rules.view(state: State, _seat: number): any
	local players = {}
	for seat, player in state.players do
		local copy = table.clone(player)
		copy.cut = table.clone(player.cut)
		copy.recent = table.clone(player.recent)
		players[seat] = copy
	end
	return {
		seed = state.seed,
		over = state.over,
		players = players,
		score = { state.players[1].points, state.players[2].points },
	}
end

return Rules
