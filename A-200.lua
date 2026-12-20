getgenv().OgHungerNewSpawner = nil

local success, Spawner = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/eoyoustme/Mayhem-Remake/refs/heads/main/OgHungerNewSpawner"))()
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
local env = (getgenv and getgenv()) or _G

local speed = (env.FasterTrouble and 1750) or 1500
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function IsSeekActive()
	if Workspace:FindFirstChild("SeekMoving")
		or Workspace:FindFirstChild("SeekMovingNew")
		or Workspace:FindFirstChild("SeekMovingNewClone")
		or Workspace:FindFirstChild("Seek")
		or Workspace:FindFirstChild("ScaryWall", true)
	then
		return true
	end

	local currentRooms = Workspace:FindFirstChild("CurrentRooms")
	if currentRooms then
		for _, room in ipairs(currentRooms:GetChildren()) do
			if room:FindFirstChild("SeekFolder") or room:FindFirstChild("SeekMoving") then
				return true
			end
		end
	end

	-- Tuỳ chọn: nếu bạn muốn chặn cả lúc đang vào chase phòng Seek (đổi/bỏ nếu không cần)
	local gameData = ReplicatedStorage:FindFirstChild("GameData")
	local latestRoom = gameData and gameData:FindFirstChild("LatestRoom")
	if latestRoom and (latestRoom.Value == 49 or latestRoom.Value == 50 or latestRoom.Value == 99 or latestRoom.Value == 100) then
		-- Chỉ bật nếu map của bạn coi các phòng này là Seek chase
	end

	return false
end

local isActive = false
local rng = Random.new()

local entity = Spawner:Create({
	Entity = {
		Name = ENTITY_MODEL_NAME,
		-- Lưu ý: OgHungerNewSpawner thường dùng link .rbxm hoặc rbxassetid; nếu model 11914816436 báo lỗi load Asset thì đổi sang link .rbxm tương ứng
		Asset = "rbxassetid://11914816436",
		HeightOffset = -3
	},
	Lights = {
		Flicker = {
			Enabled = true,
			Duration = 5
		},
		Shatter = false,
		Repair = false
	},
	Earthquake = {
		Enabled = false
	},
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
		Reversed = true, -- tương ứng BackwardsMovement = true
		EndWhenEnterLatestRoom = false,
		EndDelay = 0,

		ReboundMoving = false, -- tương ứng Cycles (5 lần rebound)
		TweenSecond = 0.4, -- tương ứng WaitTime = 0.4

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
		Tease = {
			[1] = true,
			Min = 2,
			Max = 2
		},
		Flashing = {
			[1] = true,
			[2] = Color3.fromRGB(255, 255, 255)
		},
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
    Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
    AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious
    CounterKey = "", -- Rỗng thì tự lấy Entity.Name để đếm riêng
    Limit = 2, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
    Hints = {"You Died To A-200", "Hide", "If", "You Can"},
    GuidingHints = {
        [1] = {"You died because of A-200.", "The lights will flash intensely when the entity appears.", "The entity is extremely fast—you must hide immediately."},
        [2] = {"You died because of the A-200 again.", "Keep in mind that the entity is fast and has a continuously flashing light.", "Remember that."},
    },
    CuriousHints = {
        [1] = {"Were you killed by A-200?", "Perhaps you don't know how to deal with the entity, do you?", "Take cover if you hear the wind—just keep that in mind."},
        [2] = {"We meet again...", "flashing lights and the sound of wind", "remember this"},
    },
    Cause = "A-200"
}
})

entity:SetCallback("OnSpawned", function()
	isActive = true
	
		task.spawn(function()
		while isActive do
			if IsSeekActive() then
				isActive = false
				pcall(function()
					local activeModel = Workspace:FindFirstChild(ENTITY_MODEL_NAME)
					if activeModel then
						activeModel:Destroy()
					end
				end)
				break
			end
			task.wait(0.25)
		end
	end)
	
	task.spawn(function()
		local entityModel = Workspace:WaitForChild(ENTITY_MODEL_NAME, 10)
		local innerRig = entityModel and entityModel:FindFirstChild(ENTITY_MODEL_NAME)
		local billboard = innerRig and innerRig:FindFirstChild("BillboardGui")
		if not billboard then
			return
		end

		local faces = billboard:GetChildren()
		if #faces == 0 then
			return
		end

		while isActive do
			local waitTime = rng:NextNumber(FACE_SWAP_INTERVAL[1], FACE_SWAP_INTERVAL[2])
			task.wait(waitTime)
			if not isActive then
				break
			end

			for _, child in ipairs(faces) do
				child.Visible = false
			end
			faces[math.random(1, #faces)].Visible = true
		end
	end)
end)

entity:SetCallback("OnStartMoving", function()
	task.spawn(function()
		local entityModel = Workspace:WaitForChild(ENTITY_MODEL_NAME, 10)
		local innerRig = entityModel and entityModel:FindFirstChild(ENTITY_MODEL_NAME)
		if not innerRig then
			return
		end

		while isActive do
			task.wait(math.random(WIND_SOUND_INTERVAL[1], WIND_SOUND_INTERVAL[2]))
			if not isActive then
				break
			end

			local windSound = innerRig:FindFirstChild("windy" .. math.random(1, 4))
			if windSound and windSound:IsA("Sound") then
				windSound.RollOffMinDistance = WIND_MIN_DISTANCE
				windSound.RollOffMaxDistance = WIND_MAX_DISTANCE
				windSound:Play()
			end
		end
	end)
end)

entity:SetCallback("OnDespawning", function()
	isActive = false
end)

entity:SetCallback("OnDespawned", function()
	isActive = false
end)
---====== Run Entity ======---
if IsSeekActive() then
	return
end

entity:Run(true)
