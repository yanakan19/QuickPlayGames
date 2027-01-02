--!strict
-- Stop the Clock: the target, a clock you see for two seconds, and a Stop button.
-- After each round both stops slide out along a line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Keys = require(script.Parent.Parent.Ui.Keys)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Maid = require(script.Parent.Parent.Ui.Maid)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Sound = require(script.Parent.Parent.Ui.Sound)
local Theme = require(script.Parent.Parent.Ui.Theme)
local Rules = require(ReplicatedStorage.Shared.Games.StopTheClock.Rules)
local Types = require(ReplicatedStorage.Shared.Types)

local View = {}

local function seconds(value: number): string
	return string.format("%.2f", value)
end

function View.mount(ctx: Types.ViewContext): Types.GameView
	local maid = Maid.new()
	local me: number = ctx.seat
	local state: any = ctx.state
	local them: string = (ctx :: any).opponent or "Them"
	local active, alive, showing = false, true, false
	local solo: boolean = state.solo == true
	local pressed: number? = nil -- what you stopped on, this round

	local root = maid:add(Kit.group({ Name = "StopTheClock", ClipsDescendants = true, Parent = ctx.parent }))
	local board = Kit.new(
		"Frame",
		{ Name = "Table", Corner = 20, Theme = { BackgroundColor3 = "well" }, Parent = root }
	)
	Kit.outline(board)
	local function centred(name: string, size: number, token: Theme.Token, parent: Instance): TextLabel
		return Kit.text("", size, {
			Name = name,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			FontFace = Theme.Title,
			Theme = { TextColor3 = token },
			Parent = parent,
		})
	end
	local round = centred("Round", 14, "quiet", board)
	local target = centred("Target", 28, "text", board)
	local dial = Kit.new("Frame", {
		Name = "Dial",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Corner = 1,
		Theme = { BackgroundColor3 = "card" },
		Parent = board,
	})
	Kit.outline(dial).Thickness = 2
	-- a stopwatch: a steel case and its button on top
	Kit.new("Frame", {
		Name = "Crown",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(20, 10),
		BackgroundColor3 = Color3.fromHex("8E9AB5"),
		Corner = 4,
		Parent = dial,
	})
	local face = centred("Time", 40, "text", dial)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(1, 0.5)
	local note = centred("Status", 16, "text", board)

	local line = Kit.group({ Name = "Line", Visible = false, Parent = board })
	Kit.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 6),
		Corner = 1,
		Theme = { BackgroundColor3 = "line" },
		Parent = line,
	})
	local flag = Kit.new("Frame", {
		Name = "Flag",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(4, 46),
		Theme = { BackgroundColor3 = "text" },
		Parent = line,
	})
	local function marker(name: string, token: Theme.Token, up: boolean): (Frame, TextLabel)
		local dot = Kit.new("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(20, 20),
			Corner = 1,
			ZIndex = 2,
			Theme = { BackgroundColor3 = token },
			Parent = line,
		})
		local label = centred(name .. "Time", 14, token, line)
		label.Size = UDim2.fromOffset(150, 18)
		label.AnchorPoint = Vector2.new(0.5, if up then 1 else 0)
		return dot, label
	end
	local myDot, myLabel = marker("Mine", "you", true)
	local theirDot, theirLabel = marker("Theirs", "opp", false)
	theirDot.Visible, theirLabel.Visible = not solo, not solo

	local stop: () -> ()
	local button = Kit.button("Stop", "main", function()
		stop()
	end, { Name = "Stop", Parent = root })

	local function runStart(): number
		return if state.phase == "ready" then state.phaseAt + Rules.READY else state.phaseAt
	end
	local function open(): boolean
		return active
			and pressed == nil
			and state.mine < 0
			and state.phase ~= "reveal"
			and not state.done
			and not showing
			and ctx.now() >= runStart()
	end

	local function words()
		round.Text = "Round " .. state.round .. " of " .. state.total
		target.Text = "Stop at " .. seconds(state.target)
	end

	function stop()
		if not open() then
			return
		end
		local at = math.round((ctx.now() - runStart()) * 100) / 100
		pressed = at
		face.Text = "Stopped"
		note.Text = if solo then "" else "Waiting for " .. them
		Sound.play("tap", "clockStop")
		Motion.pop(dial, 0.92)
		ctx.act({ round = state.round, at = at })
	end

	-- The clock itself, every frame.
	maid:add(RunService.Heartbeat:Connect(function()
		local can = open()
		button.Active = can
		button.BackgroundTransparency = if can then 0 else 0.7
		button.TextTransparency = if can then 0 else 0.5
		if state.phase == "reveal" or showing or state.done then
			return
		end
		local elapsed = ctx.now() - runStart()
		if pressed or state.mine >= 0 then
			face.Text, face.TextTransparency = "Stopped", 0
		elseif elapsed < 0 then
			face.Text, face.TextTransparency = "0.00", 0.5
			note.Text = "Get ready"
		elseif elapsed < Rules.SHOWN then
			face.Text = seconds(elapsed)
			-- fades over the last half second
			face.TextTransparency = math.clamp((elapsed - Rules.SHOWN + 0.5) * 2, 0, 0.9)
			note.Text = "Watch the clock"
		else
			face.Text, face.TextTransparency = "? ? ?", 0
			note.Text = "Count it in your head"
		end
	end))

	local function place(dot: Frame, label: TextLabel, x: number, up: boolean)
		dot.Position = UDim2.fromScale(x, 0.5)
		label.Position = UDim2.new(math.clamp(x, 0.2, 0.8), 0, 0.5, if up then -28 else 28)
	end

	local function reveal()
		showing = true
		line.Visible = true
		dial.Visible = false
		local mine: number, theirs: number = state.mine, state.theirs
		local far = math.max(state.target * 1.25, mine, theirs, state.target + 1)
		flag.Position = UDim2.fromScale(state.target / far, 0.5)
		local function text(name: string, value: number): string
			if value < 0 then
				return name .. ": no stop"
			end
			return name .. " " .. seconds(value) .. " (" .. seconds(math.abs(value - state.target)) .. " off)"
		end
		place(myDot, myLabel, 0, true)
		place(theirDot, theirLabel, 0, false)
		note.Text = if solo then "And your stop is..." else "And the stops are..."
		local length = if Motion.reduced() then 0.05 else 1.2
		local elapsed = 0
		while elapsed < length and alive do
			elapsed += task.wait()
			local t = math.min(1, elapsed / length)
			local at = far * (1 - (1 - t) ^ 2)
			local a, b = math.min(at, math.max(0, mine)), math.min(at, math.max(0, theirs))
			place(myDot, myLabel, a / far, true)
			place(theirDot, theirLabel, b / far, false)
			myLabel.Text = "You " .. seconds(a)
			theirLabel.Text = them .. " " .. seconds(b)
		end
		myLabel.Text = text("You", mine)
		theirLabel.Text = text(them, theirs)
		if solo then
			local off = math.round(math.abs(mine - state.target) * 100)
			local points = if mine >= 0 then math.max(0, 100 - off) else 0
			note.Text = `+{points} {if points == 1 then "point" else "points"}`
			Sound.play(if points > 0 then "good" else "bad")
		elseif state.winner == 0 then
			note.Text = "A tie: no point"
		else
			note.Text = if state.winner == me then "You win the round" else them .. " wins the round"
			Sound.play(if state.winner == me then "good" else "bad")
			Motion.pulse(if state.winner == me then myDot else theirDot, 2, 1.5)
		end
		Motion.wait(0.3)
	end

	local function layout()
		local size = root.AbsoluteSize
		if size.X <= 0 then
			return
		end
		local width = math.floor(math.min(size.X - 6, 460))
		local height = math.floor(math.min(size.Y - 6 - 68, 440))
		local top = math.max(3, (size.Y - height - 68) // 2)
		board.Position = UDim2.fromOffset((size.X - width) // 2, top)
		board.Size = UDim2.fromOffset(width, height)
		round.Position = UDim2.fromOffset(0, 8)
		round.Size = UDim2.new(1, 0, 0, 18)
		target.Position = UDim2.fromOffset(0, 30)
		target.Size = UDim2.new(1, 0, 0, 36)
		local d = math.min(height - 122, width - 40, 220)
		dial.Position = UDim2.fromOffset(width // 2, 72 + (height - 112) // 2)
		dial.Size = UDim2.fromOffset(d, d)
		line.Position = UDim2.fromOffset(24, 72 + (height - 112) // 2 - 55)
		line.Size = UDim2.fromOffset(width - 48, 110)
		note.Position = UDim2.fromOffset(0, height - 32)
		note.Size = UDim2.new(1, 0, 0, 24)
		button.Position = UDim2.fromOffset((size.X - width) // 2, top + height + 12)
		button.Size = UDim2.fromOffset(width, 56)
	end
	maid:add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	words()

	Keys.bind(maid, { Enum.KeyCode.Space, Enum.KeyCode.Return }, function()
		stop()
	end)

	return {
		update = function(newState: any, events: { Types.Event })
			local before = state
			state = newState
			for _, event in events do
				if event.kind == "resync" then
					pressed = nil
				end
			end
			if state.round ~= before.round then
				pressed, showing = nil, false
				line.Visible, dial.Visible = false, true
				words()
				Motion.pop(target, 0.7)
				Motion.pop(dial, 0.8)
			elseif state.phase == "reveal" and before.phase ~= "reveal" then
				reveal()
			end
		end,
		setTurn = function(value: boolean)
			active = value
		end,
		destroy = function()
			alive = false
			maid:clean()
		end,
	}
end

return View
