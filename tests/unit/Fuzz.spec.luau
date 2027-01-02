-- SAFE-009: every game's rules are given actions no honest client would send. A
-- check must never error, and whatever it lets through must leave the game whole:
-- no error afterwards and no "not a number" in what is sent to a player.
local t = require("./t")
local Catalog = require("../../src/shared/Catalog")
local Rng = require("../../src/shared/Rng")

local KEYS = string.split(
	"aim angle answer arrow at auto board broken cell check choice cleared col colour column cx cy dart dir draw "
		.. "dx dy early from hint hit id kind lane lat layer letter line lines lon move moves ms n open out pass passed "
		.. "path piece pit play power promo puzzle rank region rest restart roll round row ships shot skip slips slot "
		.. "solved solvedAt spec spin spot steady steps suit t to token typing undo value watch word wrong x y",
	" "
)

local NAN = 0 / 0
local WILD: { any } = {
	false,
	true,
	0,
	-1,
	1,
	2,
	3,
	5,
	8,
	9,
	64,
	81,
	100,
	0.5,
	-0.5,
	1.5,
	2 ^ 31,
	-2 ^ 31,
	2 ^ 53,
	math.huge,
	-math.huge,
	NAN,
	"",
	"a",
	"A",
	"1",
	"stand",
	"draw",
	"left",
	"up",
	string.rep("z", 256),
	"\0\255",
}

local function junk(rng: any, depth: number): any
	local roll = rng:int(1, 10)
	if depth < 3 and roll <= 2 then
		local out = {}
		local count = rng:int(0, 6)
		if rng:int(1, 2) == 1 then
			for i = 1, count do
				out[i] = junk(rng, depth + 1)
			end
		else
			for _ = 1, count do
				out[KEYS[rng:int(1, #KEYS)]] = junk(rng, depth + 1)
			end
		end
		return out
	end
	return WILD[rng:int(1, #WILD)]
end

local function action(rng: any, state: any): any
	if rng:int(1, 20) == 1 then
		return junk(rng, 0)
	end
	local out = {}
	for _ = 1, rng:int(1, 5) do
		out[KEYS[rng:int(1, #KEYS)]] = junk(rng, 1)
	end
	-- Games that number their turns look at this first, so often get it right.
	if type(state.n) == "number" and rng:int(1, 2) == 1 then
		out.n = state.n
	end
	return out
end

local function hasNan(value: any, seen: { [any]: boolean }): boolean
	if type(value) == "number" then
		return value ~= value
	elseif type(value) == "table" and not seen[value] then
		seen[value] = true
		for key, child in value do
			if hasNan(key, seen) or hasNan(child, seen) then
				return true
			end
		end
	end
	return false
end

-- An honest move with one thing in it changed: the checks behind the first ones.
local function spoil(rng: any, value: any): any
	if type(value) ~= "table" or next(value) == nil or rng:int(1, 6) == 1 then
		return junk(rng, 1)
	end
	local copy, keys = {}, {}
	for key, child in value do
		copy[key] = child
		table.insert(keys, key)
	end
	local key = keys[rng:int(1, #keys)]
	copy[key] = spoil(rng, copy[key])
	return copy
end

local function fuzz(id: string, rules: any, cpu: any, options: any, turns: number)
	local rng = Rng.new(#id * 7919 + string.byte(id))
	local state = rules.new(11, 1, options)
	local now = 0
	for i = 1, turns do
		now += rng:int(0, 20) / 100
		local seat = if options and options.solo then 1 else rng:int(1, 2)
		local sent = action(rng, state)
		local honest: any = nil
		if cpu and rng:int(1, 2) == 1 then
			local thought, wait, move = pcall(cpu.next, state, seat, "medium", rng, now)
			if thought and move ~= nil then
				now += math.clamp(wait or 0, 0, 10)
				honest = move
				sent = spoil(rng, move)
			end
		end
		local ok, valid = pcall(rules.validate, state, seat, sent, now)
		t.ok(ok, `{id}: validate errored: {valid}`)
		if valid then
			local applied, err = pcall(rules.apply, state, seat, sent, now)
			t.ok(applied, `{id}: apply errored: {err}`)
		elseif honest and rules.validate(state, seat, honest, now) then
			-- the honest one moves the game on, to fuzz a later position
			rules.apply(state, seat, honest, now)
			valid = true
		end
		if rules.tick and i % 5 == 0 then
			local ticked, err = pcall(rules.tick, state, now)
			t.ok(ticked, `{id}: tick errored: {err}`)
		end
		if valid or i % 100 == 0 then
			for viewer = 1, 2 do
				local seen, view = pcall(rules.view, state, viewer)
				t.ok(seen, `{id}: view errored: {view}`)
				t.ok(not hasNan(view, {}), `{id}: a number that is not one reached the view`)
			end
		end
		if rules.result(state) then
			state = rules.new(11 + i, 1, options)
			now = 0
		end
	end
end

for _, info in Catalog.list do
	t.test(`{info.id} survives junk`, function()
		local rules = (require :: any)(`../../src/shared/Games/{info.id}/Rules`)
		local found, cpu = pcall(require :: any, `../../src/shared/Games/{info.id}/Cpu`)
		fuzz(info.id, rules, if found then cpu else nil, if info.solo then { solo = true } else nil, 600)
	end)
end

t.done()
