--!strict
-- The daily challenge. The server picks the puzzle, runs the rules and scores
-- the one try, so the answer never leaves this side.
--
-- The day's seed is made at random by the first server to need it and kept in a
-- data store, so it is the same everywhere and cannot be worked out beforehand.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cloud = require(script.Parent.Cloud)
local Analytics = require(script.Parent.Analytics)
local Games = require(script.Parent.Games)
local Leaderboards = require(script.Parent.Leaderboards)
local Matches = require(script.Parent.Matches)
local Net = require(script.Parent.Net)
local Profiles = require(script.Parent.Profiles)
local Rooms = require(script.Parent.Rooms)
local Shared = require(ReplicatedStorage.Shared.Daily)
local Types = require(ReplicatedStorage.Shared.Types)

local COUNTDOWN = 3
local ALLOWANCE = 0.3
local STEP = 0.2
local CAP = 30 * 60

local UNAVAILABLE = "Today's challenge couldn't load. Try again soon."

type Run = {
	id: string,
	userId: number,
	day: number,
	gameId: string,
	rules: Types.Rules,
	state: any,
	startedAt: number,
	expired: number, -- the last rules.clock reading that has been finished
	seq: number,
	done: boolean,
}

local Daily = {}

local runs: { [number]: Run } = {}
local seeds: { [number]: number } = {}
local store: DataStore? = nil
local count = 0
local looping = false

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function today(): number
	return Shared.day(os.time())
end

local function pick(day: number): string?
	return Shared.pick(day, function(id)
		return Games.rules(id) ~= nil
	end)
end

-- The day's seed, or nil while the data store cannot be reached.
local function seedFor(day: number): number?
	local known = seeds[day]
	if known then
		return known
	end
	local fresh = Random.new():NextInteger(1, 2 ^ 31 - 1)
	local ok, value = Cloud.try("daily seed", function()
		if not store then
			store = DataStoreService:GetDataStore("Daily1")
		end
		return (
			(store :: DataStore):UpdateAsync(tostring(day), function(old: any)
				return if type(old) == "number" then old else fresh
			end)
		)
	end)
	if not ok or type(value) ~= "number" then
		return nil
	end
	seeds[day] = value
	return value
end

-- What the card on Home says.
local function status(userId: number): Types.DailyStatus?
	local day = today()
	local gameId = pick(day)
	local data = Profiles.data(userId)
	if not gameId or not data or not Profiles.loaded(userId) then
		return nil
	end
	local tried = data.challenge.day == day
	return {
		day = day,
		gameId = if tried and data.challenge.game ~= "" then data.challenge.game else gameId,
		played = tried,
		value = if tried and data.challenge.value >= 0 then data.challenge.value else nil,
	}
end

local function push(run: Run, events: { Types.Event })
	run.seq += 1
	local visible = {}
	for _, event in events do
		if event.only == nil or event.only == 1 then
			table.insert(visible, event)
		end
	end
	local rules = run.rules
	Net.push(run.userId, "update", {
		matchId = run.id,
		seq = run.seq,
		state = rules.view(run.state, 1),
		events = visible,
		deadline = run.startedAt + (if rules.clock then rules.clock(run.state) else rules.duration :: number),
		turn = rules.turn(run.state),
	})
end

-- Takes the run away. Its try is already spent; a score is kept only if it
-- reached its end.
local function finish(run: Run, result: Types.Result?)
	if run.done then
		return
	end
	run.done = true
	if runs[run.userId] == run then
		runs[run.userId] = nil
	end
	local log = if result then Analytics.finished else Analytics.quit
	log(run.userId, run.gameId, "daily")
	if not result then
		return
	end
	local value: number? = nil
	if run.rules.best then
		local ok, best = pcall(run.rules.best, run.state, 1)
		value = if ok then best else nil
	elseif result.score and not Shared.low(run.gameId) then
		value = result.score[1]
	end
	local seconds = math.max(0, serverNow() - run.startedAt)
	local data = Profiles.data(run.userId)
	if data and Profiles.loaded(run.userId) and data.challenge.day == run.day then
		data.challenge.value = value or -1
		data.challenge.seconds = math.floor(seconds)
		if value and data.settings.leaderboards then
			Leaderboards.dailyWrite(run.day, run.userId, Shared.key(run.gameId, value, seconds))
		end
	end
	Net.push(run.userId, "end", {
		matchId = run.id,
		result = result,
		outcome = "draw",
		xp = {
			gained = 0,
			xp = if data then data.xp else 0,
			level = Profiles.level(run.userId),
			leveledUp = false,
		},
		value = value,
	})
end

local function checkResult(run: Run)
	local result = run.rules.result(run.state)
	if result then
		finish(run, result)
	end
end

local function step(run: Run)
	local rules = run.rules
	local now = serverNow() - run.startedAt
	if now < 0 then
		return
	end
	if rules.tick then
		local events = rules.tick(run.state, now)
		if #events > 0 then
			push(run, events)
		end
		checkResult(run)
		if run.done then
			return
		end
	end
	local finisher = rules.finish
	if now >= CAP then
		finish(run, { winner = 0, reason = "time" })
	elseif finisher and rules.clock then
		while not run.done do
			local limit = rules.clock(run.state)
			if not (limit > run.expired and now >= limit + ALLOWANCE) then
				break
			end
			run.expired = limit
			push(run, finisher(run.state, limit))
			checkResult(run)
		end
	elseif finisher and now >= (rules.duration :: number) + ALLOWANCE then
		push(run, finisher(run.state, rules.duration :: number))
		checkResult(run)
		finish(run, { winner = 0, reason = "time" })
	end
end

local function loop()
	if looping then
		return
	end
	looping = true
	task.spawn(function()
		while next(runs) do
			task.wait(STEP)
			for _, run in table.clone(runs) do
				local ok, message = pcall(step, run)
				if not ok then
					warn(`[Daily] {run.gameId} failed: {message}`)
					finish(run, nil)
				end
			end
		end
		looping = false
	end)
end

local function start(player: Player): (any, string?)
	local userId = player.UserId
	if not Profiles.data(userId) or not Profiles.loaded(userId) then
		return nil, "Your progress hasn't loaded, so the challenge is closed for now."
	end
	if Matches.busy(userId) or Rooms.of(userId) then
		return nil, "Leave your game or room first"
	end
	local day = today()
	local gameId = pick(day)
	if not gameId then
		return nil, UNAVAILABLE
	end
	local seed = seedFor(day)
	if not seed then
		return nil, UNAVAILABLE
	end
	-- Looked at after the wait, so two calls cannot both get a try.
	local data = Profiles.data(userId)
	if not data or not Profiles.loaded(userId) then
		return nil, UNAVAILABLE
	end
	if data.challenge.day == day then
		return nil, "You've had today's try. A new puzzle comes tomorrow."
	end
	local rules = Games.rules(gameId) :: Types.Rules
	local state = rules.new(seed, 1, { solo = true })
	data.challenge = { day = day, game = gameId, value = -1, seconds = 0 }
	count += 1
	local run: Run = {
		id = `daily-{count}-{HttpService:GenerateGUID(false)}`,
		userId = userId,
		day = day,
		gameId = gameId,
		rules = rules,
		state = state,
		startedAt = serverNow() + COUNTDOWN,
		expired = -math.huge,
		seq = 0,
		done = false,
	}
	runs[userId] = run
	Analytics.started(userId, gameId, "daily")
	loop()
	local reply: Types.MatchStart = {
		matchId = run.id,
		gameId = gameId,
		seat = 1,
		players = {
			Profiles.info(player),
			{ userId = 0, name = "", level = 0 },
		},
		state = rules.view(state, 1),
		startedAt = run.startedAt,
		deadline = run.startedAt + (if rules.clock then rules.clock(state) else rules.duration :: number),
		turn = rules.turn(state),
	}
	return reply
end

function Daily.act(userId: number, matchId: string, action: unknown)
	local run = runs[userId]
	if not run or run.id ~= matchId then
		return
	end
	local rules = run.rules
	local now = serverNow() - run.startedAt
	if type(action) == "table" then
		local sent = action :: any
		sent.watch = nil
		if sent.typing ~= nil then
			return
		end
	end
	local limit = if rules.clock then rules.clock(run.state) else rules.duration :: number
	local valid = false
	local ran = true
	if now >= 0 and now < limit + ALLOWANCE then
		now = math.min(now, limit - 0.001)
		ran, valid = pcall(rules.validate, run.state, 1, action, now)
	end
	if not ran or not valid then
		push(run, { { kind = "resync" } })
		return
	end
	local ok, message = pcall(function()
		push(run, rules.apply(run.state, 1, action :: any, now))
		checkResult(run)
	end)
	if not ok then
		warn(`[Daily] {run.gameId} failed: {message}`)
		finish(run, nil)
	end
end

-- Left the game or the server: the try is spent and nothing is scored.
function Daily.forget(userId: number)
	local run = runs[userId]
	if run then
		finish(run, nil)
	end
end

function Daily.init()
	Net.handle("Daily", function(player)
		local found = status(player.UserId)
		if not found then
			return nil, UNAVAILABLE
		end
		return found
	end)
	Net.handle("DailyStart", start)
	Net.handle("DailyQuit", function(player, payload)
		local run = runs[player.UserId]
		if run and run.id == payload.matchId then
			finish(run, nil)
		end
		return nil
	end)
	Net.handle("DailyBoard", function(player)
		local day = today()
		local gameId = pick(day)
		if not gameId then
			return nil, UNAVAILABLE
		end
		local board = Leaderboards.dailyRead(player.UserId, day, Shared.low(gameId))
		if not board then
			return nil, "Couldn't load the leaderboard. Try again."
		end
		return board
	end)
	Net.onAct(function(player, matchId, action)
		Daily.act(player.UserId, matchId, action)
	end)
end

return Daily
