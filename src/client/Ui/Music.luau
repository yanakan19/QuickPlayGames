--!strict
-- Quiet background music: the list plays in order, then starts again.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local VOLUME: { [string]: number } = { off = 0, soft = 0.15, loud = 0.35 }
local GIVE_UP = 15 -- seconds a track may take to show its length

local Music = {
	-- "rbxassetid://..." strings. With none it is silent.
	tracks = {
		"rbxassetid://1840094142", -- Gentle Breeze (APM)
		"rbxassetid://1848354536", -- Relaxed Scene (APM)
		"rbxassetid://1842327973", -- Summer Country (APM)
		"rbxassetid://1839128813", -- Sunny Journey (APM)
	} :: { string },
	level = "off",
}

local sound: Sound? = nil

local function loads(player: Sound): boolean
	local fine = true
	local ran = pcall(function()
		ContentProvider:PreloadAsync({ player }, function(_, status)
			if status ~= Enum.AssetFetchStatus.Success then
				fine = false
			end
		end)
	end)
	return ran and fine
end

-- Returns whether the track could be played, once it is over.
local function play(player: Sound, id: string): boolean
	player.SoundId = id
	if not loads(player) then
		return false
	end
	while Music.level == "off" do
		task.wait(1)
	end
	local ended = false
	local connection = player.Ended:Connect(function()
		ended = true
	end)
	player:Play()
	local waited = 0
	while not ended do
		task.wait(1)
		if Music.level ~= "off" then
			waited += 1
			if waited >= GIVE_UP and player.TimeLength <= 0 then
				break
			end
		end
	end
	connection:Disconnect()
	player:Stop()
	return ended
end

local function run(player: Sound)
	local index, failed = 0, 0
	while true do
		index = index % #Music.tracks + 1
		if play(player, Music.tracks[index]) then
			failed = 0
		else
			failed += 1
			-- Nothing on the list works: try again later, not at once.
			task.wait(if failed % #Music.tracks == 0 then 60 else 1)
		end
	end
end

function Music.set(level: string)
	local was = Music.level
	Music.level = level
	local player = sound
	if player then
		player.Volume = VOLUME[level] or 0
		if level == "off" then
			player:Pause()
		elseif was == "off" then
			player:Resume()
		end
	elseif level ~= "off" and #Music.tracks > 0 then
		local made = Instance.new("Sound")
		made.Name = "Music"
		made.Volume = VOLUME[level] or 0
		made.Parent = SoundService
		sound = made
		task.spawn(run, made)
	end
end

return Music
