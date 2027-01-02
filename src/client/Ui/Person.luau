--!strict
-- A jointed cartoon person made of flat frames: each bone is a rounded bar laid
-- between two joints, so limbs bend at the knee and elbow. A pose is a set of
-- angles, and poses blend into one another. Used by the games with people in.
--
-- Angles are in degrees from straight down, positive towards screen right: 90
-- points right, 180 up. Lengths are shares of the person's height, and every
-- point is measured from the hips.
local Kit = require(script.Parent.Kit)

local Person = {}

export type Pose = {
	lean: number, -- the trunk away from upright
	head: number, -- the head, on top of the lean
	turn: number, -- the whole body about the hips
	look: number, -- from behind only: 0 the back of the head, 1 the face
	armL: number,
	elbowL: number, -- the forearm's own angle
	armR: number,
	elbowR: number,
	legL: number,
	kneeL: number, -- the shin's own angle
	legR: number,
	kneeR: number,
	squash: number, -- 0 to 1: the legs foreshortened, as when knees come forward
}

local STAND: Pose = {
	lean = 0,
	head = 0,
	turn = 0,
	look = 0,
	armL = -12,
	elbowL = -6,
	armR = 12,
	elbowR = 6,
	legL = -5,
	kneeL = -3,
	legR = 5,
	kneeR = 3,
	squash = 0,
}

function Person.pose(changes: { [string]: number }?): Pose
	local pose = table.clone(STAND) :: any
	for key, value in changes or {} do
		pose[key] = value
	end
	return pose
end

function Person.blend(a: Pose, b: Pose, t: number): Pose
	local from, to, out = a :: any, b :: any, {} :: any
	for key in STAND :: any do
		out[key] = from[key] + (to[key] - from[key]) * t
	end
	return out
end

export type Joints = {
	hips: Vector2,
	chest: Vector2,
	neck: Vector2,
	head: Vector2,
	shoulderL: Vector2,
	shoulderR: Vector2,
	elbowL: Vector2,
	elbowR: Vector2,
	handL: Vector2,
	handR: Vector2,
	hipL: Vector2,
	hipR: Vector2,
	kneeL: Vector2,
	kneeR: Vector2,
	footL: Vector2,
	footR: Vector2,
}

local function along(degrees: number, length: number): Vector2
	local a = math.rad(degrees)
	return Vector2.new(math.sin(a) * length, math.cos(a) * length)
end

-- Where the joints are for a person `height` tall, from the hips.
function Person.joints(pose: Pose, height: number): Joints
	local turn = pose.turn
	local up = 180 - pose.lean
	local function go(from: Vector2, degrees: number, length: number): Vector2
		return from + along(degrees - turn, length * height)
	end
	local hips = Vector2.zero
	local chest = go(hips, up, 0.27)
	local neck = go(chest, up, 0.04)
	local head = go(neck, up - pose.head, 0.075)
	local shoulderL = go(chest, up + 90, 0.11)
	local shoulderR = go(chest, up - 90, 0.11)
	local elbowL = go(shoulderL, pose.armL, 0.16)
	local elbowR = go(shoulderR, pose.armR, 0.16)
	local hipL = go(hips, -90, 0.065)
	local hipR = go(hips, 90, 0.065)
	local short = 1 - 0.45 * pose.squash
	local kneeL = go(hipL, pose.legL, 0.23 * short)
	local kneeR = go(hipR, pose.legR, 0.23 * short)
	return {
		hips = hips,
		chest = chest,
		neck = neck,
		head = head,
		shoulderL = shoulderL,
		shoulderR = shoulderR,
		elbowL = elbowL,
		elbowR = elbowR,
		handL = go(elbowL, pose.elbowL, 0.15),
		handR = go(elbowR, pose.elbowR, 0.15),
		hipL = hipL,
		hipR = hipR,
		kneeL = kneeL,
		kneeR = kneeR,
		footL = go(kneeL, pose.kneeL, 0.23),
		footR = go(kneeR, pose.kneeR, 0.23),
	}
end

export type Look = {
	shirt: Color3,
	shorts: Color3,
	socks: Color3,
	boots: Color3?,
	skin: Color3?,
	hair: Color3?,
	gloves: Color3?,
	trousers: boolean?, -- long legs in the shorts' colour
	longSleeves: boolean?,
	behind: boolean?, -- seen from the back
}

export type Rig = {
	frame: Frame,
	draw: (pose: Pose, hips: Vector2, height: number) -> (),
	dress: (shirt: Color3) -> (),
}

-- `parent` is in the same pixels as the points given to `draw`. The frame named
-- `name` follows the chest, so its middle says where the person is.
function Person.new(parent: Instance, name: string, z: number, look: Look): Rig
	local frame = Kit.group({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = z,
		Parent = parent,
	})
	local skin = look.skin or Color3.fromRGB(232, 184, 146)
	local hair = look.hair or Color3.fromRGB(70, 46, 32)
	local boots = look.boots or Color3.fromRGB(30, 30, 38)
	local shirts: { { part: Frame, shade: number } } = {}

	local function bar(layer: number, colour: Color3): Frame
		local part = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = colour,
			ZIndex = layer,
			Parent = frame,
		}) :: Frame
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = part })
		return part
	end
	local function cloth(layer: number, shade: number): Frame
		local part = bar(layer, look.shirt:Lerp(Color3.new(), shade))
		table.insert(shirts, { part = part, shade = shade })
		return part
	end

	-- back to front: legs, hips, trunk, neck, head, arms
	local thigh = { bar(1, skin), bar(1, skin) }
	local upperLeg = { bar(2, look.shorts), bar(2, look.shorts) }
	local shin = { bar(3, look.socks), bar(3, look.socks) }
	local boot = { bar(4, boots), bar(4, boots) }
	local pelvis = bar(5, look.shorts)
	local trunk = cloth(6, 0)
	local yoke = cloth(7, 0)
	local neck = bar(5, skin)
	local head = bar(8, skin)
	local cap = bar(9, hair)
	local eyes = { bar(10, boots), bar(10, boots) }
	local mouth = bar(10, Color3.fromRGB(150, 72, 62))
	local sleeve = { cloth(11, 0.14), cloth(11, 0.14) }
	local fore = { bar(12, skin), bar(12, skin) }
	if look.longSleeves then
		for i = 1, 2 do
			fore[i].BackgroundColor3 = look.shirt:Lerp(Color3.new(), 0.14)
			table.insert(shirts, { part = fore[i], shade = 0.14 })
		end
	end
	local hand = { bar(13, look.gloves or skin), bar(13, look.gloves or skin) }

	local origin = Vector2.zero
	local function lay(part: Frame, a: Vector2, b: Vector2, thick: number)
		local d = b - a
		local mid = (a + b) / 2 - origin
		part.Position = UDim2.new(0.5, math.round(mid.X), 0.5, math.round(mid.Y))
		part.Size = UDim2.fromOffset(math.round(d.Magnitude + thick), math.max(1, math.round(thick)))
		part.Rotation = if d.Magnitude < 0.5 then 0 else math.deg(math.atan2(d.Y, d.X))
	end
	local function round(part: Frame, at: Vector2, w: number, h: number?)
		local mid = at - origin
		part.Position = UDim2.new(0.5, math.round(mid.X), 0.5, math.round(mid.Y))
		part.Size = UDim2.fromOffset(math.max(1, math.round(w)), math.max(1, math.round(h or w)))
		part.Rotation = 0
	end

	local rig = {} :: Rig
	rig.frame = frame

	function rig.dress(shirt: Color3)
		for _, item in shirts do
			item.part.BackgroundColor3 = shirt:Lerp(Color3.new(), item.shade)
		end
	end

	function rig.draw(pose: Pose, at: Vector2, height: number)
		local j = Person.joints(pose, height)
		local function p(v: Vector2): Vector2
			return at + v
		end
		origin = p(j.chest)
		frame.Position = UDim2.fromOffset(math.round(origin.X), math.round(origin.Y))
		frame.Size = UDim2.fromOffset(math.round(height * 0.36), math.round(height * 0.5))
		local u = height
		for i, side in { "L", "R" } do
			local joints = j :: any
			local hip, knee, foot =
				p(joints["hip" .. side]), p(joints["knee" .. side]), p(joints["foot" .. side])
			local shoulder, elbow, palm =
				p(joints["shoulder" .. side]), p(joints["elbow" .. side]), p(joints["hand" .. side])
			lay(thigh[i], hip, knee, u * 0.075)
			lay(upperLeg[i], hip, hip:Lerp(knee, if look.trousers then 1 else 0.62), u * 0.094)
			lay(shin[i], knee, foot, u * 0.062)
			local toe = (foot - knee).Unit * u * 0.035
			lay(boot[i], foot, foot + toe, u * 0.066)
			lay(sleeve[i], shoulder, elbow, u * 0.064)
			lay(fore[i], elbow, palm, u * 0.048)
			round(hand[i], palm, u * (if look.gloves then 0.085 else 0.055))
		end
		lay(pelvis, p(j.hipL), p(j.hipR), u * 0.1)
		lay(trunk, p(j.hips:Lerp(j.chest, 0.15)), p(j.hips:Lerp(j.chest, 0.82)), u * 0.175)
		lay(yoke, p(j.shoulderL:Lerp(j.chest, 0.15)), p(j.shoulderR:Lerp(j.chest, 0.15)), u * 0.095)
		lay(neck, p(j.chest), p(j.head), u * 0.048)
		local top = p(j.head)
		round(head, top, u * 0.135, u * 0.148)
		local crown = (j.head - j.neck).Unit
		local face = if look.behind then pose.look > 0.5 else true
		if face then
			round(cap, top + crown * u * 0.052, u * 0.142, u * 0.066)
			local across = Vector2.new(-crown.Y, crown.X)
			-- a turning head brings the face round from the side
			local side = if look.behind then (1 - pose.look) * 0.07 * u else 0
			for i, way in { -1, 1 } do
				round(eyes[i], top + across * (way * u * 0.027 + side) - crown * u * 0.002, u * 0.019)
			end
			round(mouth, top - crown * u * 0.036 + across * side, u * 0.038, u * 0.014)
		else
			round(cap, top + crown * u * 0.012 + Vector2.new(pose.look * u * 0.03, 0), u * 0.142, u * 0.13)
		end
		eyes[1].Visible, eyes[2].Visible, mouth.Visible = face, face, face
	end

	return rig
end

return Person
