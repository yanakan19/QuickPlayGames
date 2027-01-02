local Cpu = require("../../src/shared/Games/MysteryAnimal/Cpu")
local Rules = require("../../src/shared/Games/MysteryAnimal/Rules")
local t = require("./t")

local function pick(s, seat, right, now)
	local round = s.rounds[s.round]
	local choice = if right then round.answer else round.answer % 8 + 1
	while not right and table.find(s.wrong[seat], choice) do
		choice = choice % 8 + 1
	end
	local action = { round = s.round, choice = choice }
	t.ok(Rules.validate(s, seat, action, now), "refused")
	return Rules.apply(s, seat, action, now)
end

t.test("at least 100 sound animals", function()
	local names, count = {}, 0
	for _, animal in Rules.animals do
		count += 1
		t.ok(not names[animal.name] and #animal.name <= 14, animal.name)
		names[animal.name] = true
		t.eq(#animal.clues, 5)
		local low = string.lower(animal.name)
		for _, clue in animal.clues do
			t.ok(#clue <= 37, `{#clue} long: {clue}`)
			local said = " " .. string.lower(clue) .. " "
			t.ok(not string.find(said, "%A" .. low .. "s?%A"), `{animal.name} is named: {clue}`)
		end
	end
	t.ok(count >= 100, "count " .. count)
end)

t.test("easy first, no repeats, eight different names", function()
	for seed = 1, 600 do
		local total = ({ 5, 10, 15 })[seed % 3 + 1]
		local s = Rules.new(seed, 1, { rounds = total })
		t.eq(#s.rounds, total)
		local seen, last = {}, 1
		for _, round in s.rounds do
			local name = round.choices[round.answer]
			local animal = Rules.byName[name]
			t.eq(animal.clues, round.clues)
			t.ok(not seen[name] and animal.difficulty >= last, name)
			seen[name], last = true, animal.difficulty
			local names = {}
			for _, choice in round.choices do
				t.ok(not names[choice] and Rules.byName[choice].group == animal.group, choice)
				names[choice] = true
			end
			t.eq(#round.choices, 8)
		end
	end
end)

t.test("clues come one at a time and no sooner", function()
	local s = Rules.new(3, 1)
	for clue = 2, 5 do
		t.eq(#Rules.view(s, 1).clues, clue - 1)
		t.eq(#Rules.tick(s, (clue - 1) * 4 - 0.1), 0)
		t.eq(#Rules.tick(s, (clue - 1) * 4), 1)
		t.eq(s.clue, clue)
	end
	t.eq(#Rules.tick(s, 23), 0)
	t.eq(Rules.tick(s, 23.4)[1].kind, "reveal")
end)

t.test("a wrong name locks until the next clue; earlier scores more", function()
	local s = Rules.new(3, 1)
	local first = pick(s, 1, false, 1)
	t.eq(first[1].only, 1)
	local answer = s.rounds[1].answer
	t.ok(not Rules.validate(s, 1, { round = 1, choice = answer }, 2), "locked")
	Rules.tick(s, 4)
	t.ok(not Rules.validate(s, 1, { round = 1, choice = s.wrong[1][1] }, 5), "ruled out")
	pick(s, 2, true, 5)
	t.eq(s.score, { 0, 0 })
	local events = pick(s, 1, false, 6)
	t.eq(#events, 1)
	Rules.tick(s, 8)
	events = pick(s, 1, true, 9)
	t.eq(events[#events].kind, "reveal")
	t.eq(s.score, { 60, 80 })
end)

t.test("neither the answer, the clues to come nor the other's pick is sent", function()
	local s = Rules.new(4, 1)
	pick(s, 2, false, 1)
	local view = Rules.view(s, 1)
	t.eq(view.reveal, nil)
	t.eq(view.answer, nil)
	t.eq(#view.clues, 1)
	t.eq(view.wrong, {})
	t.eq(view.opponentSolved, false)
	t.serialisable(view)
	Rules.tick(s, 4)
	pick(s, 2, true, 5)
	view = Rules.view(s, 1)
	t.eq(view.opponentSolved, true)
	t.eq(view.reveal, nil)
	t.eq(view.score, { 0, 0 })
	pick(s, 1, true, 6)
	t.eq(#Rules.view(s, 1).clues, 5)
	t.eq(Rules.view(s, 1).reveal.answer, s.rounds[1].answer)
end)

t.test("rejects hostile and stale input", function()
	local s = Rules.new(2, 1)
	t.rejectsHostile(Rules, s, 1)
	for _, bad in { 0, 9, 1.5, 0 / 0, math.huge, "1" } do
		t.ok(not Rules.validate(s, 1, { round = 1, choice = bad }, 1), "accepted " .. tostring(bad))
	end
	t.ok(not Rules.validate(s, 1, { round = 2, choice = 1 }, 1), "future round")
	t.ok(not Rules.validate(s, 1, { round = 1, choice = 1 }, 24), "too late")
end)

t.test("practice ends a round alone and keeps a best", function()
	local s = Rules.new(4, 1, { solo = true })
	local now = 0
	for _ = 1, 10 do
		now += 0.3
		pick(s, 1, true, now)
		now += 3.1
		Rules.tick(s, now)
	end
	t.eq(Rules.result(s).winner, 1)
	t.eq(Rules.best(s, 1), 1000)
end)

t.test("CPU wins about a quarter, a half and three quarters", function()
	-- A sensible person: knows it by a clue that varies, needs a moment to find the
	-- name, and now and then jumps early at a wrong one.
	local BY = { 0.03, 0.14, 0.4, 0.73, 0.95 }
	local function person(state, seat, rng, now)
		if state.done or state.phase ~= "ask" or state.solved[seat] ~= 0 or state.locked[seat] >= 5 then
			return 0.2, nil
		end
		local roll, clue = rng:float(), 1
		while clue <= 5 and roll >= BY[clue] do
			clue += 1
		end
		local answer = state.rounds[state.round].answer
		local choice = if clue <= 5 then answer else answer % 8 + 1
		if table.find(state.wrong[seat], choice) then
			choice = answer
		end
		local wait = (math.min(clue, 5) - 1) * 4 + rng:range(1.5, 3.5) - (now - state.phaseAt)
		return math.max(0.3, wait), { round = state.round, choice = choice }
	end
	local both = {
		next = function(state, seat, who, rng, now)
			if who == "person" then
				return person(state, seat, rng, now)
			end
			return Cpu.next(state, seat, who, rng, now)
		end,
	}
	local target = { easy = 0.25, medium = 0.5, hard = 0.75 }
	for _, level in { "easy", "medium", "hard" } do
		local wins = 0
		for seed = 1, 200 do
			local result = t.playout(Rules, both, { level, "person" }, seed)
			wins += if result.winner == 1 then 1 elseif result.winner == 0 then 0.5 else 0
		end
		print(`    CPU {level}: {wins / 2}%`)
		t.ok(math.abs(wins / 200 - target[level]) < 0.1, level .. " " .. wins / 200)
	end
end)

t.done()
