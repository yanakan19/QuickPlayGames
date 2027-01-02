--!strict
-- ONLINE-012: what gets played, for the Creator Hub's charts. Only event names,
-- game ids and modes are sent: no names, no chat, nothing typed. Roblox counts
-- them in published games only, and everything here is allowed to fail.
--
-- Roblox's limits: 100 event names, 3 custom fields of text with 8000 combinations
-- between them, and 120 + 20 a player requests a minute, which each server keeps
-- its own share of by dropping what is over.
local Players = game:GetService("Players")

export type Mode = "people" | "cpu" | "practice" | "daily"

local Analytics = {}

-- The first visit, as Roblox's onboarding funnel.
local STEPS = { "Joined", "Welcome done", "First game started", "First game finished" }

local reached: { [number]: number } = {} -- newcomers only: their last step
local allowance, filled = 20, os.clock()

local function send(userId: number, fn: (service: any, player: Player) -> ())
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return
	end
	local most = 20 + 20 * #Players:GetPlayers()
	local now = os.clock()
	allowance = math.min(most, allowance + (now - filled) * most / 60)
	filled = now
	if allowance < 1 then
		return
	end
	allowance -= 1
	task.spawn(function()
		pcall(function()
			fn(game:GetService("AnalyticsService"), player)
		end)
	end)
end

local function step(userId: number, index: number)
	local last = reached[userId]
	if last and index > last then
		reached[userId] = index
		send(userId, function(service, player)
			service:LogOnboardingFunnelStepEvent(player, index, STEPS[index])
		end)
	end
end

local function event(userId: number, name: string, first: string?, second: string?)
	send(userId, function(service, player)
		service:LogCustomEvent(player, name, 1, { CustomField01 = first, CustomField02 = second })
	end)
end

function Analytics.newcomer(userId: number)
	if not reached[userId] then
		reached[userId] = 0
		step(userId, 1)
	end
end

function Analytics.welcomed(userId: number)
	step(userId, 2)
end

function Analytics.started(userId: number, gameId: string, mode: Mode)
	event(userId, "GameStarted", gameId, mode)
	step(userId, 3)
end

function Analytics.finished(userId: number, gameId: string, mode: Mode)
	event(userId, "GameFinished", gameId, mode)
	step(userId, 4)
end

function Analytics.quit(userId: number, gameId: string, mode: Mode)
	event(userId, "GameQuit", gameId, mode)
end

function Analytics.claimed(userId: number)
	event(userId, "DailyClaimed")
end

function Analytics.shopOpened(userId: number)
	event(userId, "ShopOpened")
end

function Analytics.bought(userId: number, item: string)
	event(userId, "ShopBought", item)
end

function Analytics.forget(userId: number)
	reached[userId] = nil
end

return Analytics
