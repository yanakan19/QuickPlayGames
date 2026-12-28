--!strict
local t = require("./t")
local Rng = require("../../src/shared/Rng")
local Rules = require("../../src/shared/Games/WordRescue/Rules")
local Cpu = require("../../src/shared/Games/WordRescue/Cpu")
local Words = require("../../src/shared/Games/WordRescue/Words")

local r: any = Rules

local function current(state: any, seat: number): string
	return Words[state.order[state.seats[seat].at]].word
end

local function send(state: any, seat: number, letter: string): { any }
	local action = { letter = letter, word = state.seats[seat].at }
	t.ok(r.validate(state, seat, action, 1), "refused " .. letter)
	return r.apply(state, seat, action, 1)
end

local function solve(state: any, seat: number): { any }
	local word, at, events = current(state, seat), state.seats[seat].at, {}
	for letter in string.gmatch(word, ".") do
		if state.seats[seat].at == at and not string.find(state.seats[seat].hit, letter, 1, true) then
			events = send(state, seat, letter)
		end
	end
	return events
end

local function fail(state: any, seat: number)
	local word, at = current(state, seat), state.seats[seat].at
	for letter in string.gmatch("qzxjvkwyfbghmp", ".") do
		if state.seats[seat].at == at and not string.find(word, letter, 1, true) then
			send(state, seat, letter)
		end
	end
end

t.test("words: enough, clean, no repeats, a hint each", function()
	local seen: { [string]: boolean } = {}
	for _, entry in Words do
		t.ok(string.find(entry.word, "^%l+$") and #entry.word >= 4 and #entry.word <= 9, entry.word)
		t.ok(not seen[entry.word], "twice: " .. entry.word)
		t.ok(#entry.hint > 0)
		seen[entry.word] = true
	end
	t.ok(#Words >= 300, "only " .. #Words)
end)

t.test("same words for both, others for another seed", function()
	local a, b = r.new(5, 1), r.new(6, 1)
	t.eq(current(a, 1), current(a, 2))
	t.ok(a.order[1] ~= b.order[1] or a.order[2] ~= b.order[2])
end)

t.test("hostile moves, repeats, stale words and solo seats", function()
	local state = r.new(1, 1)
	t.rejectsHostile(r, state, 1)
	for _, action in
		{
			{ letter = "ab", word = 1 },
			{ letter = "1", word = 1 },
			{ letter = "a", word = 2 },
			{ letter = "a", word = 0 / 0 },
			{ letter = "a" },
			{ letter = 1, word = 1 },
		} :: { any }
	do
		t.ok(not r.validate(state, 1, action, 1))
	end
	send(state, 1, "e")
	t.ok(not r.validate(state, 1, { letter = "E", word = 1 }, 1), "the same letter twice")
	t.ok(not r.validate(r.new(1, 1, { solo = true }), 2, { letter = "a", word = 1 }, 1))
end)

t.test("nothing hidden leaves the rules before the end", function()
	local state = r.new(3, 1)
	local word = current(state, 1)
	local view = r.view(state, 1)
	t.eq(view.pattern, string.rep("_", #word))
	t.ok(view.missed == nil)
	fail(state, 1)
	t.eq(state.seats[1].at, 2)
	t.eq(state.seats[1].slips, 6)
	t.ok(r.view(state, 1).missed == nil and r.view(state, 2).missed == nil)
	local other = r.new(3, 1)
	for _, event in send(other, 1, string.sub(current(other, 1), 1, 1)) do
		t.ok(event.kind ~= "progress" or (event.letter == nil and event.pattern == nil))
	end
	r.finish(state, 120)
	t.eq(r.view(state, 1).missed[1], word)
	t.serialisable(r.view(state, 1))
end)

t.test("solving moves on; most words, then fewest wrong, wins", function()
	local state = r.new(8, 1)
	local events = solve(state, 1)
	t.eq(state.seats[1].solved, 1)
	t.eq(state.seats[1].at, 2)
	t.eq(r.view(state, 2).score, { 1, 0 })
	t.serialisable(events)
	r.finish(state, 120)
	t.eq(r.result(state).winner, 1)
	t.eq(r.result(state).reason, "most words")
	t.eq(r.best(state, 1), 1)

	local tie = r.new(8, 1)
	fail(tie, 1)
	r.finish(tie, 120)
	t.eq(r.result(tie).winner, 2)
	t.eq(r.result(tie).reason, "fewest wrong")

	local even = r.new(8, 1)
	r.finish(even, 120)
	t.eq(r.result(even).winner, 0)
end)

-- A person: common letters first, about two seconds a tap, a second after each
-- word, and knows the word once enough of it shows.
local function person(state: any, seat: number, rng: any, mind: any): (number, any?)
	local mine = state.seats[seat]
	local word = current(state, seat)
	local tried = mine.hit .. mine.wrong
	local found = 0
	for letter in string.gmatch(word, ".") do
		if string.find(mine.hit, letter, 1, true) then
			found += 1
		end
	end
	if mind.at ~= mine.at then
		mind.at, mind.knows = mine.at, rng:range(0.3, 0.8)
	end
	local letter: string? = nil
	if found / #word >= mind.knows then
		for ch in string.gmatch(word, ".") do
			if not string.find(tried, ch, 1, true) then
				letter = ch
				break
			end
		end
	end
	if not letter then
		local next = {}
		for ch in string.gmatch("eaoirtnslcudpmhgbfywkvxzjq", ".") do
			if #next < 3 and not string.find(tried, ch, 1, true) then
				table.insert(next, ch)
			end
		end
		letter = rng:pick(next)
	end
	local wait = 1.8 * rng:range(0.6, 1.5) + (if tried == "" then 2 else 0)
	return wait, { letter = letter, word = mine.at }
end

local function rate(level: string, matches: number): (number, number, number)
	local wins, mineSum, theirSum = 0, 0, 0
	for seed = 1, matches do
		local rng = Rng.new(seed * 31)
		local state = r.new(seed, 1)
		local wake, planned, mind = { 0, 0 }, {} :: { any }, {}
		local now = 0
		while now < 120 do
			for seat = 1, 2 do
				if now >= wake[seat] then
					if planned[seat] and r.validate(state, seat, planned[seat], now) then
						r.apply(state, seat, planned[seat], now)
					end
					local wait, action
					if seat == 1 then
						wait, action = Cpu.next(state, 1, level :: any, rng, now)
					else
						wait, action = person(state, 2, rng, mind)
					end
					planned[seat], wake[seat] = action, now + wait
				end
			end
			now += 0.1
		end
		r.finish(state, now)
		local result = r.result(state)
		wins += if result.winner == 1 then 1 elseif result.winner == 0 then 0.5 else 0
		mineSum += state.seats[1].solved
		theirSum += state.seats[2].solved
	end
	return wins / matches, mineSum / matches, theirSum / matches
end

local MATCHES = 40
t.test("CPU strength against a simulated person", function()
	local last = 0
	for i, level in { "easy", "medium", "hard" } do
		local share, mine, theirs = rate(level, MATCHES)
		print(`{level}: wins {math.floor(share * 100 + 0.5)}%, words {mine} against {theirs}`)
		local want = ({ 0.25, 0.5, 0.75 })[i]
		t.ok(math.abs(share - want) < 0.18, level .. " " .. share)
		t.ok(share > last)
		last = share
	end
end)

t.test("CPU plays whole matches legally", function()
	for seed = 1, 3 do
		local result = t.playout(r, Cpu, { "hard", "easy" }, seed, nil, { rounds = 3 })
		t.ok(result.winner >= 0)
	end
	local solo = t.playout(r, Cpu, { "medium", "medium" }, 2, nil, { solo = true })
	t.eq(solo.winner, 1)
end)

t.done()
