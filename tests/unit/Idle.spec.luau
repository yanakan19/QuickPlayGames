-- PLAY-041: every game ends when nobody touches it, alone or against another, and
-- the CPU plays every game it has to the end at each level.
local t = require("./t")
local Catalog = require("../../src/shared/Catalog")

-- Nobody acts: only ticks, clocks and turns running out, as the engine runs them.
local function idle(rules: any, solo: boolean): (any, number)
	local state = rules.new(5, 1, if solo then { solo = true } else nil)
	local now, turnAt, last = 0, 0, rules.turn(state)
	local misses = { 0, 0 }
	local expired = -math.huge
	while now < 3600 do
		local result = rules.result(state)
		if result then
			return result, now
		end
		now += 0.2
		if rules.tick then
			rules.tick(state, now)
		end
		if rules.result(state) then
			continue
		end
		local turn = rules.turn(state)
		if turn ~= last then
			last, turnAt = turn, now
		end
		local limit = if rules.clock then rules.clock(state) else rules.duration
		if limit then
			if now >= limit and limit > expired then
				expired = limit
				rules.finish(state, limit)
				if not rules.clock then
					return rules.result(state) or { winner = 0, reason = "time" }, now
				end
			end
		elseif turn ~= 0 and rules.turnSeconds and now - turnAt >= rules.turnSeconds then
			misses[turn] += 1
			local action = rules.timeout and rules.timeout(state, turn)
			if misses[turn] >= 2 or not action or not rules.validate(state, turn, action, now) then
				return { winner = 3 - turn, reason = "timeout" }, now
			end
			rules.apply(state, turn, action, now)
			turnAt = now
		end
	end
	error("never ended")
end

for _, info in Catalog.list do
	local rules = (require :: any)(`../../src/shared/Games/{info.id}/Rules`)
	local found, cpu = pcall(require :: any, `../../src/shared/Games/{info.id}/Cpu`)
	t.test(`{info.id} ends with nobody touching it`, function()
		idle(rules, info.solo == true)
	end)
	if found and not info.solo then
		for _, level in { "easy", "medium", "hard" } do
			t.test(`{info.id} plays to the end on {level}`, function()
				t.playout(rules, cpu, { level, level }, 3, 200000)
			end)
		end
	end
end

t.done()
