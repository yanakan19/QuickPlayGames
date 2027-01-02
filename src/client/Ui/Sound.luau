--!strict
-- Short sounds. Interface cues ship inside the Roblox client. Game effects are our own
-- files (docs/audio/sfx, made by tools/make_sfx.py): upload them, then paste each
-- asset ID into `IDS`. A blank ID plays the call's cue instead, so nothing is silent.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

export type Cue = "tap" | "place" | "good" | "bad" | "turn" | "win" | "lose"

-- stylua: ignore
export type Sfx =
	"wood" | "stone" | "plastic" | "pencil" | "cardFlip" | "cardShuffle" | "dice" | "ladder"
	| "snake" | "letterTap" | "letterReveal" | "wrong" | "billiard" | "pocket" | "puck"
	| "rail" | "clang" | "swish" | "bounce" | "whoosh" | "dartThud" | "arrowThud" | "pins"
	| "putt" | "kick" | "save" | "splash" | "cannon" | "explosion" | "crash" | "squish"
	| "brick" | "flap" | "clockStop"

-- Effect name (the file's name in docs/audio/sfx) to asset ID: "rbxassetid://123" or "123".
local IDS: { [Sfx]: string } = {
	wood = "rbxassetid://83739383078982",
	stone = "rbxassetid://127306591879446",
	plastic = "rbxassetid://106904638623026",
	pencil = "rbxassetid://113777498118968",
	cardFlip = "rbxassetid://89881024686521",
	cardShuffle = "rbxassetid://96288694818196",
	dice = "rbxassetid://127072251676382",
	ladder = "rbxassetid://137028784362578",
	snake = "rbxassetid://115742004098974",
	letterTap = "rbxassetid://96575438132369",
	letterReveal = "rbxassetid://97095175555200",
	wrong = "rbxassetid://124854527859700",
	billiard = "rbxassetid://139800516957725",
	pocket = "rbxassetid://114765622631611",
	puck = "rbxassetid://133065605174043",
	rail = "rbxassetid://98645017396234",
	clang = "rbxassetid://102747279401198",
	swish = "rbxassetid://126933561049007",
	bounce = "rbxassetid://114414602798982",
	whoosh = "rbxassetid://85554833917027",
	dartThud = "rbxassetid://95503771674128",
	arrowThud = "rbxassetid://91354235890373",
	pins = "rbxassetid://79573173674793",
	putt = "rbxassetid://98499173286474",
	kick = "rbxassetid://139760553582369",
	save = "rbxassetid://88125971862434",
	splash = "rbxassetid://106276056752100",
	cannon = "rbxassetid://111932696857990",
	explosion = "rbxassetid://119514416206995",
	crash = "rbxassetid://119269704817037",
	squish = "rbxassetid://130458557028893",
	brick = "rbxassetid://72536775328326",
	flap = "rbxassetid://96213509143433",
	clockStop = "rbxassetid://135920541040836",
}

-- Effects that should sit under, or over, the usual volume.
local USUAL = 0.5
local VOLUME: { [Sfx]: number } = {
	letterTap = 0.3,
	pencil = 0.35,
	wrong = 0.35,
	cannon = 0.65,
	explosion = 0.65,
	crash = 0.65,
}

local CUES: { [Cue]: { id: string, volume: number, speed: number } } = {
	tap = { id = "rbxasset://sounds/clickfast.wav", volume = 0.25, speed = 1 },
	place = { id = "rbxasset://sounds/snap.mp3", volume = 0.3, speed = 1.1 },
	good = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.3, speed = 1.2 },
	bad = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.25, speed = 0.6 },
	turn = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.2, speed = 0.9 },
	win = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.45, speed = 1.5 },
	lose = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, speed = 0.45 },
}

-- How much of each cue's volume the Game Sounds setting lets through.
local SCALE: { [string]: number } = { off = 0, soft = 0.4, loud = 1 }

-- Limits for phones: copies of one effect, the least time between two starts of it,
-- and how many effects may start within `WINDOW` seconds.
local VOICES, GAP, WINDOW, BURST = 3, 0.035, 0.25, 6
local VARY = 0.06 -- pitch, either way

local Sound = { level = "loud", ids = IDS }

local made: { [Cue]: Sound } = {}
local voices: { [Sfx]: { Sound } } = {}
local turn: { [Sfx]: number } = {}
local last: { [Sfx]: number } = {}
local recent: { number } = {}
local random = Random.new()

local function asset(id: string): string
	return if string.match(id, "^%d+$") then "rbxassetid://" .. id else id
end

local function voice(sfx: Sfx, n: number): Sound
	local list = voices[sfx]
	if not list then
		list = {}
		voices[sfx] = list
	end
	local sound = list[n]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = sfx
		sound.Parent = SoundService
		list[n] = sound
	end
	sound.SoundId = asset(IDS[sfx])
	return sound
end

local function effect(sfx: Sfx, scale: number, strength: number?)
	local now = os.clock()
	while recent[1] and now - recent[1] >= WINDOW do
		table.remove(recent, 1)
	end
	if #recent >= BURST or (last[sfx] and now - last[sfx] < GAP) then
		return
	end
	table.insert(recent, now)
	last[sfx] = now
	local n = (turn[sfx] or 0) % VOICES + 1
	turn[sfx] = n
	local sound = voice(sfx, n)
	local hard = math.clamp(strength or 1, 0, 1)
	sound.Volume = (VOLUME[sfx] or USUAL) * scale * (0.4 + 0.6 * hard)
	sound.PlaybackSpeed = (0.92 + 0.08 * hard) * (1 + random:NextNumber(-VARY, VARY))
	sound:Play()
end

-- `cue` is the interface sound; `sfx`, when it has been uploaded, is played instead.
-- `strength` (0 to 1) is how hard the hit was, where the game knows.
function Sound.play(cue: Cue, sfx: Sfx?, strength: number?)
	local scale = SCALE[Sound.level] or 1
	if scale == 0 then
		return
	end
	if sfx and (IDS[sfx] or "") ~= "" then
		effect(sfx, scale, strength)
		return
	end
	local sound = made[cue]
	if not sound then
		local info = CUES[cue]
		sound = Instance.new("Sound")
		sound.Name = cue
		sound.SoundId = info.id
		sound.PlaybackSpeed = info.speed
		sound.Parent = SoundService
		made[cue] = sound
	end
	sound.Volume = CUES[cue].volume * scale
	sound:Play()
end

-- Fetches what has been uploaded, once and in the background.
task.defer(function()
	local uploaded: { Instance } = {}
	for sfx, id in IDS do
		if id ~= "" then
			table.insert(uploaded, voice(sfx, 1))
		end
	end
	if #uploaded > 0 then
		ContentProvider:PreloadAsync(uploaded)
	end
end)

return Sound
