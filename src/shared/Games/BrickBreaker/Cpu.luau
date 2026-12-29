--!strict
-- Meets the ball where it will come down, now and then not, and the better levels
-- try a few spots on the paddle to see which sends it through the most bricks.
local Breathe = require("../../Breathe")
local Types = require("../../Types")
local Rules = require("./Rules")

local Cpu = {}

local SKILL = {
	easy = { miss = 0.34, tries = 1 },
	medium = { miss = 0.16, tries = 2 },
	hard = { miss = 0.02, tries = 4 },
}

function Cpu.next(state: Rules.State, seat: number, level: Types.Level, rng: any, now: number): (number, any?)
	local player = state.players[seat]
	local down = Rules.down(state, seat)
	if state.over or player.cleared >= 0 or down > Rules.duration then
		return 1, nil
	end
	local skill = SKILL[level]
	local flight = Rules.flight(player, state.total)
	local half = Rules.PADDLE / 2
	local reach = Rules.MOVE * math.max(0, down - player.seen)
	local function place(x: number): number
		return math.clamp(math.clamp(x, player.paddle - reach, player.paddle + reach), half, Rules.W - half)
	end
	local x
	if rng:float() < skill.miss then
		x = place(flight.x + (if flight.x > Rules.W / 2 then -1 else 1) * (half + 8))
	else
		local wall = table.clone(player.wall)
		for _, hit in flight.hits do
			wall[hit.i] = false
		end
		local after = table.clone(player)
		after.wall = wall
		local most = -1
		for _ = 1, skill.tries do
			local at = place(flight.x + rng:range(-0.9, 0.9) * half)
			local hits = 0
			if skill.tries > 1 then
				local vx = Rules.bounce(after, state.total, flight.x, at)
				hits = #Rules.fly(wall, state.total, flight.x, vx).hits
				Breathe()
			end
			if hits > most then
				most, x = hits, at
			end
		end
	end
	return math.max(0, down - now), { n = player.n, x = x }
end

return Cpu
