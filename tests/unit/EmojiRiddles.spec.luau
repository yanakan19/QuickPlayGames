local Cpu = require("../../src/shared/Games/EmojiRiddles/Cpu")
local Rules = require("../../src/shared/Games/EmojiRiddles/Rules")
local t = require("./t")

local function pick(s, seat, right, now)
	local round = s.rounds[s.round]
	local choice = if right then round.answer else round.answer % 4 + 1
	local action = { round = s.round, choice = choice }
	t.ok(Rules.validate(s, seat, action, now), "refused")
	return Rules.apply(s, seat, action, now)
end

-- Emojis every device draws in colour: old ones that need no variation selector.
local SHOWN = {
	{ 0x1F300, 0x1F64F },
	{ 0x1F680, 0x1F6C5 },
	{ 0x1F6D0, 0x1F6D2 },
	{ 0x1F6EB, 0x1F6EC },
	{ 0x1F0CF, 0x1F0CF },
	{ 0x1F910, 0x1F927 },
	{ 0x1F950, 0x1F95E },
	{ 0x1F980, 0x1F991 },
	{ 0x1F9C0, 0x1F9C0 },
}
-- Inside those ranges, the ones that show as plain text on their own.
local PLAIN = {
	{ 0x1F321, 0x1F32C },
	{ 0x1F336, 0x1F336 },
	{ 0x1F37D, 0x1F37D },
	{ 0x1F394, 0x1F39F },
	{ 0x1F3CB, 0x1F3CE },
	{ 0x1F3D4, 0x1F3DF },
	{ 0x1F3F1, 0x1F3F7 },
	{ 0x1F43F, 0x1F43F },
	{ 0x1F441, 0x1F441 },
	{ 0x1F4FD, 0x1F4FE },
	{ 0x1F53E, 0x1F54A },
	{ 0x1F54F, 0x1F54F },
	{ 0x1F568, 0x1F579 },
	{ 0x1F57B, 0x1F594 },
	{ 0x1F597, 0x1F5A3 },
	{ 0x1F5A5, 0x1F5FA },
}
local BMP =
	"⌚⌛⏰⏳☔☕♿⚓⚡⚪⚫⚽⚾⛄⛅⛔⛪⛲⛳⛵⛺⛽✅✊✋✨❌❓❗➕➖➗⬛⬜⭐⭕"
local plainBmp = {}
for _, code in utf8.codes(BMP) do
	plainBmp[code] = true
end

local function within(ranges, code)
	for _, range in ranges do
		if code >= range[1] and code <= range[2] then
			return true
		end
	end
	return false
end

t.test("at least 200 sound riddles", function()
	local answers, pictures, count = {}, {}, 0
	for difficulty = 1, 3 do
		for _, riddle in Rules.riddles[difficulty] do
			count += 1
			local length = 0
			for _, code in utf8.codes(riddle.emojis) do
				length += 1
				t.ok(plainBmp[code] or (within(SHOWN, code) and not within(PLAIN, code)), riddle.answer)
			end
			t.ok(length >= 2 and length <= 5, "emojis " .. riddle.answer)
			t.ok(not answers[riddle.answer], "answered twice " .. riddle.answer)
			t.ok(not pictures[riddle.emojis], "drawn twice " .. riddle.answer)
			answers[riddle.answer], pictures[riddle.emojis] = true, true
			local seen = {}
			for _, choice in { riddle.answer, riddle.wrong[1], riddle.wrong[2], riddle.wrong[3] } do
				t.ok(
					choice and #choice > 0 and #choice <= 26 and not seen[string.lower(choice)],
					riddle.answer
				)
				seen[string.lower(choice)] = true
				for word in string.gmatch(choice, "%S+") do
					t.ok(#word <= 13, word)
				end
			end
		end
	end
	t.ok(count >= 200, "count " .. count)
end)

t.test("easy first, no repeats, shuffled, twelve seconds each", function()
	local tier = {}
	for difficulty = 1, 3 do
		for _, riddle in Rules.riddles[difficulty] do
			tier[riddle.emojis] = { difficulty, riddle }
		end
	end
	local places = { 0, 0, 0, 0 }
	for seed = 1, 600 do
		local options = { rounds = ({ 5, 10, 15 })[seed % 3 + 1] }
		local s = Rules.new(seed, 1, options)
		t.eq(#s.rounds, options.rounds)
		local seen, last = {}, 1
		for _, round in s.rounds do
			t.ok(not seen[round.id], "asked twice")
			seen[round.id] = true
			local difficulty, riddle = tier[round.id][1], tier[round.id][2]
			t.eq(round.choices[round.answer], riddle.answer)
			t.ok(difficulty >= last, "easier question later")
			last = difficulty
			places[round.answer] += 1
		end
	end
	for _, n in places do
		t.ok(n > 1200, "not shuffled " .. n)
	end
	local s = Rules.new(1, 1)
	t.ok(Rules.validate(s, 1, { round = 1, choice = 1 }, 11.9), "twelve seconds")
	t.eq(#Rules.tick(s, 11.9), 0)
	t.eq(#Rules.tick(s, 12.4), 1)
end)

t.test("no answer and no coming riddle is sent before the reveal", function()
	local s = Rules.new(4, 1)
	local round = s.rounds[1]
	pick(s, 2, true, 1)
	local view = Rules.view(s, 1)
	t.eq(view.reveal, nil)
	t.eq(view.answer, nil)
	t.eq(view.rounds, 10)
	t.eq(view.emojis, round.id)
	t.eq(view.score, { 0, 0 })
	t.eq(view.choices, round.choices)
	t.eq(view.opponentPicked, true)
	t.serialisable(view)
	pick(s, 1, false, 2)
	t.eq(Rules.view(s, 1).reveal.answer, round.answer)
end)

t.test("rejects hostile and stale input", function()
	local s = Rules.new(2, 1)
	t.rejectsHostile(Rules, s, 1)
	for _, bad in { 0, 5, 1.5, 0 / 0, math.huge, "1" } do
		t.ok(not Rules.validate(s, 1, { round = 1, choice = bad }, 1), "accepted " .. tostring(bad))
	end
	t.ok(not Rules.validate(s, 1, { round = 2, choice = 1 }, 1), "future round")
	t.ok(not Rules.validate(s, 1, { round = 1, choice = 1 }, 13), "too late")
end)

t.test("practice keeps a best", function()
	local s = Rules.new(4, 1, { solo = true })
	local now = 0
	for _ = 1, 10 do
		now += 0.3
		pick(s, 1, true, now)
		now += 1.6
		Rules.tick(s, now)
	end
	t.eq(Rules.result(s).winner, 1)
	t.eq(Rules.best(s, 1), s.score[1])
end)

t.test("CPU wins about a quarter, a half and three quarters", function()
	-- A sensible person: nearly all the easy ones, fewer of the hard; 2.5 to 6 s.
	local person = {}
	function person.next(state, seat, rng, now)
		if state.done or state.phase ~= "ask" or state.picks[seat] ~= 0 then
			return 0.2, nil
		end
		local round = state.rounds[state.round]
		local accuracy = (if state.round <= 4 then 0.96 elseif state.round <= 7 then 0.86 else 0.72)
		local choice = if rng:chance(accuracy) then round.answer else round.answer % 4 + 1
		local wait = rng:range(2.5, 6) - (now - state.phaseAt)
		return math.max(0.1, wait), { round = state.round, choice = choice }
	end
	local rates = {}
	for _, level in { "easy", "medium", "hard" } do
		local both = {
			next = function(state, seat, who, rng, now)
				if who == "person" then
					return person.next(state, seat, rng, now)
				end
				return Cpu.next(state, seat, who, rng, now)
			end,
		}
		local wins = 0
		for seed = 1, 1000 do
			local result = t.playout(Rules, both, { level, "person" }, seed)
			wins += if result.winner == 1 then 1 elseif result.winner == 0 then 0.5 else 0
		end
		rates[level] = wins / 1000
		print(`    CPU {level}: {math.floor(rates[level] * 100 + 0.5)}%`)
	end
	t.ok(rates.easy > 0.17 and rates.easy < 0.33, "easy " .. rates.easy)
	t.ok(rates.medium > 0.4 and rates.medium < 0.6, "medium " .. rates.medium)
	t.ok(rates.hard > 0.67 and rates.hard < 0.83, "hard " .. rates.hard)
end)

t.done()
