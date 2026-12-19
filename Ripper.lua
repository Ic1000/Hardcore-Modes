-- ========================================================
--   RIPPER BLA STANDALONE (FAST RAYCAST DURING BREAK + NO DAMAGE CONFIG + CRUCIFIX 60 + RETRO DOOR SAFE + REMAKE END SLAM)
-- ========================================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
local CurrentRooms = Workspace:WaitForChild("CurrentRooms")
local GameData = ReplicatedStorage:WaitForChild("GameData")
local LatestRoom = GameData:WaitForChild("LatestRoom")
local FloorValue = GameData:FindFirstChild("Floor")
local RemotesFolder = ReplicatedStorage:WaitForChild("RemotesFolder")
local GameStats = ReplicatedStorage:WaitForChild("GameStats")

local SPAWNER_ROOT = "https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main"
local ENTITY_ASSET_URL = "https://github.com/eoyoustme/Hardcore/blob/main/RipperMoving.rbxm?raw=true"
local RED_COLOR = Color3.fromRGB(255, 25, 25)
local BASE_SPEED = (getgenv and getgenv().FasterTrouble) and 162.5 or 130

local RipperDeathConfig = {
	Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
	AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious (bị liệt nếu Type ~= "Auto")
	CounterKey = "Ripper",
	Limit = nil, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
	Hints = {
		"You died to Ripper...",
		"Pay attention when doors slam or rooms shake...",
		"Stay out of sight and don't let it spot you!",
	},
	GuidingHints = {
		[1] = {
			"You died to Ripper...",
			"Pay attention when doors slam or rooms shake...",
			"Stay out of sight and don't let it spot you!",
		},
		[2] = {
			"Ripper caught you again.",
			"Break line of sight or hide before it reaches the door.",
			"Watch for door slams and room shakes.",
		},
	},
	CuriousHints = {
		[1] = {
			"Ripper registered you in its direct sightline.",
			"It tracks clear angles even while breaking through rooms.",
			"Break line of sight earlier next time.",
		},
		[2] = {
			"The same outcome occurred with Ripper.",
			"Check cover angles as soon as the room flashes red.",
			"Time your hiding spot before it closes in.",
		},
	},
	Cause = "Ripper",
}

local RipperDeathTypes = {
	Yellow = { "yellow", "curious" },
	Blue = { "blue", "guiding" },
}

local function GetRipperFloorName()
	local floorObj = FloorValue or GameData:FindFirstChild("Floor")
	if floorObj and floorObj:IsA("ValueBase") then
		return tostring(floorObj.Value or "")
	end
	local attrFloor = GameData:GetAttribute("Floor") or ReplicatedStorage:GetAttribute("Floor")
	return attrFloor and tostring(attrFloor) or ""
end

local function ResolveRipperDeathHints(deathCfg)
	env.RipperDeathCounts = env.RipperDeathCounts or {}

	local cfgType = string.lower(tostring((deathCfg and deathCfg.Type) or "Auto"))
	local isAutoType = (cfgType == "auto" or cfgType == "")
	local autoFloorActive = isAutoType and (deathCfg.AutoFloorByGuiding == true)

	local floorLower = string.lower(GetRipperFloorName())
	local isGuidingFloor = (floorLower == "hotel" or floorLower == "mines")

	local style = "Guiding"
	if autoFloorActive then
		style = isGuidingFloor and "Guiding" or "Curious"
	elseif table.find(RipperDeathTypes.Yellow, cfgType) then
		style = "Curious"
	elseif table.find(RipperDeathTypes.Blue, cfgType) then
		style = "Guiding"
	else
		style = "Guiding"
	end

	local counterKey = (typeof(deathCfg.CounterKey) == "string" and deathCfg.CounterKey ~= "")
		and deathCfg.CounterKey
		or "Ripper"

	local rawCount = (env.RipperDeathCounts[counterKey] or 0) + 1
	env.RipperDeathCounts[counterKey] = rawCount

	local limitNum = tonumber(deathCfg.Limit)
	local effectiveCount = rawCount
	if limitNum and limitNum > 0 then
		local wholeLimit = math.floor(limitNum)
		if wholeLimit > 0 then
			effectiveCount = ((rawCount - 1) % wholeLimit) + 1
		end
	end

	local pool = (style == "Curious")
		and (deathCfg.CuriousHints or deathCfg.Hints)
		or (deathCfg.GuidingHints or deathCfg.Hints)

	local hints = nil
	if typeof(pool) == "table" and #pool > 0 then
		if pool[effectiveCount] ~= nil then
			hints = pool[effectiveCount]
		elseif typeof(pool[1]) == "table" then
			hints = pool[math.min(effectiveCount, #pool)]
		else
			hints = pool
		end
	end

	local colour = (style == "Curious") and "Yellow" or "Blue"
	return hints, colour
end

local isRemake = (env.HardcoreRemake == true) or (_G.HardcoreRemake == true) or (env.SelectedMode == "Remake")

local DETECT_RANGE = 50
local BREAK_DETECT_RANGE = 55
local RAYCAST_INTERVAL = 0
local BREAK_RAYCAST_INTERVAL = 0

-- Bảng setting (đã xoá Damage vì raycast chạy độc lập)
local RIPPER_CONFIG = {
	Lights = {
		Flicker = { Enabled = false, Duration = 1 },
		Shatter = false,
	},
	Earthquake = {
		Enabled = true,
	},
	CameraShake = {
		Enabled = true,
		Range = 100,
		Values = { 10, 27, 0.1, 0.4 },
	},
	Crucifixion = {
		Type = "Guiding",
		Enabled = true,
		Range = 60,
		Resist = false,
		Break = true,
	},
}

if (getgenv and getgenv().RipperAchievementEarned) == nil then
	if getgenv then
		getgenv().RipperAchievementEarned = false
	else
		_G.RipperAchievementEarned = false
	end
end

local isRunning = false
local isPaused = false
local isBanished = false
local isJumpscaring = false
local blaTriggered = false
local entityModel = nil
local TriggerJumpscareSequence = nil
local TryCrucifixIfInRange = nil

-- Kiểm tra floor hiện tại có phải Retro hay không
local function IsRetroFloor()
	local floorObj = FloorValue or GameData:FindFirstChild("Floor")
	if floorObj and floorObj:IsA("ValueBase") then
		local valStr = string.lower(tostring(floorObj.Value or ""))
		if string.find(valStr, "retro", 1, true) then
			return true
		end
	end

	local attrFloor = GameData:GetAttribute("Floor") or ReplicatedStorage:GetAttribute("Floor")
	if attrFloor ~= nil and string.find(string.lower(tostring(attrFloor)), "retro", 1, true) then
		return true
	end

	return false
end

-- ========================================================
-- TIỆN ÍCH FILE, ASSET & ÂM THANH
-- ========================================================
local function GetCustomAssetSafe(fileName)
	local getter = getcustomasset or getsynasset
	if type(getter) == "function" then
		local ok, res = pcall(getter, fileName)
		if ok and res then
			return res
		end
	end
	return nil
end

local function DownloadFileSafe(url, fileName)
	if type(isfile) == "function" and isfile(fileName) then
		return true
	end
	if type(writefile) == "function" then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			local wOk = pcall(writefile, fileName, body)
			if wOk then
				return true
			end
		end
	end
	return false
end

local function LoadInstanceFromUrl(url, fileName)
	if DownloadFileSafe(url, fileName) then
		local assetId = GetCustomAssetSafe(fileName)
		if assetId and type(game.GetObjects) == "function" then
			local ok, objs = pcall(function()
				return game:GetObjects(assetId)
			end)
			if ok and type(objs) == "table" and #objs > 0 then
				return objs[1]
			end
		end
	end
	return nil
end

local function LoadModelFromUrl(url, fileName)
	if DownloadFileSafe(url, fileName) then
		local assetId = GetCustomAssetSafe(fileName)
		if assetId and type(game.GetObjects) == "function" then
			local ok, objs = pcall(function()
				return game:GetObjects(assetId)
			end)
			if ok and type(objs) == "table" and #objs > 0 then
				for _, obj in ipairs(objs) do
					if obj:IsA("Model") then
						return obj
					end
				end
				if objs[1]:IsA("BasePart") then
					local wrapper = Instance.new("Model")
					wrapper.Name = "RipperBla"
					objs[1].Parent = wrapper
					wrapper.PrimaryPart = objs[1]
					return wrapper
				end
			end
		end
	end
	return nil
end

local function GetGitSound(url, soundName)
	local filePath = soundName .. ".mp3"
	local sound = Instance.new("Sound")
	if DownloadFileSafe(url, filePath) then
		local assetId = GetCustomAssetSafe(filePath)
		if assetId then
			sound.SoundId = assetId
			return sound
		end
	end
	sound.SoundId = url
	return sound
end

local function ShakeCamera(intensity, damping, fadeIn, fadeOut)
	pcall(function()
		local cam = Workspace.CurrentCamera
		local mainGameMod = LocalPlayer:FindFirstChild("PlayerGui")
			and LocalPlayer.PlayerGui:FindFirstChild("MainUI")
			and LocalPlayer.PlayerGui.MainUI:FindFirstChild("Initiator")
			and LocalPlayer.PlayerGui.MainUI.Initiator:FindFirstChild("Main_Game")

		if mainGameMod and mainGameMod:IsA("ModuleScript") then
			local mg = require(mainGameMod)
			if mg and mg.camShaker and type(mg.camShaker.ShakeOnce) == "function" then
				mg.camShaker:ShakeOnce(intensity, damping, fadeIn, fadeOut)
				return
			end
		end

		local shakerMod = ReplicatedStorage:FindFirstChild("CameraShaker", true)
		if shakerMod and shakerMod:IsA("ModuleScript") and cam then
			local CameraShaker = require(shakerMod)
			local s = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
				cam.CFrame = cam.CFrame * cf
			end)
			s:Start()
			s:ShakeOnce(intensity, damping, fadeIn, fadeOut)
		end
	end)
end

local function ShakeExplosionPreset()
	pcall(function()
		local cam = Workspace.CurrentCamera
		local mainGameMod = LocalPlayer:FindFirstChild("PlayerGui")
			and LocalPlayer.PlayerGui:FindFirstChild("MainUI")
			and LocalPlayer.PlayerGui.MainUI:FindFirstChild("Initiator")
			and LocalPlayer.PlayerGui.MainUI.Initiator:FindFirstChild("Main_Game")

		if mainGameMod and mainGameMod:IsA("ModuleScript") then
			local mg = require(mainGameMod)
			if mg and mg.camShaker and type(mg.camShaker.Shake) == "function" then
				local shakerMod = ReplicatedStorage:FindFirstChild("CameraShaker", true)
				local cs = shakerMod and shakerMod:IsA("ModuleScript") and require(shakerMod)
				local preset = cs and cs.Presets and cs.Presets.Explosion
				if preset then
					mg.camShaker:Shake(preset)
					return
				end
			end
		end

		local shakerMod = ReplicatedStorage:FindFirstChild("CameraShaker", true)
		if shakerMod and shakerMod:IsA("ModuleScript") and cam then
			local CameraShaker = require(shakerMod)
			local s = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
				cam.CFrame = cam.CFrame * cf
			end)
			s:Start()
			if CameraShaker.Presets and CameraShaker.Presets.Explosion then
				s:Shake(CameraShaker.Presets.Explosion)
			else
				s:ShakeOnce(15, 10, 0.1, 1.5)
			end
		end
	end)
end

-- Hàm bắn raycast kiểm tra người chơi không núp và không bị che khuất
local function GetNearbyRipperRooms()
	local rooms = {}
	local centerIndex = tonumber(LatestRoom.Value) or tonumber(LocalPlayer:GetAttribute("CurrentRoom"))

	if type(centerIndex) == "number" then
		for idx = math.max(0, centerIndex - 1), centerIndex + 1 do
			local room = CurrentRooms:FindFirstChild(tostring(idx))
			if room then
				table.insert(rooms, room)
			end
		end
	else
		for _, room in ipairs(CurrentRooms:GetChildren()) do
			table.insert(rooms, room)
		end
	end

	return rooms
end

local function IsPlayerHiddenRetro(char, hrp)
	if not char then return false end
	if char:GetAttribute("Hiding") == true or LocalPlayer:GetAttribute("Hiding") == true then
		return true
	end
	if not hrp then return false end

	for _, room in ipairs(GetNearbyRipperRooms()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("Model") then
				local lower = desc.Name:lower()
				if lower:find("wardrobe") or lower:find("closet") or lower:find("locker") or lower:find("bed") then
					local ok, cf, size = pcall(desc.GetBoundingBox, desc)
					if ok and cf and size then
						local localPos = cf:PointToObjectSpace(hrp.Position)
						local pad = 1.2
						if math.abs(localPos.X) <= (size.X * 0.5 + pad)
							and math.abs(localPos.Y) <= (size.Y * 0.5 + pad)
							and math.abs(localPos.Z) <= (size.Z * 0.5 + pad)
						then
							return true
						end
					end
				end
			end
		end
	end

	return false
end

local function BuildRipperSightParams(char, model)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true

	local exclude = {}
	if char then table.insert(exclude, char) end
	if model then table.insert(exclude, model) end

	-- Không loại trừ HidingSpot để tủ/vách chắn chặn tia nhìn
	for _, room in ipairs(GetNearbyRipperRooms()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("BasePart") and desc.CanCollide == false and desc.Transparency >= 0.95 then
				table.insert(exclude, desc)
			end
		end
	end

	params.FilterDescendantsInstances = exclude
	return params
end

-- Hàm bắn raycast/spherecast đa điểm kiểm tra người chơi không núp và không bị che khuất
local function HasClearLineToPlayer(model, range)
	if isJumpscaring or isBanished or not model or not model.Parent then
		return false
	end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	local fallbackRoot = hrp or (char and (char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")))

	if not char or not hum or hum.Health <= 0 or (not fallbackRoot and not head) then
		return false
	end

	if IsPlayerHiddenRetro(char, fallbackRoot) then
		return false
	end

	local origin = model:GetPivot().Position
	local params = BuildRipperSightParams(char, model)

	local samplePoints = {}
	if fallbackRoot then
		table.insert(samplePoints, fallbackRoot.Position)
		table.insert(samplePoints, fallbackRoot.Position + (fallbackRoot.CFrame.RightVector * 0.7))
		table.insert(samplePoints, fallbackRoot.Position - (fallbackRoot.CFrame.RightVector * 0.7))
	end
	if head then
		table.insert(samplePoints, head.Position)
		table.insert(samplePoints, head.Position + Vector3.new(0, 0.45, 0))
	end

	local clearCount = 0
	for _, pt in ipairs(samplePoints) do
		local delta = pt - origin
		local dist = delta.Magnitude
		if dist > 0.01 and dist <= range then
			local dir = delta.Unit
			local hit = Workspace:Spherecast(origin, 0.75, dir * dist, params) or Workspace:Raycast(origin, dir * dist, params)
			if hit == nil then
				clearCount += 1
			end
		end
	end

	return clearCount >= 2
end

-- ========================================================
-- ACHIEVEMENT, DEATH HINT & EARTHQUAKE
-- ========================================================
local function GiveAchievement()
	if (getgenv and getgenv().RipperAchievementEarned) or _G.RipperAchievementEarned then
		return
	end
	if getgenv then
		getgenv().RipperAchievementEarned = true
	else
		_G.RipperAchievementEarned = true
	end

	task.spawn(function()
		local ok, achievementGiver = pcall(function()
			return loadstring(game:HttpGet(
				"https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"
			))()
		end)
		if ok and type(achievementGiver) == "function" then
			pcall(function()
				achievementGiver({
					Title = "Torn Apart",
					Desc = "Don't Leave Stand still..",
					Reason = "Encounter and survive Ripper.",
					Image = "rbxassetid://12231244908",
				})
			end)
		end
	end)
end

local earthquakeAsset = nil
local function TriggerEarthquake()
	if not RIPPER_CONFIG.Earthquake.Enabled then return end
	task.spawn(function()
		if not earthquakeAsset then
			earthquakeAsset = LoadInstanceFromUrl(SPAWNER_ROOT .. "/Assets/Earthquake.rbxm", "Spawner_Earthquake.rbxm")
			if earthquakeAsset then
				earthquakeAsset.Parent = SoundService
			end
		end

		ShakeCamera(4, 12, 1, 5)
		task.delay(0.5, function()
			ShakeCamera(10, 2, 3, 3)
		end)

		if earthquakeAsset and earthquakeAsset:FindFirstChild("SoundEarthquake") then
			pcall(function()
				earthquakeAsset.SoundEarthquake:Play()
			end)
		end

		local ceilingParts = CollectionService:GetTagged("PartCeiling")
		local spawnedEmitters = {}
		local particleFolder = earthquakeAsset and earthquakeAsset:FindFirstChild("Particles")

		if particleFolder then
			for _, part in ipairs(ceilingParts) do
				local count = math.clamp(part.Size.Magnitude * 0.7, 0, 150) / 10
				for _, template in ipairs(particleFolder:GetChildren()) do
					local emitter = template:Clone()
					emitter.Parent = part
					emitter:Emit(count)
					emitter.Enabled = true
					table.insert(spawnedEmitters, emitter)
				end
			end
		end

		task.wait(4)
		for _, emitter in ipairs(spawnedEmitters) do
			if emitter and emitter.Parent then
				emitter.Enabled = false
				game:GetService("Debris"):AddItem(emitter, 3)
			end
		end
	end)
end

local function FlashRoomRed(targetRoom, holdSeconds, fadeSeconds)
	if not targetRoom or not targetRoom.Parent then return end

	local holdTime = holdSeconds or 3
	local fadeTime = fadeSeconds or 0.8
	local toRedInfo = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local toNormalInfo = TweenInfo.new(fadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local savedLights = {}
	local savedNeons = {}

	for _, obj in ipairs(targetRoom:GetDescendants()) do
		if obj:IsA("Light") then
			savedLights[obj] = obj.Color
			pcall(function()
				TweenService:Create(obj, toRedInfo, { Color = RED_COLOR }):Play()
			end)
		elseif obj:IsA("BasePart") and obj.Material == Enum.Material.Neon and obj.Name ~= "Skybox" then
			savedNeons[obj] = obj.Color
			pcall(function()
				TweenService:Create(obj, toRedInfo, { Color = RED_COLOR }):Play()
			end)
		end
	end

	local origAmbient = nil
	pcall(function()
		origAmbient = targetRoom:GetAttribute("Ambient")
		if origAmbient ~= nil then
			targetRoom:SetAttribute("Ambient", RED_COLOR)
		end
	end)

	task.delay(holdTime, function()
		if not targetRoom or not targetRoom.Parent then return end

		for lightObj, origColor in pairs(savedLights) do
			if lightObj and lightObj.Parent then
				pcall(function()
					TweenService:Create(lightObj, toNormalInfo, { Color = origColor }):Play()
				end)
			end
		end

		for neonPart, origColor in pairs(savedNeons) do
			if neonPart and neonPart.Parent then
				pcall(function()
					TweenService:Create(neonPart, toNormalInfo, { Color = origColor }):Play()
				end)
			end
		end

		if origAmbient ~= nil then
			pcall(function()
				targetRoom:SetAttribute("Ambient", origAmbient)
			end)
		end
	end)
end

-- ========================================================
-- CRUCIFIXION (PHẠM VI 60, HOẠT ĐỘNG KHI CHẠY & PHÁ CỬA, CHẶN JUMPSCARE)
-- ========================================================
local repentanceAsset = nil
local function ShowCrucifixFace(model)
	if not model then return end
	for _, emitter in ipairs(model:GetDescendants()) do
		if emitter:IsA("ParticleEmitter") and emitter.Name == "Face1" then
			emitter.Texture = "rbxassetid://12737595583"
			emitter.Size = NumberSequence.new(10)
			emitter.Squash = NumberSequence.new(0)
			emitter.TimeScale = 1
			emitter.Enabled = true
			emitter:Emit(20)

			local repent = GetGitSound(
				"https://github.com/Ic1000/Misc/raw/refs/heads/main/Ripper%20Repent%20SFX.mp3",
				"Ripper_Repent_SFX"
			)
			if repent then
				repent.Volume = 7
				repent.Parent = SoundService
				repent:Play()
				repent.Ended:Connect(function()
					if repent and repent.Parent then
						repent:Destroy()
					end
				end)
			end
		end
	end
end

local function IsCrucifixTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local lowerName = tool.Name:lower()
	return lowerName:find("crucifix") ~= nil
		or lowerName:find("cruxy") ~= nil
		or tool:HasTag("Crucifix")
		or tool:HasTag("Cruxy")
end

local function HasEquippedCrucifix(char)
	local tool = char and char:FindFirstChildOfClass("Tool")
	if IsCrucifixTool(tool) then
		return true, tool
	end
	return false, nil
end

local function CrucifixEntity(model, char)
	if not model or not model.Parent or isBanished then return false end

	-- Chặn ngay mọi jumpscare đang chạy hoặc chuẩn bị chạy
	isBanished = true
	isJumpscaring = false
	isPaused = true
	model:SetAttribute("BeingBanished", true)
	model:SetAttribute("Paused", true)

	for _, s in ipairs(model:GetDescendants()) do
		if s:IsA("Sound") and not s:GetAttribute("VolumeIgnore") then
			pcall(function() s:Stop() end)
		end
	end

	if not repentanceAsset then
		repentanceAsset = LoadInstanceFromUrl(SPAWNER_ROOT .. "/Assets/Repentance.rbxm", "Spawner_Repentance.rbxm")
	end

	local entityPivot = model:GetPivot()
	if not repentanceAsset then
		pcall(function() model:Destroy() end)
		return true
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, model }

	local groundHit = Workspace:Raycast(entityPivot.Position, Vector3.new(0, -1000, 0), params)
	local anchorPos = groundHit and groundHit.Position or (entityPivot.Position - Vector3.new(0, 3, 0))

	ShowCrucifixFace(model)

	local MainGameMod = LocalPlayer:FindFirstChild("PlayerGui")
		and LocalPlayer.PlayerGui:FindFirstChild("MainUI")
		and LocalPlayer.PlayerGui.MainUI:FindFirstChild("Initiator")
		and LocalPlayer.PlayerGui.MainUI.Initiator:FindFirstChild("Main_Game")
	local MainGame = (MainGameMod and MainGameMod:IsA("ModuleScript")) and (select(2, pcall(require, MainGameMod))) or nil
	local CamShaker = MainGame and MainGame.camShaker
	local TheShake = (CamShaker and type(CamShaker.StartShake) == "function") and (select(2, pcall(function()
		return CamShaker:StartShake(5, 20, 2, Vector3.zero)
	end))) or nil

	local Repentance = repentanceAsset:Clone()
	local Crucifix = Repentance:FindFirstChild("Crucifix")
	local Handle = Crucifix and Crucifix:FindFirstChild("Handle")
	local Pentagram = Repentance:FindFirstChild("Pentagram")
	local EntityPart = Repentance:FindFirstChild("Entity")
	local Sound = Handle and Handle:FindFirstChild("Sound")

	if not (Crucifix and Handle and Pentagram and EntityPart and Sound) then
		Repentance:Destroy()
		model:Destroy()
		return true
	end

	Repentance:PivotTo(CFrame.new(anchorPos))
	if char then
		Crucifix:PivotTo(char:GetPivot())
	end
	EntityPart.CFrame = entityPivot
	Repentance.Parent = Workspace
	Sound:Play()

	local function waitUntil(t)
		repeat RunService.RenderStepped:Wait() until Sound.TimePosition >= t or not Repentance.Parent
	end

	local function fadeOut()
		for _, v in ipairs(Pentagram:GetChildren()) do
			if v.Name == "BeamFlat" then
				task.delay(v:GetAttribute("Delay") or 0, function()
					if v and v.Parent then
						TweenService:Create(
							v,
							TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
							{ Brightness = 0 }
						):Play()
					end
				end)
			elseif v.Name == "BeamChain" then
				TweenService:Create(
					v,
					TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
					{ Brightness = 0 }
				):Play()
			end
		end
	end

	local color = Color3.fromRGB(137, 207, 255)
	pcall(function()
		for _, v in ipairs(Repentance:QueryDescendants(".GiveMeColor")) do
			if v:IsA("Light") or v:IsA("BasePart") then
				v.Color = color
			elseif v:IsA("ParticleEmitter") or v:IsA("Beam") then
				v.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, color),
					ColorSequenceKeypoint.new(1, color),
				})
			end
		end
	end)

	task.spawn(function()
		while EntityPart.Parent and model.Parent do
			model:PivotTo(EntityPart.CFrame)
			RunService.RenderStepped:Wait()
		end
		if model and model.Parent then
			model:Destroy()
		end
	end)

	local circle = Pentagram:FindFirstChild("Circle")
	if circle then
		TweenService:Create(
			circle,
			TweenInfo.new(2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ CFrame = circle.CFrame - Vector3.new(0, 25, 0) }
		):Play()
		task.delay(2, function()
			if circle and circle.Parent then
				circle:Destroy()
			end
		end)
	end

	local bodyPos = Handle:FindFirstChild("BodyPosition")
	if bodyPos and char then
		bodyPos.Position = (char:GetPivot() * CFrame.new(1, 4, -6)).Position
	end

	local bodyAng = Handle:FindFirstChild("BodyAngularVelocity")
	if bodyAng then
		TweenService:Create(
			bodyAng,
			TweenInfo.new(4, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
			{ AngularVelocity = Vector3.new(0, 40, 0) }
		):Play()
	end

	task.delay(3, function()
		local shards = Handle:FindFirstChild("Shards")
		if shards then
			for _, shard in ipairs(shards:GetChildren()) do
				shard.CollisionGroup = "NoPlayer"
				shard.CanCollide = true
				local weld = shard:FindFirstChild("Weld")
				if weld then weld:Destroy() end
				shard.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end)

	TweenService:Create(
		EntityPart,
		TweenInfo.new(3, Enum.EasingStyle.Elastic, Enum.EasingDirection.In),
		{ CFrame = EntityPart.CFrame + Vector3.new(0, 2, 0) }
	):Play()

	-- Ritual ánh sáng & fade tia chùm (lấy từ file)
	task.spawn(function()
		waitUntil(2.625)
		if not Repentance.Parent then return end

		local lightBright = Pentagram:FindFirstChild("Base")
			and Pentagram.Base:FindFirstChild("LightAttach")
			and Pentagram.Base.LightAttach:FindFirstChild("LightBright")
		local handleLight = Handle:FindFirstChild("Light")

		if lightBright then
			TweenService:Create(
				lightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 5, Range = 40 }
			):Play()
		end
		if handleLight then
			TweenService:Create(
				handleLight,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 11.25, Range = 30 }
			):Play()
		end

		task.wait(1.5)
		if not Repentance.Parent then return end

		if lightBright then
			TweenService:Create(
				lightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0 }
			):Play()
		end
		if handleLight then
			TweenService:Create(
				handleLight,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0 }
			):Play()
		end

		if handleLight then
			TweenService:Create(
				handleLight,
				TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 15, Range = 40 }
			):Play()
		end

		if TheShake and type(TheShake.StartFadeOut) == "function" then
			pcall(function() TheShake:StartFadeOut(3) end)
		end
		fadeOut()

		if bodyAng then
			TweenService:Create(
				bodyAng,
				TweenInfo.new(3, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
				{ AngularVelocity = Vector3.zero }
			):Play()
		end
	end)

	waitUntil(2.5)
	if Repentance.Parent then
		TweenService:Create(
			EntityPart,
			TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ CFrame = EntityPart.CFrame - Vector3.new(0, 50, 0) }
		):Play()
	end

	for _, s in ipairs(model:GetDescendants()) do
		if s:IsA("Sound") and not s:GetAttribute("VolumeIgnore") then
			TweenService:Create(s, TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end

	waitUntil(6.75)

	local glow = Handle:FindFirstChild("Glow")
	if glow then
		TweenService:Create(glow, TweenInfo.new(1), { Size = glow.Size * 3, Transparency = 1 }):Play()
	end
	local lightBrightEnd = Pentagram:FindFirstChild("Base")
		and Pentagram.Base:FindFirstChild("LightAttach")
		and Pentagram.Base.LightAttach:FindFirstChild("LightBright")
	local handleLightEnd = Handle:FindFirstChild("Light")
	if lightBrightEnd then
		TweenService:Create(lightBrightEnd, TweenInfo.new(1), { Brightness = 0, Range = 0 }):Play()
	end
	if handleLightEnd then
		TweenService:Create(handleLightEnd, TweenInfo.new(1), { Brightness = 0, Range = 0 }):Play()
	end

	local explode = Handle:FindFirstChild("ExplodeParticle")
	if explode then
		explode:Emit(math.random(20, 30))
	end
	ShakeCamera(7.5, 7.5, 0.25, 1.5)

	task.delay(5, function()
		if Repentance and Repentance.Parent then
			Repentance:Destroy()
		end
	end)

	return true
end

TryCrucifixIfInRange = function(model)
	if not RIPPER_CONFIG.Crucifixion.Enabled then return false end
	if isBanished or not model or not model.Parent then return false end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or hum.Health <= 0 or not hrp then return false end

	local origin = model:GetPivot().Position
	local dist = (hrp.Position - origin).Magnitude
	local crucRange = RIPPER_CONFIG.Crucifixion.Range or 60

	if dist <= crucRange then
		local hasCruc, tool = HasEquippedCrucifix(char)
		if hasCruc and tool then
			pcall(function() tool:Destroy() end)
			return CrucifixEntity(model, char)
		end
	end
	return false
end

-- ========================================================
-- HỆ THỐNG LẤY NODE & DI CHUYỂN ĐỘC LẬP
-- ========================================================
local function GetSortedRooms()
	local rooms = CurrentRooms:GetChildren()
	table.sort(rooms, function(a, b)
		return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
	end)
	return rooms
end

local function GetNodesFromRoom(room)
	local nodes = {}
	if not room or not room.Parent then return nodes end

	local entrance = room:FindFirstChild("RoomEntrance") or room:WaitForChild("RoomEntrance", 2)
	if entrance and entrance:IsA("BasePart") then
		table.insert(nodes, entrance)
	end

	local nodesFolder = room:FindFirstChild("PathfindNodes") or room:FindFirstChild("Nodes")
	if nodesFolder then
		local folderChildren = nodesFolder:GetChildren()
		table.sort(folderChildren, function(a, b)
			return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0)
		end)
		for _, n in ipairs(folderChildren) do
			if n:IsA("BasePart") then
				table.insert(nodes, n)
			end
		end
	end

	local exitPart = room:FindFirstChild("RoomExit") or room:WaitForChild("RoomExit", 2)
	if exitPart and exitPart:IsA("BasePart") then
		table.insert(nodes, exitPart)
	end

	return nodes
end

local function CollectAllPathNodes()
	local allNodes = {}
	for _, room in ipairs(GetSortedRooms()) do
		for _, node in ipairs(GetNodesFromRoom(room)) do
			table.insert(allNodes, node)
		end
	end
	return allNodes
end

local function MoveModelToCFrame(model, targetCF, moveSpeed)
	if not model or not model.Parent then return end
	local done = false
	local conn
	conn = RunService.Stepped:Connect(function(_, dt)
		if not model or not model.Parent or isJumpscaring or isBanished then
			if conn then conn:Disconnect() end
			done = true
			return
		end

		if TryCrucifixIfInRange and TryCrucifixIfInRange(model) then
			if conn then conn:Disconnect() end
			done = true
			return
		end

		if isPaused or model:GetAttribute("Paused") then
			return
		end

		local currentCF = model:GetPivot()
		local delta = targetCF.Position - currentCF.Position
		local dist = delta.Magnitude

		if dist > 0.05 then
			local stepDist = math.min(dt * moveSpeed, dist)
			model:PivotTo(currentCF + delta.Unit * stepDist)
		else
			model:PivotTo(targetCF)
			if conn then conn:Disconnect() end
			done = true
		end
	end)

	repeat
		RunService.Stepped:Wait()
	until done or not model or not model.Parent or isJumpscaring or isBanished
end

-- ========================================================
-- PHÁ CỬA / ĐẬP CỬA (RunBla + BẮT NHANH KHI ĐANG PHÁ CỬA + ĂN THÁNH GIÁ + RETRO SAFE)
-- ========================================================
local function FireClientOpenDoor()
	local latestRoomModel = CurrentRooms:FindFirstChild(tostring(LatestRoom.Value))
	if latestRoomModel and latestRoomModel:FindFirstChild("Door") and latestRoomModel.Door:FindFirstChild("ClientOpen") then
		pcall(function()
			latestRoomModel.Door.ClientOpen:FireServer()
		end)
	end
end

local function TryRemakeOpenLatestDoor()
	if not isRemake then return end
	if IsRetroFloor() then return end

	local latestRoomModel = CurrentRooms:FindFirstChild(tostring(LatestRoom.Value))
	local doorModel = latestRoomModel and latestRoomModel:FindFirstChild("Door")
	if not doorModel then return end

	local clientOpen = doorModel:FindFirstChild("ClientOpen")
	if clientOpen and clientOpen:IsA("RemoteEvent") then
		FireClientOpenDoor()
	end
end

local function FadeDestroy(model)
	if not model or not model.Parent or isJumpscaring or isBanished then return end
	local info = TweenInfo.new(3, Enum.EasingStyle.Linear)

	for _, v in ipairs(model:GetDescendants()) do
		if v:IsA("Sound") then
			pcall(function()
				TweenService:Create(v, info, { PlaybackSpeed = 0 }):Play()
			end)
		elseif v:IsA("ParticleEmitter") then
			v.Enabled = false
			pcall(function()
				TweenService:Create(v, info, { Rate = 0 }):Play()
			end)
		elseif v:IsA("Beam") then
			pcall(function()
				TweenService:Create(v, info, {
					Brightness = 0,
					Transparency = NumberSequence.new(1),
				}):Play()
			end)
		elseif v:IsA("Trail") then
			pcall(function()
				TweenService:Create(v, info, {
					Transparency = NumberSequence.new(1),
				}):Play()
			end)
		elseif v:IsA("PointLight") or v:IsA("SpotLight") or v:IsA("SurfaceLight") then
			pcall(function()
				TweenService:Create(v, info, { Brightness = 0 }):Play()
			end)
		end
	end

	task.delay(3, function()
		if model and model.Parent and not isJumpscaring and not isBanished then
			model:Destroy()
		end
	end)
end

local function TweenPivot(model, target, info)
	if not model or not model.Parent or isJumpscaring or isBanished then return end
	local val = Instance.new("CFrameValue")
	val.Value = model:GetPivot()

	local conn = val:GetPropertyChangedSignal("Value"):Connect(function()
		if model.Parent and not isJumpscaring and not isBanished then
			model:PivotTo(val.Value)
		end
	end)

	local tw = TweenService:Create(val, info, { Value = target })
	tw:Play()
	tw.Completed:Wait()

	conn:Disconnect()
	val:Destroy()
end

-- Theo dõi liên tục tốc độ cao khi đang phá cửa: ưu tiên Crucifix (60 studs), sau đó mới Jumpscare
local function StartFastBreakWatcher(model, root)
	local active = true
	local watcherConn
	watcherConn = RunService.Heartbeat:Connect(function()
		if not active or isBanished or not model or not model.Parent then
			if watcherConn then watcherConn:Disconnect() end
			return
		end

		if TryCrucifixIfInRange and TryCrucifixIfInRange(model) then
			active = false
			if watcherConn then watcherConn:Disconnect() end
			return
		end

		if isJumpscaring then return end

		if HasClearLineToPlayer(model, BREAK_DETECT_RANGE) and TriggerJumpscareSequence then
			active = false
			if watcherConn then watcherConn:Disconnect() end
			TriggerJumpscareSequence(model, root)
		end
	end)

	return function()
		active = false
		if watcherConn then watcherConn:Disconnect() end
	end
end

local function RunBla(model)
	if isRemake then return end
	if not model or not model.Parent or isJumpscaring or isBanished then return end

	if TryCrucifixIfInRange and TryCrucifixIfInRange(model) then
		return
	end

	local room = CurrentRooms:FindFirstChild(tostring(LatestRoom.Value))
	if not room then return end

	local root = model:FindFirstChild("Ripe")
		or model:FindFirstChild("HumanoidRootPart")
		or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)

	local doorModel = room:FindFirstChild("Door")
	if not root or not doorModel then return end

	local stopBreakWatcher = StartFastBreakWatcher(model, root)

	local hasKey = false
	for _, v in ipairs(room:GetDescendants()) do
		if v:IsA("BasePart") and v.Name == "KeyHitbox" then
			hasKey = true
			break
		end
	end

	-- Nhánh 1: Phòng có chìa khóa -> đập cửa rồi tan biến
	if hasKey then
		local snd = GetGitSound(
			"https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/XRecorder_Edited_20261012_01.mp3?raw=true",
			"hvjdjjjc"
		)
		snd.Name = "Slam"
		snd.Volume = 6
		snd.PlaybackSpeed = 1
		snd.Looped = false
		snd.RollOffMaxDistance = 200
		snd.Parent = root
		snd:Play()

		ShakeCamera(15, 11.5, 0.1, 2)

		local elapsed = 0
		local waitLimit = (snd.TimeLength > 0) and snd.TimeLength or 1.5
		while elapsed < waitLimit and not isJumpscaring and not isBanished do
			elapsed += task.wait(BREAK_RAYCAST_INTERVAL)
		end

		stopBreakWatcher()
		if isJumpscaring or isBanished then return end
		isPaused = true
		FadeDestroy(model)

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if hum and hum.Health > 0 then
			GiveAchievement()
		end
		return
	end

	-- Nhánh 1B: Floor là Retro -> chạm cửa thường thì tan biến y chang cửa đóng (không phá cửa Retro)
	if IsRetroFloor() then
		stopBreakWatcher()
		if isJumpscaring or isBanished then return end
		isPaused = true
		FadeDestroy(model)

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if hum and hum.Health > 0 then
			GiveAchievement()
		end
		return
	end

	-- Nhánh 2: Phòng thường -> lấy đà húc cửa + ClientOpen:FireServer()
	local snd = GetGitSound(
		"https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/XRecorder_Edited_20260810_01.mp3?raw=true",
		"jjcjfjjc"
	)
	snd.Name = "BlaSound"
	snd.Volume = 3.5
	snd.PlaybackSpeed = 1
	snd.Looped = false
	snd.RollOffMaxDistance = 200
	snd.Parent = root
	snd:Play()

	local door
	for _, v in ipairs(doorModel:GetDescendants()) do
		if v:IsA("MeshPart") and v.Name == "Door" then
			door = v
			break
		end
	end
	if not door then
		stopBreakWatcher()
		return
	end

	local original = model:GetPivot()
	local target = original + door.CFrame.LookVector * -20
	TweenPivot(model, target, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
	if isJumpscaring or isBanished then
		stopBreakWatcher()
		return
	end

	local tHold = 0
	while tHold < 1.5 and not isJumpscaring and not isBanished do
		tHold += task.wait(BREAK_RAYCAST_INTERVAL)
	end
	if isJumpscaring or isBanished then
		stopBreakWatcher()
		return
	end

	local target2 = original + door.CFrame.LookVector * -25
	TweenPivot(model, target2, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
	if isJumpscaring or isBanished then
		stopBreakWatcher()
		return
	end

	task.spawn(function()
		if model.Parent and not isJumpscaring and not isBanished then
			TweenPivot(model, original, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In))
		end
	end)

	local tBack = 0
	while tBack < 0.6 and not isJumpscaring and not isBanished do
		tBack += task.wait(BREAK_RAYCAST_INTERVAL)
	end
	if not model.Parent or isJumpscaring or isBanished then
		stopBreakWatcher()
		return
	end

	ShakeCamera(15, 11.5, 0.1, 2)
	FireClientOpenDoor()

	local doorSound = root:FindFirstChild("DoorOpen1")
	if doorSound and doorSound:IsA("Sound") then
		doorSound.Volume = 5
		doorSound:Play()
	end

	local function HideHidden(obj)
		for _, v in ipairs(obj:GetDescendants()) do
			if v:IsA("BasePart") and v.Name == "Hidden" then
				v.Transparency = 1
			end
		end
		obj.DescendantAdded:Connect(function(v)
			if v:IsA("BasePart") and v.Name == "Hidden" then
				v.Transparency = 1
			end
		end)
	end

	HideHidden(doorModel)

	local clone = doorModel:Clone()
	clone.Name = "DoorClone"
	clone.Parent = doorModel.Parent

	local cloneDoor
	for _, v in ipairs(clone:GetDescendants()) do
		if v:IsA("MeshPart") and v.Name == "Door" then
			cloneDoor = v
			break
		end
	end

	if cloneDoor then
		cloneDoor.CFrame = cloneDoor.CFrame
			* CFrame.Angles(math.rad(-90), 0, 0)
			* CFrame.new(0, 7, -3.7)
	else
		clone:Destroy()
	end

	for _, v in ipairs(doorModel:GetDescendants()) do
		if v:IsA("BasePart") then
			v.Transparency = 1
		elseif v:IsA("SurfaceGui") and v.Name == "Sign" then
			v:Destroy()
		elseif v:IsA("Sound") then
			v.Volume = 0
		end
	end

	if clone.Parent then
		HideHidden(clone)
	end

	local elapsed2 = 0
	local waitLimit2 = (snd.TimeLength > 0) and snd.TimeLength or 2
	while elapsed2 < waitLimit2 and not isJumpscaring and not isBanished do
		elapsed2 += task.wait(BREAK_RAYCAST_INTERVAL)
	end

	stopBreakWatcher()
	if isJumpscaring or isBanished then return end
	isPaused = true
	FadeDestroy(model)

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	if hum and hum.Health > 0 then
		GiveAchievement()
	end
end

-- ========================================================
-- JUMPSCARE RIPPER
-- ========================================================
TriggerJumpscareSequence = function(targetModel, targetPart)
	if isJumpscaring or isBanished then return end

	local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local model = targetModel or entityModel or Workspace:FindFirstChild("RipperBla")
	if not model then return end

	-- Nếu người chơi cầm thánh giá/cruxy trong phạm vi 60 thì huỷ Jumpscare và ăn thánh giá ngay
	if TryCrucifixIfInRange and TryCrucifixIfInRange(model) then
		return
	end

	local part = targetPart or model:FindFirstChild("Ripe") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then return end

	local hrpCheck = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart or character:FindFirstChildWhichIsA("BasePart")
	if IsPlayerHiddenRetro(character, hrpCheck) then
		return
	end

	isJumpscaring = true
	isPaused = true
	model:SetAttribute("Paused", true)
	part.Anchored = true
	task.wait(0.7)

	if isBanished or (TryCrucifixIfInRange and TryCrucifixIfInRange(model)) then
		isJumpscaring = false
		return
	end

	task.spawn(function()
		local hum = character:WaitForChild("Humanoid", 5)
		local hrp = character:WaitForChild("HumanoidRootPart")
		local camera = Workspace.CurrentCamera
		if not (model and hum and hrp and part and camera) then return end

		if isBanished or (TryCrucifixIfInRange and TryCrucifixIfInRange(model)) then
			isJumpscaring = false
			return
		end

		local originalWalkSpeed = hum.WalkSpeed
		local originalJumpPower = hum.JumpPower
		hum.WalkSpeed = 0
		hum.JumpPower = 0

		local controlsModule
		pcall(function()
			controlsModule = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
			controlsModule:Disable()
		end)

		local JumpscareSound = GetGitSound("https://github.com/Ic1000/Misc/raw/refs/heads/main/RipperJumpscareSlam.mp3", "Ripper_Slam_SFX")
		if JumpscareSound then
			JumpscareSound.Parent = SoundService
			JumpscareSound.Volume = 7
			JumpscareSound.PlaybackSpeed = 1
			JumpscareSound:Play()
		end

		local function SetAllParticlesTimeScale(m, timescale)
			for _, descendant in ipairs(m:GetDescendants()) do
				if descendant:IsA("ParticleEmitter") then
					descendant.TimeScale = timescale
				end
			end
		end

		SetAllParticlesTimeScale(model, 1)

		local ripeAttachment = part:FindFirstChild("Attachment", true)
		if ripeAttachment then
			local emitter = ripeAttachment:FindFirstChild("Face1")
			if emitter and emitter:IsA("ParticleEmitter") then
				emitter.Texture = "rbxassetid://12737595583"
				emitter.Size = NumberSequence.new(10)
				emitter.Squash = NumberSequence.new(0)
				emitter.Enabled = true
				emitter:Emit(20)
				task.wait(0.1)
				emitter.TimeScale = 0
			end
		end

		camera.CameraType = Enum.CameraType.Scriptable
		local startCFrame = camera.CFrame
		local lerpAlpha = 0
		local lerpSpeed = 10

		local lockConnection
		lockConnection = RunService.RenderStepped:Connect(function(dt)
			if isBanished then
				if lockConnection then lockConnection:Disconnect() end
				camera.CameraType = Enum.CameraType.Custom
				return
			end
			if not part or not part.Parent then
				if lockConnection then lockConnection:Disconnect() end
				return
			end
			local targetCFrame = CFrame.lookAt(startCFrame.Position, part.Position)
			lerpAlpha = math.clamp(lerpAlpha + dt * lerpSpeed, 0, 1)
			if lerpAlpha < 1 then
				camera.CFrame = startCFrame:Lerp(targetCFrame, lerpAlpha)
			else
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, part.Position)
			end
		end)

		task.wait(0.35)
		if isBanished then
			if lockConnection then lockConnection:Disconnect() end
			camera.CameraType = Enum.CameraType.Custom
			hum.WalkSpeed = originalWalkSpeed
			hum.JumpPower = originalJumpPower
			if controlsModule then pcall(function() controlsModule:Enable() end) end
			return
		end

		SetAllParticlesTimeScale(model, 0)

		local Jumpscare = GetGitSound("https://github.com/eoyoustme/back/raw/main/Kill_with_static.mp3", "Kill")
		if Jumpscare then
			Jumpscare.Parent = SoundService
			Jumpscare.Volume = 1
			Jumpscare.PlaybackSpeed = 1
		end

		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("Sound") then
				descendant.Playing = false
				descendant.Volume = 0
			end
		end

		if Jumpscare then Jumpscare:Play() end

		local MainUI = LocalPlayer.PlayerGui:WaitForChild("MainUI")
		local Url = "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Place_131351567799504_Frame_Jumpscare_Ripper_1790262146.txt"
		local FileName = "Jumpscare_Ripper.txt"
		DownloadFileSafe(Url, FileName)

		local Obj = LoadInstanceFromUrl(Url, FileName)
		if Obj then Obj.Parent = MainUI end

		local UI = MainUI:WaitForChild("Jumpscare_Ripper", true)
		if not UI then return end

		local Static = MainUI:FindFirstChild("Static", true)
		local Alpha = Instance.new("NumberValue")
		Alpha.Value = 1
		local GrainIndex = 0
		local LastGrain = tick()

		local function NoiseImage()
			if tick() - LastGrain >= 1 / 80 then
				LastGrain = tick()
				local Old = UI:FindFirstChild("GrainImage" .. tostring(GrainIndex))
				if Old then Old.ImageTransparency = 1 end
				GrainIndex = math.fmod(GrainIndex + 1, 12)
				local New = UI:FindFirstChild("GrainImage" .. tostring(GrainIndex))
				if New then
					New.ImageTransparency = Alpha.Value
					New.ImageColor3 = Color3.new(1, 1, 1)
				end
			end
		end

		UI.Visible = false
		local Connection = RunService.RenderStepped:Connect(function()
			NoiseImage()
		end)

		task.wait(1)
		UI.Visible = true
		TweenService:Create(Alpha, TweenInfo.new(2), { Value = 0 }):Play()
		if Static and Static:IsA("Sound") then
			TweenService:Create(Static, TweenInfo.new(2), { Volume = 3 }):Play()
		end

		task.wait(2)
		UI.Visible = false
		if Connection then Connection:Disconnect() end
		if Static and Static:IsA("Sound") then
			TweenService:Create(Static, TweenInfo.new(1), { Volume = 0 }):Play()
		end

		for i = 0, 11 do
			local Img = UI:FindFirstChild("GrainImage" .. tostring(i))
			if Img then Img.ImageTransparency = 1 end
		end
		Alpha:Destroy()

		if isBanished then
			if lockConnection then lockConnection:Disconnect() end
			camera.CameraType = Enum.CameraType.Custom
			hum.WalkSpeed = originalWalkSpeed
			hum.JumpPower = originalJumpPower
			if controlsModule then pcall(function() controlsModule:Enable() end) end
			return
		end

		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://4988621968"
		sound.Volume = 7
		sound.PlaybackSpeed = 0.6
		sound.Parent = SoundService
		sound:Play()

				pcall(function()
			local cause = (RipperDeathConfig.Cause and RipperDeathConfig.Cause ~= "")
				and RipperDeathConfig.Cause
				or "Ripper"
			ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = cause
		end)

		local hints, colour = ResolveRipperDeathHints(RipperDeathConfig)
		local remoteFolder = ReplicatedStorage:FindFirstChild("RemotesFolder")
		if hints and #hints > 0 and remoteFolder and remoteFolder:FindFirstChild("DeathHint") and firesignal then
			firesignal(remoteFolder.DeathHint.OnClientEvent, hints, colour)
		end

		task.wait()
		if not isBanished and hum then hum.Health = 0 end

		if not isBanished and model and model.Parent then
			model:Destroy()
		end
		if lockConnection then
			lockConnection:Disconnect()
		end
		camera.CameraType = Enum.CameraType.Custom

		if hum and hum.Health > 0 then
			hum.WalkSpeed = originalWalkSpeed
			hum.JumpPower = originalJumpPower
			if controlsModule then
				pcall(function() controlsModule:Enable() end)
			end
			GiveAchievement()
		end
	end)
end

-- ========================================================
-- FLING OBJECT HITBOX + ÂM THANH PHÁ ĐỒ
-- ========================================================
local attachFlingHitbox
do
	local TARGET_MASS = 0
	local HITBOX_SIZE = Vector3.new(60, 60, 60)

	local FLING_SOUNDS = {
		{ id = 4004052860, pitch = 0.5, speed = 0.5 },
		{ id = 7142857558, pitch = 0.5, speed = 0.5 },
		{ id = 2174790942, pitch = 0.4, speed = 0.4 },
		{ id = 7142843615, pitch = 0.4, speed = 0.4 },
		{ id = 9125992545, pitch = 0.5, speed = 0.5 },
	}

	local blacklist = {
		"wardrobe", "rafter", "bed", "rug", "carpet", "sideroom", "key", "drawer", "breaker",
		"table", "desk", "gold", "dresser", "rift", "chest", "floor", "wall", "door", "ceiling",
		"light", "beam", "model", "chandelier", "window", "curtain", "gate", "stairs", "vent",
		"lattice", "barrelstack", "smoothie", "rolltop", "dupe", "boards", "crucifix",
		"flashlight", "moonfloat", "lockpick", "candle", "skeleton key", "fireplace"
	}

	local flungModels = setmetatable({}, { __mode = "k" })

	local function hasAncestorContaining(object, text)
		local parent = object.Parent
		while parent do
			if parent:IsA("Model") then
				if string.find(string.lower(parent.Name), text, 1, true) then
					return true
				end
			end
			if parent == CurrentRooms then break end
			parent = parent.Parent
		end
		return false
	end

	local function isBlacklisted(object)
		local name = string.lower(object.Name)

		if object:IsA("BasePart") then
			if string.find(name, "book", 1, true) then
				return not hasAncestorContaining(object, "book")
			end
			if string.find(name, "light", 1, true) then
				return not hasAncestorContaining(object, "book")
			end
			if string.find(name, "wall", 1, true) then
				return not hasAncestorContaining(object, "pillar")
			end
			if string.find(name, "board", 1, true) then
				return not hasAncestorContaining(object, "wooden")
			end
		end

		for _, blacklistName in ipairs(blacklist) do
			if string.find(name, blacklistName, 1, true) then
				return true
			end
		end
		return false
	end

	local function isInside(instance, model)
		return instance == model or instance:IsDescendantOf(model)
	end

	local function hasTargetParent(model, room)
		local parent = model.Parent
		while parent and parent ~= room do
			if parent:IsA("Model") and not isBlacklisted(parent) then
				return true
			end
			parent = parent.Parent
		end
		return false
	end

	local function shakeCollision(collision)
		if not collision or collision.Anchored then return end
		if collision:GetAttribute("Shaken") then return end
		collision:SetAttribute("Shaken", true)

		local mass = collision.AssemblyMass
		local force = mass * 5

		for _ = 1, 8 do
			if collision.Parent and not collision.Anchored then
				local look = collision.CFrame.LookVector
				look = Vector3.new(look.X, 0, look.Z)

				if look.Magnitude > 0 then
					look = look.Unit

					local angle = math.rad(math.random(-60, 60))
					local direction = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(look)
					direction = Vector3.new(direction.X, 0, direction.Z).Unit

					collision:ApplyImpulse(direction * force)
					collision:ApplyAngularImpulse(
						Vector3.new(math.random(-1, 1), math.random(-1, 1), math.random(-1, 1)) * mass * 15
					)
				end
				task.wait(0.03)
			end
		end
	end

	local function buildCollision(model)
		local existingCollision
		local hasScriptCollision = false

		for _, v in ipairs(model:GetDescendants()) do
			if v:IsA("BasePart") and v.Name == "Collision" and v:GetAttribute("WindCollision") == true then
				hasScriptCollision = true
				if v:GetAttribute("Picked") ~= true then
					existingCollision = v
					break
				end
			end
		end

		if existingCollision then return existingCollision end
		if hasScriptCollision then return nil end

		local parts = {}
		for _, v in ipairs(model:GetDescendants()) do
			if v:IsA("BasePart") and v.Name ~= "Collision" and not isBlacklisted(v) then
				table.insert(parts, v)
			end
		end
		if #parts == 0 then return nil end

		local cf, size = model:GetBoundingBox()
		local volume = size.X * size.Y * size.Z
		if volume <= 0 then return nil end

		local density = math.clamp(TARGET_MASS / volume, 0.0001, 100)

		local collision = Instance.new("Part")
		collision.Name = "Collision"
		collision.Size = size
		collision.CFrame = cf
		collision.Transparency = 1
		collision.CanCollide = true
		collision.CanTouch = true
		collision.CanQuery = true
		collision.CastShadow = false
		collision.Anchored = true
		collision.Massless = false
		collision.CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0.5, 1, 1)
		collision:SetAttribute("WindCollision", true)
		collision:SetAttribute("Picked", false)
		collision.Parent = model

		collision:GetPropertyChangedSignal("Anchored"):Connect(function()
			if not collision.Anchored then
				task.spawn(shakeCollision, collision)
			end
		end)

		for _, v in ipairs(model:GetDescendants()) do
			if v:IsA("WeldConstraint") or v:IsA("Weld") or v:IsA("ManualWeld")
				or v:IsA("Motor6D") or v:IsA("Snap") or v:IsA("Glue") or v:IsA("RigidConstraint") then
				local p0, p1 = v.Part0, v.Part1
				if p0 and p1 and isInside(p0, model) ~= isInside(p1, model) then
					v:Destroy()
				end
			end
		end

		for _, part in ipairs(parts) do
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = collision
			weld.Part1 = part
			weld.Parent = collision
		end

		return collision
	end

	local BREAKING_SOUND_URLS = {
	{ "https://github.com/cakmay227-svg/random/raw/refs/heads/main/XRecorder_Edited_20260801_01.mp3?raw=true", "jjjciie" },
	{ "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/Ripper%20bresking%20stuff%202.mp3", "kdjjccj" },
	{ "https://github.com/lynguyen26031993-design/-u/raw/refs/heads/main/RipperBreakingstuff3.mp3", "jckdkxjchjjdj" },
}

-- Tải sẵn SoundId từ GitHub 1 lần để lúc va chạm phát ngay, không bị giật lag tải file
local cachedGitSoundIds = {}
for i, entry in ipairs(BREAKING_SOUND_URLS) do
	local ok, snd = pcall(function()
		return GetGitSound(entry[1], entry[2])
	end)
	if ok and snd and snd.SoundId ~= "" then
		cachedGitSoundIds[i] = snd.SoundId
		snd:Destroy()
	end
end

local function playFlingSound(position)
	local holder = Instance.new("Part")
	holder.Name = "FlingSoundPart"
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.CastShadow = false
	holder.Position = position
	holder.Parent = Workspace

	-- 1. Âm thanh rbx (FLING_SOUNDS)
	local data = FLING_SOUNDS[math.random(1, #FLING_SOUNDS)]
	local rbxSound = Instance.new("Sound")
	rbxSound.Name = "RbxFlingSound"
	rbxSound.SoundId = "rbxassetid://" .. data.id
	rbxSound.PlaybackSpeed = data.speed
	pcall(function() rbxSound.Pitch = data.pitch end)
	rbxSound.TimePosition = 0.017
	rbxSound.Volume = 2
	rbxSound.RollOffMaxDistance = 100
	rbxSound.Parent = holder
	rbxSound:Play()

	-- 2. Âm thanh GitHub phát chung trên cùng holder
	if #cachedGitSoundIds > 0 then
		local gitSound = Instance.new("Sound")
		gitSound.Name = "GitBreakingSound"
		gitSound.SoundId = cachedGitSoundIds[math.random(1, #cachedGitSoundIds)]
		gitSound.PlaybackSpeed = 1
		gitSound.Volume = 4
		gitSound.RollOffMaxDistance = 130
		gitSound.Parent = holder
		gitSound:Play()
	end

	task.delay(8, function()
		if holder and holder.Parent then
			holder:Destroy()
		end
	end)
end

	local function isFlung(model)
		if flungModels[model] then return true end
		local p = model
		while p and p ~= CurrentRooms do
			if p:GetAttribute("EntityFlung") then return true end
			p = p.Parent
		end
		return false
	end

	local function flingModel(model)
		if isFlung(model) then return end
		flungModels[model] = true
		model:SetAttribute("EntityFlung", true)

		local ok, cf = pcall(function()
			return (model:GetBoundingBox())
		end)
		local center = ok and cf.Position or model:GetPivot().Position

		local collision = buildCollision(model)
		if not collision then return end

		collision:SetAttribute("Picked", true)
		playFlingSound(center)

		if collision.Anchored then
			collision.Anchored = false
		else
			task.spawn(shakeCollision, collision)
		end
	end

	local function resolveTarget(part)
		local room = part
		while room and room.Parent ~= CurrentRooms do
			room = room.Parent
		end
		if not room or not room:IsA("Model") then return nil end

		local current = part.Parent
		while current and current ~= room do
			if current:IsA("Model")
				and not isBlacklisted(current)
				and not hasTargetParent(current, room) then
				return current
			end
			current = current.Parent
		end
		return nil
	end

	local function hasLineOfSight(origin, targetPart, target, model, hitbox)
		local char = LocalPlayer.Character
		local ignore = { model, hitbox }
		if char then table.insert(ignore, char) end

		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.RespectCanCollide = true

		local dir = targetPart.Position - origin

		for _ = 1, 15 do
			rp.FilterDescendantsInstances = ignore
			local r = Workspace:Raycast(origin, dir, rp)
			if not r then return true end

			local inst = r.Instance
			if inst == targetPart or inst:IsDescendantOf(target) then
				return true
			end

			if not inst:IsDescendantOf(CurrentRooms) then
				table.insert(ignore, inst)
			elseif resolveTarget(inst) then
				table.insert(ignore, inst)
			else
				return false
			end
		end
		return true
	end

	attachFlingHitbox = function(model)
		local rootPart = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		if not rootPart then return end

		local cf = model:GetBoundingBox()

		local hitbox = Instance.new("Part")
		hitbox.Name = "FlingHitbox"
		hitbox.Size = HITBOX_SIZE
		hitbox.CFrame = cf
		hitbox.Transparency = 1
		hitbox.CanCollide = false
		hitbox.CanTouch = false
		hitbox.CanQuery = false
		hitbox.CastShadow = false
		hitbox.Massless = true
		hitbox.Anchored = false
		hitbox.Parent = Workspace

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = rootPart
		weld.Part1 = hitbox
		weld.Parent = hitbox

		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { CurrentRooms }

		local conn
		local acc = 0

		local function cleanup()
			if conn then conn:Disconnect() conn = nil end
			if hitbox then hitbox:Destroy() hitbox = nil end
		end

		conn = RunService.Heartbeat:Connect(function(dt)
			if not hitbox or not model.Parent or isBanished then
				cleanup()
				return
			end

			acc += dt
			if acc < 0.05 then return end
			acc = 0

			local origin = hitbox.Position
			local failed = {}

			for _, part in ipairs(Workspace:GetPartBoundsInBox(hitbox.CFrame, hitbox.Size, params)) do
				if not part:IsDescendantOf(model) then
					local target = resolveTarget(part)
					if target and not isFlung(target) and (failed[target] or 0) < 3 then
						if hasLineOfSight(origin, part, target, model, hitbox) then
							flingModel(target)
						else
							failed[target] = (failed[target] or 0) + 1
						end
					end
				end
			end
		end)

		model.Destroying:Once(cleanup)
		return cleanup
	end
end

-- ========================================================
-- KHỞI CHẠY RIPPER ĐỘC LẬP
-- ========================================================
local function StartRipperStandalone()
	if isRunning then return end
	isRunning = true

	local loadedModel = LoadModelFromUrl(ENTITY_ASSET_URL, "RipperMoving.rbxm")
	if not loadedModel then
		warn("[RIPPER STANDALONE] Không tải được model RipperMoving.rbxm")
		isRunning = false
		return
	end

	entityModel = loadedModel:Clone()
	entityModel.Name = "RipperBla"
	entityModel:SetAttribute("Paused", false)
	entityModel:SetAttribute("BeingBanished", false)

	local primaryPart = entityModel.PrimaryPart or entityModel:FindFirstChildWhichIsA("BasePart", true)
	if not primaryPart then
		warn("[RIPPER STANDALONE] Model thiếu BasePart")
		entityModel:Destroy()
		isRunning = false
		return
	end
	primaryPart.Anchored = true
	entityModel.PrimaryPart = primaryPart

	local rooms = GetSortedRooms()
	local startRoom = rooms[1]
	local spawnPart = startRoom and (startRoom:FindFirstChild("RoomEntrance") or startRoom:FindFirstChildWhichIsA("BasePart", true))
	if not spawnPart then
		warn("[RIPPER STANDALONE] Không tìm thấy điểm spawn ở phòng đầu")
		entityModel:Destroy()
		isRunning = false
		return
	end

	entityModel:PivotTo(spawnPart.CFrame)
	entityModel.Parent = Workspace

	local curRoom = CurrentRooms:FindFirstChild(tostring(LatestRoom.Value)) or startRoom
	FlashRoomRed(curRoom, 3, 0.8)
	TriggerEarthquake()

	if RIPPER_CONFIG.Lights.Flicker.Enabled and curRoom then
		pcall(function()
			require(ReplicatedStorage.ModulesClient.Module_Events).flicker(curRoom, RIPPER_CONFIG.Lights.Flicker.Duration)
		end)
	end

	task.spawn(function()
		local sound5 = Instance.new("Sound")
		sound5.SoundId = "rbxassetid://12971875415"
		sound5.Volume = 3
		sound5.Parent = Workspace
		local distortion = Instance.new("DistortionSoundEffect")
		distortion.Level = 0.4
		distortion.Parent = sound5
		sound5:Play()
		task.wait(7)
		sound5:Destroy()
	end)

	task.wait(4)
	if not entityModel or not entityModel.Parent or isBanished then
		isRunning = false
		return
	end

	local ripe = entityModel:FindFirstChild("Ripe") or primaryPart

		if not isRemake then
		attachFlingHitbox(entityModel)
	end

	local roomChangedConn = CurrentRooms.ChildAdded:Connect(function(newRoom)
		task.wait(0.1)
		if entityModel and entityModel.Parent and not isJumpscaring and not isBanished then
			FlashRoomRed(newRoom, 3, 0.8)
			if RIPPER_CONFIG.Lights.Shatter then
				pcall(function()
					require(ReplicatedStorage.ModulesClient.Module_Events).shatter(newRoom)
				end)
			end
		end
	end)

	-- Vòng lặp Crucifix (60 studs, kể cả khi đang phá cửa), CameraShake và raycast độc lập
	task.spawn(function()
		local lastShake = 0
		while entityModel and entityModel.Parent and not isBanished do
			if TryCrucifixIfInRange and TryCrucifixIfInRange(entityModel) then
				break
			end

			if not isPaused and not isJumpscaring then
				local char = LocalPlayer.Character
				local hum = char and char:FindFirstChildWhichIsA("Humanoid")
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if char and hum and hrp and hum.Health > 0 then
					local origin = entityModel:GetPivot().Position
					local dist = (hrp.Position - origin).Magnitude

					if RIPPER_CONFIG.CameraShake.Enabled and dist <= RIPPER_CONFIG.CameraShake.Range and tick() - lastShake >= (RIPPER_CONFIG.CameraShake.Values[3] or 0.1) then
						lastShake = tick()
						local scale = math.clamp((RIPPER_CONFIG.CameraShake.Range - dist) / RIPPER_CONFIG.CameraShake.Range, 0, 1)
						ShakeCamera(
							(RIPPER_CONFIG.CameraShake.Values[1] or 10) * scale,
							(RIPPER_CONFIG.CameraShake.Values[2] or 27) * scale,
							RIPPER_CONFIG.CameraShake.Values[3] or 0.1,
							RIPPER_CONFIG.CameraShake.Values[4] or 0.4
						)
					end

					if HasClearLineToPlayer(entityModel, DETECT_RANGE) then
						TriggerJumpscareSequence(entityModel, ripe)
						break
					end
				end
			end

			if RAYCAST_INTERVAL > 0 then
				task.wait(RAYCAST_INTERVAL)
			else
				RunService.Heartbeat:Wait()
			end
		end
	end)

	-- Theo dõi chạm cửa phòng mới nhất -> chạy RunBla + ClientOpen (bỏ qua khi bật isRemake)
	if not isRemake then
		task.spawn(function()
			while entityModel and entityModel.Parent and not blaTriggered and not isJumpscaring and not isBanished do
				if not isPaused then
					local room = CurrentRooms:FindFirstChild(tostring(LatestRoom.Value))
					local door = room and room:FindFirstChild("Door")
					if door then
						local dist = (entityModel:GetPivot().Position - door:GetPivot().Position).Magnitude
						if dist <= 8 then
							blaTriggered = true
							isPaused = true
							entityModel:SetAttribute("Paused", true)
							RunBla(entityModel)
							break
						end
					end
				end
				task.wait(0.05)
			end
		end)
	end

	-- Di chuyển theo node tự động
	local pathNodes = CollectAllPathNodes()
	local nodeConn = CurrentRooms.ChildAdded:Connect(function(newRoom)
		task.spawn(function()
			newRoom:WaitForChild("RoomEntrance", 2)
			for _, n in ipairs(GetNodesFromRoom(newRoom)) do
				if not table.find(pathNodes, n) then
					table.insert(pathNodes, n)
				end
			end
		end)
	end)

	local idx = 1
	while idx <= #pathNodes and entityModel and entityModel.Parent and not blaTriggered and not isJumpscaring and not isBanished do
		local node = pathNodes[idx]
		if node and node.Parent then
			MoveModelToCFrame(entityModel, node.CFrame + Vector3.new(0, 3, 0), BASE_SPEED)
		end
		idx += 1
	end

	if nodeConn then nodeConn:Disconnect() end
	if roomChangedConn then roomChangedConn:Disconnect() end

	if entityModel and entityModel.Parent and not blaTriggered and not isJumpscaring and not isBanished then
		if isRemake then
			isPaused = true
			entityModel:SetAttribute("Paused", true)

			local endSound = Instance.new("Sound")
			endSound.Volume = 10
			endSound.SoundId = "rbxassetid://1837829565"
			endSound.Parent = ripe
			endSound:Play()

			ShakeExplosionPreset()
			TryRemakeOpenLatestDoor()
			task.wait(1)

			if entityModel and entityModel.Parent and not isJumpscaring and not isBanished then
				for _, part in ipairs(entityModel:GetDescendants()) do
					if part:IsA("BasePart") then
						part.Anchored = false
						part.CanCollide = false
					end
				end
				entityModel:Destroy()
			end
		else
			MoveModelToCFrame(entityModel, entityModel:GetPivot() - Vector3.new(0, 300, 0), BASE_SPEED)
			if entityModel and entityModel.Parent and not isJumpscaring and not isBanished then
				entityModel:Destroy()
			end
		end

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if hum and hum.Health > 0 then
			GiveAchievement()
		end
	end

	isRunning = false
end

StartRipperStandalone()
