-- SoundController.client.lua (StarterPlayerScripts)
-- Background music and small sound effects.
--
-- Every sound is listed in the SOUNDS and MUSIC tables below, so swapping a
-- track or an effect is a one line change. An id of 0 means "no sound yet".
-- The Settings screen controls the two volume groups made here: Music and SFX.
--
-- Other client scripts play an effect with:
--   if _G.CatBloomSound then _G.CatBloomSound.Play("plant") end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Calm tracks from the free APM Music library on the Creator Store.
-- Chosen by title and description. Listen to each and swap any that do not fit.
local MUSIC = {
	"rbxassetid://1840970401",   -- Tranquil Time (a)
	"rbxassetid://1841817323",   -- Misty Moment (b)
	"rbxassetid://1842361805",   -- Twilight Blue, solo acoustic guitar
}
local MUSIC_VOLUME = 0.28
local GAP_BETWEEN_TRACKS = 6

-- Built in Roblox sounds are used where possible because they always load
local SOUNDS = {
	click = { id = "rbxasset://sounds/clickfast.wav", volume = 0.25 },
	plant = { id = "rbxassetid://9114083746", volume = 0.5 },          -- Dirt dig (Pro Sound Effects)
	water = { id = "rbxassetid://9126175714", volume = 0.45 },         -- Water trickle (Pro Sound Effects)
	harvest = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.3, pitch = 1.25 },
	reward = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, pitch = 1.6 },
	butterfly = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.3, pitch = 1.9 },
	cat = { id = 0, volume = 0.5 },                                     -- A soft meow belongs here
}

------------------------------------------------------------------------
-- Volume groups
------------------------------------------------------------------------

local function group(name)
	local existing = SoundService:FindFirstChild(name)
	if existing and existing:IsA("SoundGroup") then
		return existing
	end
	local made = Instance.new("SoundGroup")
	made.Name = name
	made.Volume = 0.8
	made.Parent = SoundService
	return made
end

local musicGroup = group("Music")
local sfxGroup = group("SFX")

-- Start at the volumes the player saved
task.spawn(function()
	local remote = Remotes:WaitForChild("GetPlayerData", 15)
	if not remote then
		return
	end
	local ok, data = pcall(function()
		return remote:InvokeServer()
	end)
	local saved = ok and type(data) == "table" and data.settings
	if type(saved) == "table" then
		if type(saved.musicVolume) == "number" then
			musicGroup.Volume = math.clamp(saved.musicVolume / 100, 0, 1)
		end
		if type(saved.sfxVolume) == "number" then
			sfxGroup.Volume = math.clamp(saved.sfxVolume / 100, 0, 1)
		end
	end
end)

------------------------------------------------------------------------
-- Effects
------------------------------------------------------------------------

local effects = {}
for name, info in pairs(SOUNDS) do
	if info.id ~= 0 and info.id ~= "" then
		local sound = Instance.new("Sound")
		sound.Name = "Sfx_" .. name
		sound.SoundId = info.id
		sound.Volume = info.volume or 0.4
		sound.PlaybackSpeed = info.pitch or 1
		sound.SoundGroup = sfxGroup
		sound.Parent = SoundService
		effects[name] = sound
	end
end

local lastPlayed = {}
local function play(name)
	local sound = effects[name]
	if not sound then
		return
	end
	-- The same effect never stacks on itself within a tenth of a second
	local now = os.clock()
	if lastPlayed[name] and now - lastPlayed[name] < 0.1 then
		return
	end
	lastPlayed[name] = now
	sound:Play()
end

_G.CatBloomSound = { Play = play }

-- A soft click for every button in the menus
local function hookButton(item)
	if item:IsA("GuiButton") then
		item.Activated:Connect(function()
			play("click")
		end)
	end
end
for _, item in ipairs(playerGui:GetDescendants()) do
	hookButton(item)
end
playerGui.DescendantAdded:Connect(hookButton)

-- Things the server tells this player about
local function onRemote(name, effect)
	local remote = Remotes:FindFirstChild(name)
	if remote and remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(function()
			play(effect)
		end)
	end
end
onRemote("ButterflySpawned", "butterfly")
onRemote("ButterflyCaught", "reward")
onRemote("CatFriendshipUpdate", "cat")
onRemote("CuratorDialogue", "reward")

------------------------------------------------------------------------
-- Music
------------------------------------------------------------------------

task.spawn(function()
	if #MUSIC == 0 then
		return
	end
	local track = Instance.new("Sound")
	track.Name = "BackgroundMusic"
	track.Volume = MUSIC_VOLUME
	track.SoundGroup = musicGroup
	track.Parent = SoundService
	local index = math.random(1, #MUSIC)
	task.wait(3)
	while true do
		track.SoundId = MUSIC[index]
		index = index % #MUSIC + 1
		-- Give the track a moment to load. A track that will not load is skipped.
		local waited = 0
		while not track.IsLoaded and waited < 12 do
			task.wait(0.5)
			waited = waited + 0.5
		end
		if track.IsLoaded and track.TimeLength > 0 then
			track:Play()
			task.wait(track.TimeLength + GAP_BETWEEN_TRACKS)
			track:Stop()
		else
			task.wait(5)
		end
	end
end)
