--========================================================--
--         REBOUND ENTITY SCRIPT + FULL CRUCIFIX         --
--========================================================--

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

-- Chống nhiều instance Rebound chạy chồng lên nhau
local env = (getgenv and getgenv()) or _G
if env.HardcoreReboundActive == true then
	return
end

env.HardcoreReboundActive = true
env.HardcoreReboundSessionId = (env.HardcoreReboundSessionId or 0) + 1
local currentSessionId = env.HardcoreReboundSessionId

local lockReleased = false
local function ReleaseReboundLock()
	if lockReleased then return end
	lockReleased = true
	if env.HardcoreReboundSessionId == currentSessionId then
		env.HardcoreReboundActive = false
	end
end

if env.ReboundAchivement == nil then
	env.ReboundAchivement = false
end

local VYNIXU_ROOT = "https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main"

-- Variables
local maxRebounds = 5
local reboundCount = 0
local isJumpscaring = false
local isBanished = false
local isAbortedByEvent = false
local completedFullCycleAndDestroyed = false
local speed = env.FasterTrouble and 1.4 or 1.8

local CrucifixSettings = {
	Enabled = true,
	Type = "Guiding", -- "Guiding" hoặc "Curious"
	Range = 60,
	Resist = false,
}

local CrucifixColors = {
	["guiding"] = Color3.fromRGB(137, 207, 255),
	["curious"] = Color3.fromRGB(255, 227, 137),
}

local ReboundDeathConfig = {
	Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
	AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious (bị liệt nếu Type ~= "Auto")
	CounterKey = "Rebound",
	Limit = nil, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
	Hints = {
		"You died to who you call Rebound...",
		"He makes his presence known and keeps coming back...",
		"Hide when this happens!",
	},
	GuidingHints = {
		[1] = {
			"You died to who you call Rebound...",
			"He makes his presence known and keeps coming back...",
			"Hide when this happens!",
		},
		[2] = {
			"Rebound caught you on a return pass.",
			"Stay inside a hiding spot until the rebound cycle finishes.",
			"Do not leave cover early just because the first rush passed.",
		},
	},
	CuriousHints = {
		[1] = {
			"Rebound registered you outside cover during its rebound cycle.",
			"It tracks visibility across both outbound and return passes.",
			"Break line of sight earlier next time.",
		},
		[2] = {
			"The same outcome occurred with Rebound.",
			"Watch the timing between rooms before stepping out.",
			"Confirm cover before the next pass begins.",
		},
	},
	Cause = "Rebound",
}

local ReboundDeathTypes = {
	Yellow = { "yellow", "curious" },
	Blue = { "blue", "guiding" },
}

local function GetReboundFloorName()
	local gameData = ReplicatedStorage:FindFirstChild("GameData")
	local floorObj = gameData and gameData:FindFirstChild("Floor")
	return floorObj and tostring(floorObj.Value) or ""
end

local function ResolveReboundDeathHints(deathCfg)
	env.ReboundDeathCounts = env.ReboundDeathCounts or {}

	local cfgType = string.lower(tostring((deathCfg and deathCfg.Type) or "Auto"))
	local isAutoType = (cfgType == "auto" or cfgType == "")
	local autoFloorActive = isAutoType and (deathCfg.AutoFloorByGuiding == true)

	local floorLower = string.lower(GetReboundFloorName())
	local isGuidingFloor = (floorLower == "hotel" or floorLower == "mines")

	local style = "Guiding"
	if autoFloorActive then
		style = isGuidingFloor and "Guiding" or "Curious"
	elseif table.find(ReboundDeathTypes.Yellow, cfgType) then
		style = "Curious"
	elseif table.find(ReboundDeathTypes.Blue, cfgType) then
		style = "Guiding"
	else
		style = "Guiding"
	end

	local counterKey = (typeof(deathCfg.CounterKey) == "string" and deathCfg.CounterKey ~= "")
		and deathCfg.CounterKey
		or "Rebound"

	local rawCount = (env.ReboundDeathCounts[counterKey] or 0) + 1
	env.ReboundDeathCounts[counterKey] = rawCount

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

-- ====== KIỂM TRA SEEK VÀ PHÒNG 50 / 100 ======
local function IsSeekOrBossRoomActive(): boolean
	if workspace:FindFirstChild("SeekMoving") or workspace:FindFirstChild("SeekMovingNewClone") then
		return true
	end

	local latestVal
	pcall(function()
		latestVal = ReplicatedStorage:FindFirstChild("GameData")
			and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
			and ReplicatedStorage.GameData.LatestRoom.Value
	end)

	if latestVal == 50 or latestVal == 100 or tostring(latestVal) == "50" or tostring(latestVal) == "100" then
		return true
	end

	local roomsFolder = workspace:FindFirstChild("CurrentRooms")
	if roomsFolder and (roomsFolder:FindFirstChild("50") or roomsFolder:FindFirstChild("100")) then
		return true
	end

	return false
end

local cleanupTasks = {}
local function RegisterCleanup(fn)
	if typeof(fn) == "function" then
		table.insert(cleanupTasks, fn)
	end
end

local function RunAllCleanups()
	for i = #cleanupTasks, 1, -1 do
		local fn = cleanupTasks[i]
		cleanupTasks[i] = nil
		pcall(fn)
	end
end

local function AbortReboundForEvent()
	if isAbortedByEvent or isBanished then return end
	isAbortedByEvent = true
	isJumpscaring = false
	completedFullCycleAndDestroyed = false
	RunAllCleanups()
	ReleaseReboundLock()
end

-- ====== UTILS & AUDIO ======
local function GitAud(soundgit, filename)
	local filePath = filename .. ".mp3"
	pcall(function()
		if not isfile or not isfile(filePath) then
			writefile(filePath, game:HttpGet(soundgit))
		end
	end)
	local customFn = getcustomasset or getsynasset
	if customFn then
		local ok, asset = pcall(customFn, filePath)
		if ok and asset then return asset end
	end
	return ""
end

local function CustomGitSound(soundlink, vol, filename)
	if isAbortedByEvent or IsSeekOrBossRoomActive() then return end
	pcall(function()
		local sound = Instance.new("Sound")
		sound.SoundId = GitAud(soundlink, filename)
		sound.Parent = workspace
		sound.Name = "reboundspawn"
		sound.Volume = vol or 5
		sound.PlaybackSpeed = 1
		sound:Play()
		Debris:AddItem(sound, 10)
	end)
end

-- Camera Shake Setup
local cameraShaker = require(ReplicatedStorage:WaitForChild("CameraShaker"))
local camShake = cameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
	if not isBanished and not isAbortedByEvent then
		Camera.CFrame = Camera.CFrame * cf
	end
end)
camShake:Start()

-- Asset Loader
local function LoadCustomInstance(assetId, parent)
	local model = nil
	for retryCount = 1, 5 do
		local ok, result = pcall(function()
			local loadedObjects
			if typeof(assetId) == "string" and assetId:match("^https?://") then
				local fileName = "CustomAsset_" .. tostring(#assetId) .. "_" .. tostring(retryCount) .. ".rbxm"
				writefile(fileName, game:HttpGet(assetId))
				loadedObjects = game:GetObjects((getcustomasset or getsynasset)(fileName))
			else
				loadedObjects = game:GetObjects(assetId)
			end
			return loadedObjects and loadedObjects[1]
		end)

		if ok and result then
			model = result
			model.Parent = parent or workspace
			task.spawn(function()
				for _, obj in ipairs(model:GetDescendants()) do
					if obj:IsA("Script") or obj:IsA("LocalScript") then
						obj:Destroy()
					end
				end
			end)
			pcall(function() model:SetAttribute("LoadedByExecutor", true) end)
			break
		end
		task.wait(0.5)
	end
	return model
end

local repentanceTemplate = nil
local function GetRepentanceTemplate()
	if repentanceTemplate and repentanceTemplate.Parent then
		return repentanceTemplate
	end
	repentanceTemplate = LoadCustomInstance(VYNIXU_ROOT .. "/Assets/Repentance.rbxm", ReplicatedStorage)
	if repentanceTemplate then
		repentanceTemplate.Parent = nil
	end
	return repentanceTemplate
end

task.spawn(function() pcall(GetRepentanceTemplate) end)

-- ====== ẨN NẤP & RAYCAST (CHẶN BẮN XUYÊN VÀO TỦ) ======
local function GetNearbyRooms()
	local rooms = {}
	local roomsFolder = workspace:FindFirstChild("CurrentRooms")
	local latestVal = ReplicatedStorage:FindFirstChild("GameData")
		and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
		and ReplicatedStorage.GameData.LatestRoom.Value

	if roomsFolder and typeof(latestVal) == "number" then
		for idx = math.max(0, latestVal - 1), latestVal + 1 do
			local room = roomsFolder:FindFirstChild(tostring(idx))
			if room then
				table.insert(rooms, room)
			end
		end
	end
	return rooms
end

local function IsCharacterHidden(char: Model, hrp: BasePart?): boolean
	if not char then return false end
	if char:GetAttribute("Hiding") == true or LocalPlayer:GetAttribute("Hiding") == true then
		return true
	end
	if not hrp then return false end

	for _, room in ipairs(GetNearbyRooms()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("Model") then
				local lower = desc.Name:lower()
				if lower:find("wardrobe") or lower:find("closet") or lower:find("locker") or lower:find("bed") then
					local cf, size = desc:GetBoundingBox()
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
	return false
end

local function BuildSightRaycastParams(char: Model?, rootModel: Instance?, entityPart: BasePart?): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true

	local exclude = {}
	if char then table.insert(exclude, char) end
	if rootModel then table.insert(exclude, rootModel) end
	if entityPart then table.insert(exclude, entityPart) end

	for _, room in ipairs(GetNearbyRooms()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("BasePart") and desc.CanCollide == false and desc.Transparency >= 0.95 then
				table.insert(exclude, desc)
			end
		end
	end

	params.FilterDescendantsInstances = exclude
	return params
end

local function HasLineOfSightToCharacter(origin: Vector3?, char: Model?, maxRange: number, rootModel: Instance?, entityPart: BasePart?): boolean
	if not origin or not char then return false end

	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = char:FindFirstChild("Head") :: BasePart?
	if not hrp and not head then return false end

	if IsCharacterHidden(char, hrp) then
		return false
	end

	local params = BuildSightRaycastParams(char, rootModel, entityPart)
	local samplePoints = {}
	if hrp then
		table.insert(samplePoints, hrp.Position)
		table.insert(samplePoints, hrp.Position + (hrp.CFrame.RightVector * 0.7))
		table.insert(samplePoints, hrp.Position - (hrp.CFrame.RightVector * 0.7))
	end
	if head then
		table.insert(samplePoints, head.Position)
		table.insert(samplePoints, head.Position + Vector3.new(0, 0.45, 0))
	end

	local clearCount = 0
	for _, pt in ipairs(samplePoints) do
		local delta = pt - origin
		local dist = delta.Magnitude
		if dist > 0.01 and dist <= maxRange then
			local dir = delta.Unit
			local hit = workspace:Spherecast(origin, 0.75, dir * dist, params) or workspace:Raycast(origin, dir * dist, params)
			if hit == nil then
				clearCount = clearCount + 1
			end
		end
	end

	return clearCount >= 2
end

local function HasCrucifixEquipped()
	local char = LocalPlayer.Character
	if not char then return false, nil end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") then
			local tagged = false
			pcall(function() tagged = item:HasTag("Crucifix") or item:HasTag("Cruxy") end)
			local lower = item.Name:lower()
			if tagged or lower:find("crucifix", 1, true) or lower:find("cruxy", 1, true) then
				return true, item
			end
		end
	end
	return false, nil
end

local function GetGiveMeColorDescendants(root)
	local list = {}
	local ok = pcall(function() list = root:QueryDescendants(".GiveMeColor") end)
	if ok and #list > 0 then return list end
	for _, desc in ipairs(root:GetDescendants()) do
		local hasTag = false
		pcall(function() hasTag = desc:HasTag("GiveMeColor") end)
		if hasTag or desc.Name == "GiveMeColor" then
			table.insert(list, desc)
		end
	end
	return list
end

local function PivotModelSafely(model, targetCFrame)
	if not model or not model.Parent then return end
	pcall(function()
		if model:IsA("Model") then
			model:PivotTo(targetCFrame)
		elseif model:IsA("BasePart") then
			model.CFrame = targetCFrame
		end
	end)
end

-- ====== THÀNH TỰU KHI REBOUND ĐI HẾT VÒNG VÀ DESTROY ======
local function GiveReboundAchievement()
	if env.ReboundAchivement then return end
	if isBanished or isAbortedByEvent or not completedFullCycleAndDestroyed then return end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildWhichIsA("Humanoid")
	if not hum or hum.Health <= 0 then return end

	env.ReboundAchivement = true

	task.spawn(function()
		local ok, achievementGiver = pcall(function()
			return loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()
		end)
		if ok and achievementGiver then
			local payload = {
				Title = "Out Of Many Rebound..",
				Desc = "I will come back..or not..",
				Reason = "Survive and Encounter Rebound..",
				Image = "rbxassetid://121233622730273"
			}
			pcall(function()
				if typeof(achievementGiver) == "function" then
					achievementGiver(payload)
				elseif typeof(achievementGiver) == "table" and typeof(achievementGiver.Give) == "function" then
					achievementGiver.Give(payload)
				end
			end)
		end
	end)
end

-- ====== FULL CRUCIFIX / REPENTANCE MECHANIC ======
local function CrucifixEntity(entityPart, rootModel, stopMoveFn)
	local resist = CrucifixSettings.Resist == true

	if not resist then
		if isBanished then return end
		isBanished = true
		isJumpscaring = true
		completedFullCycleAndDestroyed = false
		if stopMoveFn then pcall(stopMoveFn) end
	end

	local char = LocalPlayer.Character
	local entityPivot = (entityPart and entityPart:IsA("BasePart") and entityPart.CFrame)
		or (rootModel and rootModel:GetPivot())
		or CFrame.new()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	if char then table.insert(exclude, char) end
	if rootModel then table.insert(exclude, rootModel) end
	if entityPart then table.insert(exclude, entityPart) end
	params.FilterDescendantsInstances = exclude

	local result = workspace:Raycast(entityPivot.Position, Vector3.new(0, -1000, 0), params)
		or { Position = entityPivot.Position - Vector3.new(0, 4, 0) }

	pcall(function()
		if rootModel then
			rootModel:SetAttribute("BeingBanished", true)
			rootModel:SetAttribute("Paused", true)
			for _, desc in ipairs(rootModel:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
				end
			end
		end
		if entityPart and entityPart:IsA("BasePart") then
			entityPart.Anchored = true
			entityPart.CanCollide = false
		end
	end)

	local mainCamShaker, theShake
	pcall(function()
		local mainGame = require(PlayerGui:WaitForChild("MainUI"):WaitForChild("Initiator"):WaitForChild("Main_Game"))
		mainCamShaker = mainGame.camShaker
		if mainCamShaker then
			theShake = mainCamShaker:StartShake(5, 20, 2, Vector3.zero)
		end
	end)

	local template = GetRepentanceTemplate()
	if not template then
		if not resist and rootModel and rootModel.Parent then rootModel:Destroy() end
		return
	end

	local Repentance = template:Clone()
	local Crucifix = Repentance:FindFirstChild("Crucifix")
	local Handle = Crucifix and Crucifix:FindFirstChild("Handle")
	local Pentagram = Repentance:FindFirstChild("Pentagram")
	local EntityPart = Repentance:FindFirstChild("Entity")
	local Sound = Handle and Handle:FindFirstChild(resist and "SoundFail" or "Sound")
	local charPivot = (char and char:GetPivot()) or Camera.CFrame

	pcall(function()
		Repentance:PivotTo(CFrame.new(result.Position))
		if Crucifix then Crucifix:PivotTo(charPivot) end
		if EntityPart and EntityPart:IsA("BasePart") then
			EntityPart.Anchored = true
			EntityPart.CanCollide = false
			EntityPart.CFrame = entityPivot
		end
	end)

	Repentance.Parent = workspace
	if Sound and Sound:IsA("Sound") then pcall(function() Sound:Play() end) end

	local ritualStart = os.clock()
	local function waitUntil(t)
		while Repentance.Parent do
			if (os.clock() - ritualStart) >= t then break end
			RunService.RenderStepped:Wait()
		end
	end

	local function fadeOut()
		if not Pentagram then return end
		for _, v in ipairs(Pentagram:GetChildren()) do
			if v.Name == "BeamFlat" then
				task.delay(v:GetAttribute("Delay") or 0, function()
					if v and v.Parent then
						TweenService:Create(v, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Brightness = 0 }):Play()
					end
				end)
			elseif v.Name == "BeamChain" then
				TweenService:Create(v, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Brightness = 0 }):Play()
			end
		end
	end

	local colorKey = tostring(CrucifixSettings.Type or "Guiding"):lower()
	local Color = CrucifixColors[colorKey] or CrucifixColors.guiding
	for _, v in ipairs(GetGiveMeColorDescendants(Repentance)) do
		if v:IsA("Light") or v:IsA("BasePart") then
			v.Color = Color
		elseif v:IsA("ParticleEmitter") or v:IsA("Beam") then
			v.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color), ColorSequenceKeypoint.new(1, Color) })
		end
	end

	local targetEntityRoot = rootModel or entityPart
	local offsetFromEntityPart = CFrame.identity
	if rootModel and EntityPart and EntityPart:IsA("BasePart") then
		pcall(function() offsetFromEntityPart = EntityPart.CFrame:ToObjectSpace(rootModel:GetPivot()) end)
	end

	local lockActive = true
	task.spawn(function()
		if not resist and EntityPart and targetEntityRoot then
			while lockActive and EntityPart.Parent and Repentance.Parent and targetEntityRoot.Parent do
				local targetCF = rootModel and (EntityPart.CFrame * offsetFromEntityPart) or EntityPart.CFrame
				PivotModelSafely(targetEntityRoot, targetCF)
				RunService.RenderStepped:Wait()
			end
		end
	end)

	if Pentagram and Pentagram:FindFirstChild("Circle") then
		local circle = Pentagram.Circle
		TweenService:Create(circle, TweenInfo.new(2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { CFrame = circle.CFrame - Vector3.new(0, 25, 0) }):Play()
		task.delay(2, function() if circle and circle.Parent then circle:Destroy() end end)
	end

	if Handle then
		local bodyPos = Handle:FindFirstChild("BodyPosition")
		local bodyAngVel = Handle:FindFirstChild("BodyAngularVelocity")
		if bodyPos then bodyPos.Position = (charPivot * CFrame.new(1, 4, -6)).Position end
		if bodyAngVel then
			TweenService:Create(bodyAngVel, TweenInfo.new(4, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { AngularVelocity = Vector3.new(0, 40, 0) }):Play()
		end
		task.delay(3, function()
			local shards = Handle:FindFirstChild("Shards")
			if shards then
				for _, shard in ipairs(shards:GetChildren()) do
					if shard:IsA("BasePart") then
						pcall(function() shard.CollisionGroup = "NoPlayer" end)
						shard.CanCollide = true
						local weld = shard:FindFirstChild("Weld")
						if weld then weld:Destroy() end
						shard.AssemblyAngularVelocity = Vector3.zero
					end
				end
			end
		end)
	end

	if not resist and EntityPart and EntityPart:IsA("BasePart") then
		TweenService:Create(EntityPart, TweenInfo.new(3, Enum.EasingStyle.Elastic, Enum.EasingDirection.In), { CFrame = EntityPart.CFrame + Vector3.new(0, 2, 0) }):Play()
	end

	task.spawn(function()
		waitUntil(2.625)
		if not Repentance.Parent then return end

		local pentLight = Pentagram and Pentagram:FindFirstChild("Base") and Pentagram.Base:FindFirstChild("LightAttach") and Pentagram.Base.LightAttach:FindFirstChild("LightBright")
		local handleLight = Handle and Handle:FindFirstChild("Light")

		if pentLight then TweenService:Create(pentLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 5, Range = 40 }):Play() end
		if handleLight then TweenService:Create(handleLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 11.25, Range = 30 }):Play() end

		task.wait(1.5)
		if not Repentance.Parent then return end

		if pentLight then TweenService:Create(pentLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 0, Range = 0 }):Play() end
		if handleLight then TweenService:Create(handleLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 0, Range = 0 }):Play() end

		if not resist then
			if handleLight then TweenService:Create(handleLight, TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 15, Range = 40 }):Play() end
			if theShake then pcall(function() theShake:StartFadeOut(3) end) end
			fadeOut()
			local bodyAngVel = Handle and Handle:FindFirstChild("BodyAngularVelocity")
			if bodyAngVel then TweenService:Create(bodyAngVel, TweenInfo.new(3, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { AngularVelocity = Vector3.zero }):Play() end
		end
	end)

	if not resist then
		waitUntil(2.5)
		local pullTween
		if EntityPart and EntityPart:IsA("BasePart") and Repentance.Parent then
			pullTween = TweenService:Create(EntityPart, TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { CFrame = EntityPart.CFrame - Vector3.new(0, 50, 0) })
			pullTween:Play()
		end
		local muteTarget = rootModel or entityPart
		if muteTarget then
			for _, snd in ipairs(muteTarget:GetDescendants()) do
				if snd:IsA("Sound") and not snd:GetAttribute("VolumeIgnore") then
					TweenService:Create(snd, TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Volume = 0 }):Play()
				end
			end
		end
		if pullTween then pullTween.Completed:Wait() else task.wait(3) end
		waitUntil(6.75)
	else
		waitUntil(4)
		local bodyAngVel = Handle and Handle:FindFirstChild("BodyAngularVelocity")
		local pentLight = Pentagram and Pentagram:FindFirstChild("Base") and Pentagram.Base:FindFirstChild("LightAttach") and Pentagram.Base.LightAttach:FindFirstChild("LightBright")
		local handleLight = Handle and Handle:FindFirstChild("Light")

		if bodyAngVel then TweenService:Create(bodyAngVel, TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { AngularVelocity = Vector3.zero }):Play() end
		if pentLight then TweenService:Create(pentLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }):Play() end
		if handleLight then TweenService:Create(handleLight, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), { Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }):Play() end
		if theShake then pcall(function() theShake:StartFadeOut(3) end) end

		task.spawn(function()
			local color = Instance.new("Color3Value")
			color.Value = Color3.fromRGB(137, 207, 255)
			local tween = TweenService:Create(color, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Value = Color3.fromRGB(255, 116, 130) })
			tween:Play()
			while tween.PlaybackState == Enum.PlaybackState.Playing do
				for _, d in ipairs(Repentance:GetDescendants()) do
					if d.ClassName == "Beam" then
						d.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color.Value), ColorSequenceKeypoint.new(1, color.Value) })
					elseif d.Name == "Glow" then
						d.Color = color.Value
					end
				end
				task.wait()
			end
		end)
		waitUntil(9.625)
	end

	local glow = Handle and Handle:FindFirstChild("Glow")
	local pentLight = Pentagram and Pentagram:FindFirstChild("Base") and Pentagram.Base:FindFirstChild("LightAttach") and Pentagram.Base.LightAttach:FindFirstChild("LightBright")
	local handleLight = Handle and Handle:FindFirstChild("Light")
	local explodeParticle = Handle and Handle:FindFirstChild("ExplodeParticle")

	if glow and glow:IsA("BasePart") then TweenService:Create(glow, TweenInfo.new(1), { Size = glow.Size * 3, Transparency = 1 }):Play() end
	if pentLight then TweenService:Create(pentLight, TweenInfo.new(1), { Brightness = 0, Range = 0 }):Play() end
	if handleLight then TweenService:Create(handleLight, TweenInfo.new(1), { Brightness = 0, Range = 0 }):Play() end

	if not resist then
		if explodeParticle and explodeParticle:IsA("ParticleEmitter") then explodeParticle:Emit(math.random(20, 30)) end
		if mainCamShaker then pcall(function() mainCamShaker:ShakeOnce(7.5, 7.5, 0.25, 1.5) end) end
		lockActive = false
		task.wait(0.1)
		if rootModel and rootModel.Parent then
			rootModel:Destroy()
		elseif entityPart and entityPart.Parent then
			entityPart:Destroy()
		end
	else
		pcall(function()
			if rootModel then
				rootModel:SetAttribute("BeingBanished", false)
				rootModel:SetAttribute("Paused", false)
			end
			if entityPart and entityPart:IsA("BasePart") then entityPart.Anchored = false end
		end)
		fadeOut()
	end

	Debris:AddItem(Repentance, 5)
	if not resist then ReleaseReboundLock() end
end

-- ====== MOVEMENT & JUMPSCARE LOGIC (FIXED BLUE ROOM MOVEMENT) ======
local function MoveRebound(isFinalRebound)
	if isBanished or isAbortedByEvent then return false end
	if IsSeekOrBossRoomActive() then
		AbortReboundForEvent()
		return false
	end

	isJumpscaring = false

	local s = LoadCustomInstance("rbxassetid://12254145022", workspace)
	if not s then return false end
	s.Name = "Rebound"

	if isAbortedByEvent or IsSeekOrBossRoomActive() then
		s:Destroy()
		AbortReboundForEvent()
		return false
	end

	local entity = s:FindFirstChild("Rebound") or s.PrimaryPart or s:FindFirstChildWhichIsA("BasePart")
	if not entity then
		s:Destroy()
		return false
	end

	if entity:IsA("BasePart") then
		entity.Anchored = true
		entity.CanCollide = false
	end

	pcall(function()
		local movingSound = Instance.new("Sound")
		movingSound.SoundId = GitAud(
			"https://github.com/Kotyara19k-Doorsspawner/Random-files/raw/main/Y2meta.app%20-%20DOORS%20HARDCORE_REBOUND%20MOVING%20START%20(320%20kbps).mp3",
			"Moving2"
		)
		movingSound.Parent = entity
		movingSound.Volume = 5
		movingSound.Name = "am"
		movingSound:Play()
	end)

	local function IsPlayerCrucified(char)
		if LocalPlayer:GetAttribute("Crucified") == true then return true end
		if char and char:GetAttribute("Crucified") == true then return true end
		return false
	end

	local gruh = workspace:WaitForChild("CurrentRooms")
	local latestRoomVal = ReplicatedStorage.GameData.LatestRoom.Value

	reboundCount = reboundCount + 1
	local directionType = (reboundCount % 2 == 1) and "ExitToEntrance" or "EntranceToExit"

	-- Cơ chế spawn lấy từ script FIXED BLUE ROOM
	if directionType == "ExitToEntrance" then
		local targetRoom = gruh:FindFirstChild(tostring(latestRoomVal + 1)) or gruh:FindFirstChild(tostring(latestRoomVal))
		if targetRoom and targetRoom:FindFirstChild("RoomExit") then
			entity.CFrame = targetRoom.RoomExit.CFrame
		elseif targetRoom and targetRoom:FindFirstChild("RoomEntrance") then
			entity.CFrame = targetRoom.RoomEntrance.CFrame
		end
	else
		local startRoom = gruh:FindFirstChild("1")
		if startRoom and startRoom:FindFirstChild("RoomEntrance") then
			entity.CFrame = startRoom.RoomEntrance.CFrame
		end
	end

	local activeTween = nil
	local function StopActiveTween()
		if activeTween then
			pcall(function() activeTween:Cancel() end)
			activeTween = nil
		end
	end

	local function IsPlayerAlive(char: Model?): boolean
		if not char or not char.Parent then return false end
		local hum = char:FindFirstChildWhichIsA("Humanoid")
		if not hum or hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then
			return false
		end
		return true
	end

	local killCheckConnection
	local function CleanupCurrentEntity()
		if killCheckConnection then
			killCheckConnection:Disconnect()
			killCheckConnection = nil
		end
		StopActiveTween()
		if s and s.Parent then
			s:Destroy()
		end
	end

	RegisterCleanup(CleanupCurrentEntity)

	if IsSeekOrBossRoomActive() then
		AbortReboundForEvent()
		return false
	end

	task.wait(0.1)
	task.wait(1.0)

	if isAbortedByEvent or IsSeekOrBossRoomActive() then
		AbortReboundForEvent()
		return false
	end

	local val = 60
	local killed = false

	killCheckConnection = RunService.Heartbeat:Connect(function()
		if isAbortedByEvent or IsSeekOrBossRoomActive() then
			AbortReboundForEvent()
			return
		end

		if isBanished or not entity or not entity.Parent then
			if killCheckConnection then killCheckConnection:Disconnect() end
			return
		end

		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hrp or not IsPlayerAlive(char) then return end

		if IsCharacterHidden(char, hrp) then return end

		local dist = (entity.Position - hrp.Position).Magnitude

		if CrucifixSettings.Enabled
			and IsPlayerCrucified(char)
			and dist <= CrucifixSettings.Range
			and not isJumpscaring
			and HasLineOfSightToCharacter(entity.Position, char, CrucifixSettings.Range, s, entity)
		then
			local _, tool = HasCrucifixEquipped()
			if not CrucifixSettings.Resist then
				isJumpscaring = true
				if killCheckConnection then killCheckConnection:Disconnect() end
			end
			if tool then
				pcall(function() tool:Destroy() end)
			end
			LocalPlayer:SetAttribute("Crucified", false)
			char:SetAttribute("Crucified", false)
			task.spawn(function() CrucifixEntity(entity, s, StopActiveTween) end)
			return
		end

		if dist <= val then
			camShake:Start()
			camShake:ShakeOnce(17, 6, 0.1, 1)
		end

		if not killed and not isJumpscaring and HasLineOfSightToCharacter(entity.Position, char, 50, s, entity) then
			killed = true
			isJumpscaring = true
			if killCheckConnection then killCheckConnection:Disconnect() end

			local ReboundJs = Instance.new("ScreenGui")
			ReboundJs.Name = "ReboundJs"
			ReboundJs.Parent = PlayerGui

			local Static = Instance.new("ImageLabel")
			Static.Name = "Static"
			Static.Parent = ReboundJs
			Static.BackgroundTransparency = 1
			Static.Size = UDim2.new(11, 0, 111, 0)
			Static.Image = "rbxassetid://236543215"
			Static.ImageTransparency = 1

			local ReboundImg = Instance.new("ImageLabel")
			ReboundImg.Name = "Rebound"
			ReboundImg.Parent = ReboundJs
			ReboundImg.BackgroundTransparency = 1
			ReboundImg.Position = UDim2.new(0.4866, 0, 0.4793, 0)
			ReboundImg.Size = UDim2.new(0.0267, 0, 0.0387, 0)
			ReboundImg.Image = "rbxassetid://136184103476873"

			local JSSIZE = Instance.new("ImageLabel")
			JSSIZE.Name = "JSSIZE"
			JSSIZE.Parent = ReboundJs
			JSSIZE.BackgroundTransparency = 1
			JSSIZE.Position = UDim2.new(-0.586, 0, -1.251, 0)
			JSSIZE.Size = UDim2.new(2.128, 0, 3.081, 0)
			JSSIZE.Visible = false
			JSSIZE.Image = "rbxassetid://136184103476873"

			local jumpscareSound = Instance.new("Sound")
			jumpscareSound.SoundId = "rbxassetid://109582246349306"
			jumpscareSound.Volume = 10
			jumpscareSound.Parent = ReboundJs
			jumpscareSound:Play()

			task.spawn(function()
				while isJumpscaring and not isBanished and not isAbortedByEvent and ReboundJs.Parent do
					Static.Image = "rbxassetid://236543215"
					Static.Rotation = 0
					task.wait(0.004)
					Static.Rotation = 180
					task.wait(0.004)
					Static.Image = "rbxassetid://236777652"
					Static.Rotation = 0
					task.wait(0.004)
					Static.Rotation = 180
					task.wait(0.004)
				end
			end)

			task.spawn(function()
				TweenService:Create(Static, TweenInfo.new(0.5), { ImageTransparency = 0.8 }):Play()
				TweenService:Create(ReboundImg, TweenInfo.new(0.5), { Size = JSSIZE.Size, Position = JSSIZE.Position }):Play()

				task.wait(0.3)
				if not isBanished and not isAbortedByEvent and IsPlayerAlive(char) and not IsCharacterHidden(char, hrp) then
					pcall(function()
						local gameStats = ReplicatedStorage:FindFirstChild("GameStats")
						local playerStat = gameStats and gameStats:FindFirstChild("Player_" .. LocalPlayer.Name)
						if playerStat and playerStat:FindFirstChild("Total") and playerStat.Total:FindFirstChild("DeathCause") then
							local cause = (ReboundDeathConfig.Cause and ReboundDeathConfig.Cause ~= "")
								and ReboundDeathConfig.Cause
								or "Rebound"
							playerStat.Total.DeathCause.Value = cause
						end
					end)

					local hum = char:FindFirstChildWhichIsA("Humanoid")
					if hum then
						task.defer(function()
							if hum and hum.Parent then hum.Health = 0 end
						end)
					end

					local hints, colour = ResolveReboundDeathHints(ReboundDeathConfig)
					if hints and #hints > 0 then
						task.spawn(function()
							local mainUI = PlayerGui:FindFirstChild("MainUI")
							local deathGui = mainUI and mainUI:FindFirstChild("Death")
							if deathGui and not deathGui.Visible then
								deathGui:GetPropertyChangedSignal("Visible"):Wait()
							end

							local remotesFolder = ReplicatedStorage:FindFirstChild("RemotesFolder") or ReplicatedStorage:FindFirstChild("Bricks")
							if remotesFolder and remotesFolder:FindFirstChild("DeathHint") and firesignal then
								pcall(function()
									firesignal(remotesFolder.DeathHint.OnClientEvent, hints, colour)
								end)
							end
						end)
					end
				end

				task.wait(0.5)
				TweenService:Create(Static, TweenInfo.new(1), { ImageTransparency = 1 }):Play()
				TweenService:Create(ReboundImg, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
				task.wait(1)
				if ReboundJs and ReboundJs.Parent then
					ReboundJs:Destroy()
				end
			end)
		end
	end)

	-- Cơ chế di chuyển lấy từ script FIXED BLUE ROOM (có guard dừng/hủy)
	local function MoveAlongRoomAnchor(targetAnchor)
		if isBanished or isAbortedByEvent or IsSeekOrBossRoomActive() or not entity or not entity.Parent then
			if IsSeekOrBossRoomActive() then AbortReboundForEvent() end
			return false
		end
		activeTween = TweenService:Create(entity, TweenInfo.new(speed, Enum.EasingStyle.Sine), { CFrame = targetAnchor.CFrame })
		activeTween:Play()
		activeTween.Completed:Wait()
		activeTween = nil

		if isAbortedByEvent or IsSeekOrBossRoomActive() then
			AbortReboundForEvent()
			return false
		end
		return not isBanished
	end

	if directionType == "ExitToEntrance" then
		for i = latestRoomVal, 1, -1 do
			if isBanished or isAbortedByEvent or IsSeekOrBossRoomActive() then
				if IsSeekOrBossRoomActive() then AbortReboundForEvent() end
				return false
			end
			local room = gruh:FindFirstChild(tostring(i))
			if room and room:FindFirstChild("RoomEntrance") then
				if not MoveAlongRoomAnchor(room.RoomEntrance) then return false end
			end
		end
	else
		for i = 1, latestRoomVal + 1 do
			if isBanished or isAbortedByEvent or IsSeekOrBossRoomActive() then
				if IsSeekOrBossRoomActive() then AbortReboundForEvent() end
				return false
			end
			local room = gruh:FindFirstChild(tostring(i))
			if room and room:FindFirstChild("RoomExit") then
				if not MoveAlongRoomAnchor(room.RoomExit) then return false end
			end
		end
	end

	if killCheckConnection then killCheckConnection:Disconnect() end
	if isBanished or isAbortedByEvent then return false end

	if entity and entity:IsA("BasePart") then
		entity.Anchored = false
		entity.CanCollide = false
	end
	Debris:AddItem(s, 2)

	if isFinalRebound then
		completedFullCycleAndDestroyed = true
	end
	return true
end

-- ====== RUN REBOUND SEQUENCE ======
local function RunReboundSequence()
	isBanished = false
	isJumpscaring = false
	isAbortedByEvent = false
	completedFullCycleAndDestroyed = false

	if IsSeekOrBossRoomActive() then
		AbortReboundForEvent()
		return
	end

	CustomGitSound("https://github.com/Anctarus7105/Custom-Sounds/raw/main/ReboundWarning.mp3", 5, "reboundspawn")

	local Warn = Instance.new("ColorCorrectionEffect", game.Lighting)
	Warn.TintColor = Color3.fromRGB(65, 138, 255)
	Warn.Saturation = -0.7
	Warn.Contrast = 0.2

	RegisterCleanup(function()
		if Warn and Warn.Parent then Warn:Destroy() end
	end)

	TweenService:Create(Warn, TweenInfo.new(15), {
		TintColor = Color3.fromRGB(255, 255, 255),
		Saturation = 0,
		Contrast = 0
	}):Play()

	camShake:Start()
	camShake:ShakeOnce(10, 3, 0.1, 6, 2, 0.5)

	task.wait(5)
	if isAbortedByEvent or IsSeekOrBossRoomActive() then
		AbortReboundForEvent()
		return
	end

	reboundCount = 0
	local currentMax = maxRebounds

	if not isBanished and not isAbortedByEvent then
		pcall(MoveRebound, currentMax == 0)
	end

	while currentMax > 0 and not isBanished and not isAbortedByEvent do
		if IsSeekOrBossRoomActive() then
			AbortReboundForEvent()
			return
		end
		ReplicatedStorage.GameData.LatestRoom.Changed:Wait()
		if isBanished or isAbortedByEvent or IsSeekOrBossRoomActive() then
			AbortReboundForEvent()
			return
		end
		task.wait(2)
		if isBanished or isAbortedByEvent or IsSeekOrBossRoomActive() then
			AbortReboundForEvent()
			return
		end
		currentMax = currentMax - 1
		pcall(MoveRebound, currentMax == 0)
	end

	if isAbortedByEvent then
		return
	end

	task.wait(5)

	local fadeTween = TweenService:Create(Warn, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		TintColor = Color3.fromRGB(255, 255, 255),
		Saturation = 0,
		Contrast = 0,
		Brightness = 0
	})
	fadeTween:Play()
	fadeTween.Completed:Connect(function()
		if Warn and Warn.Parent then Warn:Destroy() end
	end)

	Debris:AddItem(Warn, 7)
	GiveReboundAchievement()
	ReleaseReboundLock()
end

-- Theo dõi theo thời gian thực khi Seek xuất hiện hoặc vào phòng 50/100
local descendantConn
descendantConn = workspace.DescendantAdded:Connect(function(desc)
	if isAbortedByEvent or isBanished then
		if descendantConn then descendantConn:Disconnect() end
		return
	end
	if desc.Name == "SeekMoving" or desc.Name == "SeekMovingNewClone" or desc.Name == "50" or desc.Name == "100" then
		if IsSeekOrBossRoomActive() then
			if descendantConn then descendantConn:Disconnect() end
			AbortReboundForEvent()
		end
	end
end)

local latestRoomConn
pcall(function()
	local latestRoomObj = ReplicatedStorage:FindFirstChild("GameData")
		and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
	if latestRoomObj then
		latestRoomConn = latestRoomObj:GetPropertyChangedSignal("Value"):Connect(function()
			if isAbortedByEvent or isBanished then
				if latestRoomConn then latestRoomConn:Disconnect() end
				return
			end
			if IsSeekOrBossRoomActive() then
				if latestRoomConn then latestRoomConn:Disconnect() end
				AbortReboundForEvent()
			end
		end)
	end
end)

local okRun, errRun = pcall(RunReboundSequence)
if descendantConn then descendantConn:Disconnect() end
if latestRoomConn then latestRoomConn:Disconnect() end

if not okRun then
	ReleaseReboundLock()
	warn("[Rebound] Lỗi thực thi:", errRun)
end
