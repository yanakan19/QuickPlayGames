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
	wood = "",
	stone = "",
	plastic = "",
	pencil = "",
	cardFlip = "",
	cardShuffle = "",
	dice = "",
	ladder = "",
	snake = "",
	letterTap = "",
	letterReveal = "",
	wrong = "",
	billiard = "",
	pocket = "",
	puck = "",
	rail = "",
	clang = "",
	swish = "",
	bounce = "",
	whoosh = "",
	dartThud = "",
	arrowThud = "",
	pins = "",
	putt = "",
	kick = "",
	save = "",
	splash = "",
	cannon = "",
	explosion = "",
	crash = "",
	squish = "",
	brick = "",
	flap = "",
	clockStop = "",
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
