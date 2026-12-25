local env = (getgenv and getgenv()) or _G
env.OgHungerNewSpawner = nil

local success, Spawner = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/eoyoustme/Mayhem-Remake/refs/heads/main/OgHungerNewSpawner"), "OgHungerNewSpawner")()
end)

if not success or not Spawner then
	return
end

local Workspace = game:GetService("Workspace")
local ENTITY_MODEL_NAME = "monster2"
local FACE_SWAP_INTERVAL = { 0.5, 0.7 }
local WIND_SOUND_INTERVAL = { 1, 5 }
local WIND_MIN_DISTANCE = 10
local WIND_MAX_DISTANCE = 500

local speed = (env.FasterTrouble and 1750) or 1500
local isActive = false
local rng = Random.new()

local function getInnerRig()
	local entityModel = Workspace:FindFirstChild(ENTITY_MODEL_NAME)
	if not entityModel then
		entityModel = Workspace:WaitForChild(ENTITY_MODEL_NAME, 10)
	end
	if not entityModel then return nil end
	return entityModel:FindFirstChild(ENTITY_MODEL_NAME) or entityModel:FindFirstChildWhichIsA("BasePart", true)
end

local entity = Spawner:Create({
	Entity = {
		Name = ENTITY_MODEL_NAME,
		Asset = "rbxassetid://11914816436",
		HeightOffset = -3
	},
	Lights = {
		Flicker = { Enabled = true, Duration = 5 },
		Shatter = false,
		Repair = false
	},
	Earthquake = { Enabled = false },
	Spawned = {
		ChangeColorWhenSpawn = false,
		Rainbow = false,
		Color = Color3.fromRGB(255, 255, 255)
	},
	CameraShake = {
		Enabled = true,
		Range = 100,
		Values = { 3.5, 35, 0.1, 1.5 }
	},
	Movement = {
		Speed = speed,
		SpeedFast = speed,
		MoveFastNotEnter = false,
		IsMoveWhenWHere = false,
		Delay = 15,
		Reversed = true,
		EndWhenEnterLatestRoom = false,
		EndDelay = 0,
		ReboundMoving = false,
		TweenSecond = 0.4,
		ReboundMoveStyle = false,
		ReboundStyleTimes = 5,
		ReboundStyleSound = "rbxassetid://9114221327",
		ReboundStyleVolume = 5,
		ReboundStyleDelay = 2,
		IsMoveBackWardAndMore = false,
		FasterAndFaster = false,
		ChasePlayerWhenSee = false,
		SpeedWhenChase = 35,
		GlitchMove = false,
		GlitchMoveSoundId = "rbxassetid://0",
		Fakeout = {
			Enabled = false,
			RandomFakeout = false,
			EndSound = "rbxassetid://0",
			EndDelay = 2,
			SpeedMultiplier = 1
		}
	},
	Jumpscare = {
		Enabled = true,
		Image1 = "rbxassetid://12650043163",
		Image2 = "rbxassetid://15758689093",
		Sound1 = "rbxassetid://10483790459",
		Sound2 = "rbxassetid://10483837590",
		Tease = { [1] = true, Min = 2, Max = 2 },
		Flashing = { [1] = true, [2] = Color3.fromRGB(255, 255, 255) },
		Shake = true
	},
	Rebounding = {
		Enabled = true,
		Type = "Ambush",
		Min = 5,
		Max = 5,
		Delay = 0.4
	},
	Damage = {
		Enabled = true,
		KillOnMove = false,
		Range = 50,
		Amount = 125,
		Cooldown = 1,
		IgnoreHiding = false,
		JumpscareRipper = {
			Enabled = false,
			TargetPartName = "Ripe",
			AttachmentName = "ripe",
			ParticleName = "ParticleEmitter",
			ParticleTexture = "rbxassetid://12737595583",
			SoundUrl = "https://github.com/eoyoustme/back/raw/main/Kill_with_static.mp3",
			SlamSoundId = "rbxassetid://0",
			EndSoundId = "rbxassetid://4988621968",
			Images = {
				"rbxassetid://8482795900",
				"rbxassetid://236542974",
				"rbxassetid://184251462",
				"rbxassetid://236777652"
			},
			FlashDuration = 1.6
		}
	},
	Crucifixion = {
		Type = "Curious",
		Enabled = true,
		Range = 50,
		Resist = false,
		Break = true
	},
	Death = {
		Type = "Auto",
		AutoFloorByGuiding = true,
		CounterKey = "",
		Limit = 2,
		Hints = { "You Died To A-200", "Hide", "If", "You Can" },
		GuidingHints = {
			[1] = { "You died because of A-200.", "The lights will flash intensely when the entity appears.", "The entity is extremely fast—you must hide immediately." },
			[2] = { "You died because of the A-200 again.", "Keep in mind that the entity is fast and has a continuously flashing light.", "Remember that." },
		},
		CuriousHints = {
			[1] = { "Were you killed by A-200?", "Perhaps you don't know how to deal with the entity, do you?", "Take cover if you hear the wind—just keep that in mind." },
			[2] = { "We meet again...", "flashing lights and the sound of wind", "remember this" },
		},
		Cause = "A-200"
	}
})

entity:SetCallback("OnSpawned", function()
	isActive = true
	task.spawn(function()
		local innerRig = getInnerRig()
		local billboard = innerRig and innerRig:FindFirstChildWhichIsA("BillboardGui", true)
		if not billboard then return end

		local faces = {}
		for _, child in ipairs(billboard:GetChildren()) do
			if child:IsA("GuiObject") then
				table.insert(faces, child)
			end
		end
		if #faces == 0 then return end

		while isActive do
			task.wait(rng:NextNumber(FACE_SWAP_INTERVAL[1], FACE_SWAP_INTERVAL[2]))
			if not isActive then break end
			for _, face in ipairs(faces) do
				face.Visible = false
			end
			faces[rng:NextInteger(1, #faces)].Visible = true
		end
	end)
end)

entity:SetCallback("OnStartMoving", function()
	task.spawn(function()
		local innerRig = getInnerRig()
		if not innerRig then return end

		while isActive do
			task.wait(rng:NextInteger(WIND_SOUND_INTERVAL[1], WIND_SOUND_INTERVAL[2]))
			if not isActive then break end
			local windSound = innerRig:FindFirstChild("windy" .. rng:NextInteger(1, 4), true)
			if windSound and windSound:IsA("Sound") then
				windSound.RollOffMinDistance = WIND_MIN_DISTANCE
				windSound.RollOffMaxDistance = WIND_MAX_DISTANCE
				pcall(function() windSound:Play() end)
			end
		end
	end)
end)

entity:SetCallback("OnDespawning", function() isActive = false end)
entity:SetCallback("OnDespawned", function() isActive = false end)

entity:Run(true)
