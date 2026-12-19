-- ========================================================
--   FROSTBITE ENTITY SCRIPT (FULL CRUCIFIX & REMAKE COOLING)
-- ========================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")

local function GetGitSound(GithubSnd, SoundName)
	if not (writefile and isfile and getcustomasset and game.HttpGet) then return nil end
	if not isfile(SoundName .. ".mp3") then
		local success, content = pcall(function() return game:HttpGet(GithubSnd) end)
		if success and content then
			writefile(SoundName .. ".mp3", content)
		else
			return nil
		end
	end
	local sound = Instance.new("Sound")
	local getasset = getcustomasset or getsynasset
	if getasset then
		sound.SoundId = getasset(SoundName .. ".mp3")
	end
	return sound
end

local frostsound = GetGitSound("https://github.com/thelostw3r/ScriptsForMyModes/raw/refs/heads/main/AmbienceNear.mp3?raw=true", "frostactsound")

local speed
if getgenv().FasterTrouble then
	speed = 6
else
	speed = 8
end

local env = (getgenv and getgenv()) or _G
local isRemake = (env.HardcoreRemake == true) or (_G.HardcoreRemake == true) or (env.SelectedMode == "Remake")

if _G.FrostbiteAchievementGotten == nil then
	_G.FrostbiteAchievementGotten = false
end

local CRUCIFIX_COLOR = Color3.fromRGB(137, 207, 255) -- Đổi sang Color3.fromRGB(255, 227, 137) nếu thích vàng Curious

local FrostbiteDeathConfig = {
	Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
	AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious (bị liệt nếu Type ~= "Auto")
	CounterKey = "Frostbite",
	Limit = nil, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
	Hints = {
		"You died to Frostbite...",
		"Its chill drains you quickly if you don't carry a lit source.",
		"Keep a lighter or active candle ready.",
	},
	GuidingHints = {
		[1] = {
			"You died to Frostbite...",
			"Its chill drains you quickly if you don't carry a lit source.",
			"Keep a lighter or active candle ready.",
		},
		[2] = {
			"Frostbite froze you again.",
			"Equip a lit lighter or active candle before the cold finishes you.",
			"Stay near warmth and watch your health bar.",
		},
	},
	CuriousHints = {
		[1] = {
			"Frostbite registered prolonged exposure without a light source.",
			"Active flame tools slow or prevent its damage tick.",
			"Check your equipped item earlier next time.",
		},
		[2] = {
			"The same outcome occurred with Frostbite.",
			"Timing your light source before the freeze peaks changes the result.",
			"Keep a backup flame ready.",
		},
	},
	Cause = "Frostbite",
}

local FrostbiteDeathTypes = {
	Yellow = { "yellow", "curious" },
	Blue = { "blue", "guiding" },
}

local function GetFrostbiteFloorName()
	local data = ReplicatedStorage:FindFirstChild("GameData")
	local floorObj = data and data:FindFirstChild("Floor")
	return floorObj and tostring(floorObj.Value) or ""
end

local function ResolveFrostbiteDeathHints(deathCfg)
	env.FrostbiteDeathCounts = env.FrostbiteDeathCounts or {}

	local cfgType = string.lower(tostring((deathCfg and deathCfg.Type) or "Auto"))
	local isAutoType = (cfgType == "auto" or cfgType == "")
	local autoFloorActive = isAutoType and (deathCfg.AutoFloorByGuiding == true)

	local floorLower = string.lower(GetFrostbiteFloorName())
	local isGuidingFloor = (floorLower == "hotel" or floorLower == "mines")

	local style = "Guiding"
	if autoFloorActive then
		style = isGuidingFloor and "Guiding" or "Curious"
	elseif table.find(FrostbiteDeathTypes.Yellow, cfgType) then
		style = "Curious"
	elseif table.find(FrostbiteDeathTypes.Blue, cfgType) then
		style = "Guiding"
	else
		style = "Guiding"
	end

	local counterKey = (typeof(deathCfg.CounterKey) == "string" and deathCfg.CounterKey ~= "")
		and deathCfg.CounterKey
		or "Frostbite"

	local rawCount = (env.FrostbiteDeathCounts[counterKey] or 0) + 1
	env.FrostbiteDeathCounts[counterKey] = rawCount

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

local frostbiteDeathHintSent = false
local function TriggerFrostbiteDeathHintOnce()
	if frostbiteDeathHintSent then return end
	frostbiteDeathHintSent = true

	local hints, colour = ResolveFrostbiteDeathHints(FrostbiteDeathConfig)
	if not hints or #hints == 0 then return end

	task.spawn(function()
		local mainUI = plr:FindFirstChild("PlayerGui") and plr.PlayerGui:FindFirstChild("MainUI")
		local deathGui = mainUI and mainUI:FindFirstChild("Death")
		if deathGui and not deathGui.Visible then
			deathGui:GetPropertyChangedSignal("Visible"):Wait()
		end

		local remotes = ReplicatedStorage:FindFirstChild("RemotesFolder")
		local deathHint = remotes and remotes:FindFirstChild("DeathHint")
		if deathHint and firesignal then
			pcall(function()
				firesignal(deathHint.OnClientEvent, hints, colour)
			end)
		end
	end)
end

-- TẢI HÀM TIỆN ÍCH CHUẨN VYNIXU (ĐẢM BẢO LoadCustomInstance HOẠT ĐỘNG HOÀN HẢO)
pcall(function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Functions.lua"))()
end)

local gameData = ReplicatedStorage:WaitForChild("GameData", 10)
local latestRoom = gameData and gameData:WaitForChild("LatestRoom", 10)
if latestRoom then
	latestRoom.Changed:Wait()
end

local plr = Players.LocalPlayer

local function GetRoom()
	local currentRooms = workspace:WaitForChild("CurrentRooms", 10)
	local latestRoomValue = latestRoom and latestRoom.Value
	if currentRooms and latestRoomValue then
		return currentRooms:FindFirstChild(tostring(latestRoomValue))
	end
	return nil
end

local currentRoom = GetRoom()
if not currentRoom then
	warn("Không tìm thấy phòng hiện tại!")
	return
end

local success, objects = pcall(function()
	return game:GetObjects("rbxassetid://12272255258")
end)

if not success or not objects or #objects == 0 then
	warn("Không thể tải Asset Frostbite!")
	return
end

local s = objects[1]
s.Name = "Frostbite"
s.Parent = workspace

local entity = s:FindFirstChild("FrostyNew") or s:FindFirstChildWhichIsA("BasePart")
if not entity then
	warn("Không tìm thấy Frosty Hoặc BasePart trong Entity!")
	s:Destroy()
	return
end

if not s.PrimaryPart then
	s.PrimaryPart = entity
end

-- Biến cờ kiểm soát trạng thái
s:SetAttribute("FullySpawned", false)
s:SetAttribute("BeingBanished", false)

-- ========================================================
-- ĐỊNH VỊ VỊ TRÍ CHUẨN XÁC TRÊN MẶT SÀN
-- ========================================================

local function SetEntityPositionOnFloor(targetRoom)
	local floorPart = targetRoom:FindFirstChild("Parts") and targetRoom.Parts:FindFirstChild("Floor")
	local baseCFrame = floorPart and floorPart.CFrame or targetRoom:GetPivot()

	local rayOrigin = baseCFrame.Position + Vector3.new(0, 15, 0)
	local rayDirection = Vector3.new(0, -50, 0)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {s, plr.Character}

	local raycastResult = workspace:Raycast(rayOrigin, rayDirection, raycastParams)

	local targetPosition
	if raycastResult then
		targetPosition = raycastResult.Position + Vector3.new(0, -2, 0)
	else
		targetPosition = baseCFrame.Position + Vector3.new(0, -3, 0)
	end

	local finalCFrame = CFrame.new(targetPosition)

	if s:IsA("Model") then
		s:PivotTo(finalCFrame)
	elseif entity:IsA("BasePart") then
		entity.CFrame = finalCFrame
	end
end

SetEntityPositionOnFloor(currentRoom)

if entity:FindFirstChild("Part") then
	entity.Part.CFrame = entity.CFrame
end

local camera = workspace.CurrentCamera
local cameraShaker
local okShaker, CameraShaker = pcall(function()
	return require(ReplicatedStorage:WaitForChild("CameraShaker", 5))
end)
if okShaker and CameraShaker and camera then
	pcall(function()
		cameraShaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCF)
			if workspace.CurrentCamera then
				workspace.CurrentCamera.CFrame = workspace.CurrentCamera.CFrame * shakeCF
			end
		end)
		cameraShaker:Start()
	end)
end

-- ========================================================
-- HIỆU ỨNG PHÒNG XANH & ÁNH SÁNG BAN ĐẦU
-- ========================================================

local lightTweenInfo = TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local blueLightColor = {Color = Color3.fromRGB(100, 180, 255)}

for _, descendant in ipairs(workspace.CurrentRooms:GetDescendants()) do
	if descendant:IsA("Light") then
		TweenService:Create(descendant, lightTweenInfo, blueLightColor):Play()
	end
end

pcall(function()
	if entity:FindFirstChild("Ambience") then entity.Ambience:Stop() end
	if entity:FindFirstChild("AmbienceFar") then entity.AmbienceFar:Stop() end
end)

local pointLight = Instance.new("PointLight")
pointLight.Color = Color3.fromRGB(100, 200, 255)
pointLight.Range = 70
pointLight.Brightness = 0
pointLight.Parent = entity

TweenService:Create(pointLight, TweenInfo.new(3), {Brightness = 2.5}):Play()

local spawnSoundVolume = 2
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://137044859218769"
sound.Looped = false
sound.Volume = spawnSoundVolume
sound.Parent = entity
sound:Play()

local frost = Instance.new("ColorCorrectionEffect")
frost.Name = "Frostbite_Effect"
frost.Parent = Lighting
if isRemake then
	frost.TintColor = Color3.fromRGB(255, 255, 255)
	frost.Enabled = false
else
	TweenService:Create(frost, TweenInfo.new(10), {
		TintColor = Color3.fromRGB(180, 220, 255),
		Saturation = -0.2,
		Contrast = 0.1
	}):Play()
end

local partEmitter = s:FindFirstChild("Part") and s.Part:FindFirstChild("ParticleEmitter")
local attachment = entity:FindFirstChild("Attachment")

if attachment then
	for _, name in ipairs({ "face", "BlackTrail", "Heylois" }) do
		if attachment:FindFirstChild(name) then attachment[name].Enabled = false end
	end
	for _, name in ipairs({ "smoke", "BlackTrai3l", "BlackTrai2l" }) do
		if attachment:FindFirstChild(name) then attachment[name].Enabled = true end
	end
end

local introShake
if cameraShaker then
	introShake = cameraShaker:StartShake(3.6, 55, 5)
end

local hitbox = 15
local lastNearShake = 0
local shakeConnection
shakeConnection = RunService.Heartbeat:Connect(function()
	local chr = plr.Character
	if chr and chr:FindFirstChild("HumanoidRootPart") and s and s.PrimaryPart and cameraShaker then
		local distance = (s.PrimaryPart.Position - chr.HumanoidRootPart.Position).Magnitude
		if distance <= hitbox and (os.clock() - lastNearShake) >= 0.4 then
			lastNearShake = os.clock()
			pcall(function()
				cameraShaker:ShakeOnce(9, 8, 0.1, 2, 1, 6)
			end)
		end
	end
end)

-- ÂM THANH HOẠT ĐỘNG CỦA THỰC THỂ (CHUẨN BỊ ĐỂ BẬT SAU 2 GIÂY KHI TWEEN NHỎ DẦN)
local activeSoundVolume = 10
local activeSound = Instance.new("Sound")
activeSound.Name = "Frostbite_ActiveSound"
activeSound.SoundId = frostsound.SoundId
activeSound.Volume = 0
activeSound.Looped = true
activeSound.Parent = entity

local fadeDuration = 2
local fadeStartDelay = math.max(0, speed - fadeDuration)
local spawnSoundTween

-- Đến giây thứ (speed - 2) (ví dụ: giây thứ 6 nếu speed = 8, giây thứ 4 nếu speed = 6), tween nhỏ dần sound về 0 trong 2 giây
task.delay(fadeStartDelay, function()
	if sound and sound.Parent and not s:GetAttribute("BeingBanished") then
		spawnSoundTween = TweenService:Create(
			sound,
			TweenInfo.new(fadeDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
			{ Volume = 0 }
		)
		spawnSoundTween:Play()
		spawnSoundTween.Completed:Once(function()
			if sound and sound.Parent then
				pcall(function() sound:Stop() end)
			end
		end)
	end
end)

-- Sau 2 giây kể từ khi bắt đầu tween nhỏ dần (hoặc khi hoàn tất giai đoạn xuất hiện), bật âm thanh hoạt động của thực thể
task.delay(fadeStartDelay + 2, function()
	if not s or not s.Parent or s:GetAttribute("BeingBanished") then return end
	pcall(function()
		if not activeSound.IsPlaying then
			activeSound:Play()
		end
		TweenService:Create(
			activeSound,
			TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Volume = activeSoundVolume }
		):Play()
	end)
end)

-- THỜI GIAN ĐỢI XUẤT HIỆN HOÀN TOÀN (8 GIÂY MẶC ĐỊNH / 6 GIÂY NẾU FASTERTROUBLE)
task.wait(speed)

if introShake then
	introShake:StartFadeOut(2.5)
end

s:SetAttribute("FullySpawned", true)

local freezeShake
if cameraShaker then
	freezeShake = cameraShaker:StartShake(2, 55, 25, nil, Vector3.new(5, 5, 5))
end

if attachment then
	for _, name in ipairs({ "face", "BlackTrail", "Heylois", "smoke", "BlackTrai3l", "BlackTrai2l" }) do
		if attachment:FindFirstChild(name) then attachment[name].Enabled = true end
	end
end

-- ========================================================
-- CƠ CHẾ ĐÓNG BĂNG HOẶC LÀM LẠNH PHÒNG (KHI CÓ REMAKE)
-- ========================================================
local originalStates = {}
local frostColor = Color3.fromRGB(155, 215, 255)
local remakeCoolTint = Color3.fromRGB(2, 48, 255) -- Tương đương Color3.new(0.00784314, 0.188235, 1) trong file hardcore
local freezeBuildTime = 4
local freezeTweenInfo = TweenInfo.new(freezeBuildTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local hasMelted = false

local function StartGradualFreeze()
	if isRemake then
		pcall(function()
			if frost and frost.Parent then
				frost.Enabled = true
				TweenService:Create(frost, TweenInfo.new(7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					TintColor = remakeCoolTint,
					Saturation = 0,
					Contrast = 0
				}):Play()
			end
		end)
		return
	end

	pcall(function()
		local roomToFreeze = GetRoom()
		if not roomToFreeze then return end

		for _, desc in ipairs(roomToFreeze:GetDescendants()) do
			if desc:IsA("BasePart") and desc.Name ~= "Light" and desc.Name ~= "Neon" and desc.Name ~= "Bulb" then
				if not originalStates[desc] then
					originalStates[desc] = {
						Color = desc.Color,
						Material = desc.Material
					}
				end
				desc.Material = Enum.Material.Ice
				TweenService:Create(desc, freezeTweenInfo, {Color = frostColor}):Play()
			end
		end
	end)
end

local function MeltIceRoom()
	if hasMelted then return end
	hasMelted = true

	if isRemake then
		pcall(function()
			if frost and frost.Parent then
				local coolOut = TweenService:Create(frost, TweenInfo.new(7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
					TintColor = Color3.fromRGB(255, 255, 255),
					Saturation = 0,
					Contrast = 0
				})
				coolOut:Play()
				coolOut.Completed:Once(function()
					if frost and frost.Parent then
						frost.Enabled = false
						frost:Destroy()
					end
				end)
			end
		end)
		return
	end

	local meltTime = 4
	local meltTweenInfo = TweenInfo.new(meltTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

	for part, original in pairs(originalStates) do
		if part and part.Parent and part:IsA("BasePart") then
			pcall(function()
				local tween = TweenService:Create(part, meltTweenInfo, {Color = original.Color})
				tween:Play()
				tween.Completed:Once(function()
					if part and part.Parent then
						part.Material = original.Material
					end
				end)
			end)
		end
	end
	table.clear(originalStates)
end

task.spawn(StartGradualFreeze)

pcall(function()
	local frostbiteModel = s:FindFirstChild("Frostbite") or s
	if frostbiteModel then
		local frostyNew = frostbiteModel:FindFirstChild("FrostyNew") or frostbiteModel
		if frostyNew then
			local frostPart = frostyNew:FindFirstChild("part") or frostyNew
			for _, particle in ipairs(frostPart:GetDescendants()) do
				if particle:IsA("ParticleEmitter") then
					particle.Enabled = true
					particle.Rate = 500
				end
			end
		end
	end
end)

pcall(function()
	if entity:FindFirstChild("Ambience") then
		entity.Ambience.SoundId = "rbxassetid://1102548016"
		entity.Ambience.Volume = 0.2
		entity.Ambience:Play()
	end
	if entity:FindFirstChild("AmbienceFar") then
		entity.AmbienceFar.Volume = 0.1
		entity.AmbienceFar:Play()
	end
end)

pcall(function()
	if not activeSound.IsPlaying then
		activeSound:Play()
	end
	if activeSound.Volume < activeSoundVolume then
		TweenService:Create(activeSound, TweenInfo.new(1), {Volume = activeSoundVolume}):Play()
	end
end)

local function HasActiveCandle(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local name = tool.Name:lower()
	if not name:find("candle") then return false end

	if tool:GetAttribute("IsOn") == true
		or tool:GetAttribute("Lit") == true
		or tool:GetAttribute("Enabled") == true
		or tool:GetAttribute("Active") == true
	then
		return true
	end

	local attachOn = tool:FindFirstChild("AttachOn", true)
	if attachOn then
		for _, desc in ipairs(attachOn:GetDescendants()) do
			if (desc:IsA("ParticleEmitter") or desc:IsA("Light")) and desc.Enabled then
				return true
			end
		end
	end

	for _, desc in ipairs(tool:GetDescendants()) do
		if (desc:IsA("ParticleEmitter") or desc:IsA("Light")) and desc.Enabled then
			return true
		end
	end

	return false
end

local function IsLighterActive(character)
	if not character then return false end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			if HasActiveCandle(child) then
				return true
			end

			local name = child.Name:lower()
			if name:find("lighter") or name:find("seek") or name:find("match") or name:find("torch") then
				if child:GetAttribute("IsOn") == true or child:GetAttribute("Lit") == true or child:GetAttribute("Enabled") == true or child:GetAttribute("Active") == true then
					return true
				end
				for _, flame in ipairs(child:GetDescendants()) do
					if (flame:IsA("ParticleEmitter") or flame:IsA("Light")) and flame.Enabled then
						return true
					end
				end
			end
		end
	end
	return false
end

-- ========================================================
-- TẢI ASSET HIỆU ỨNG TRỪ TÀ (REPENTANCE) CHUẨN VYNIXU ĐỂ KHÔNG BỊ LỖI
-- ========================================================

local repentanceAsset = nil
pcall(function()
	if type(LoadCustomInstance) == "function" then
		repentanceAsset = LoadCustomInstance("https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main/Assets/Repentance.rbxm")
	else
		repentanceAsset = game:GetObjects("rbxassetid://12543866876")[1]
	end
end)

local function GetGiveMeColorList(rootObj)
	local list = {}
	local ok = pcall(function()
		list = rootObj:QueryDescendants(".GiveMeColor")
	end)
	if ok and #list > 0 then
		return list
	end
	for _, d in ipairs(rootObj:GetDescendants()) do
		local tagged = false
		pcall(function()
			tagged = d:HasTag("GiveMeColor")
		end)
		if tagged or d.Name == "GiveMeColor" then
			table.insert(list, d)
		end
	end
	return list
end

local active = true -- Biến quản lý gây sát thương

local function TriggerCrucifixBanish(tool)
	if s:GetAttribute("BeingBanished") then return end
	s:SetAttribute("BeingBanished", true)

	if spawnSoundTween then
		pcall(function() spawnSoundTween:Cancel() end)
	end

	-- NGAY LẬP TỨC NGỪNG GÂY DAMAGE VÀ RUNG
	active = false
	if introShake then
		pcall(function() introShake:StartFadeOut(1) end)
	end
	if shakeConnection then
		shakeConnection:Disconnect()
		shakeConnection = nil
	end

	if freezeShake then pcall(function() freezeShake:StartFadeOut(15) end) end

	-- Tắt toàn bộ âm thanh hoạt động / ambient của thực thể
	pcall(function()
		if entity:FindFirstChild("Ambience") then entity.Ambience:Stop() end
		if entity:FindFirstChild("AmbienceFar") then entity.AmbienceFar:Stop() end
		if entity:FindFirstChild("Frostbite_ActiveSound") then entity.Frostbite_ActiveSound:Stop() end
		for _, child in ipairs(entity:GetDescendants()) do
			if child:IsA("Sound") then
				child:Stop()
			end
		end
	end)

	-- PHÁT ÂM THANH DESPAWN KHI ĂN THÁNH GIÁ
	pcall(function()
		local des = Instance.new("Sound")
		des.SoundId = "rbxassetid://111715441853991"
		des.Looped = false
		des.Volume = 0.8
		des.Parent = workspace
		des:Play()
		Debris:AddItem(des, 6)
	end)

	if tool then
		pcall(function() tool:Destroy() end)
	end

	local character = plr.Character
	local entityPivot = s:GetPivot()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character, s}

	local result = workspace:Raycast(entityPivot.Position, Vector3.new(0, -1000, 0), params)
	if not result then
		result = { Position = entityPivot.Position - Vector3.new(0, 4, 0) }
	end

	local camShaker
	local theShake
	pcall(function()
		local mainGameMod = plr.PlayerGui:FindFirstChild("MainUI")
			and plr.PlayerGui.MainUI:FindFirstChild("Initiator")
			and plr.PlayerGui.MainUI.Initiator:FindFirstChild("Main_Game")
		if mainGameMod then
			local mainGame = require(mainGameMod)
			camShaker = mainGame and mainGame.camShaker
			if camShaker then
				theShake = camShaker:StartShake(5, 20, 2, Vector3.zero)
			end
		end
	end)

	if not camShaker then
		pcall(function()
			local shakerModule = ReplicatedStorage:FindFirstChild("CameraShaker", true)
			if shakerModule then
				local CameraShaker = require(shakerModule)
				camShaker = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCf)
					local curCam = workspace.CurrentCamera
					if curCam then
						curCam.CFrame = curCam.CFrame * shakeCf
					end
				end)
				camShaker:Start()
				theShake = camShaker:StartShake(5, 20, 2, Vector3.zero)
			end
		end)
	end

	local successRitual = false

	if repentanceAsset and repentanceAsset:IsA("Model") then
		local repentance = repentanceAsset:Clone()
		local crucifix = repentance:FindFirstChild("Crucifix")
		local handle = crucifix and crucifix:FindFirstChild("Handle")
		local pentagram = repentance:FindFirstChild("Pentagram")
		local entityPart = repentance:FindFirstChild("Entity")
		local ritualSound = handle and handle:FindFirstChild("Sound")

		if crucifix and pentagram and entityPart then
			successRitual = true
			local charPivot = (character and character:GetPivot()) or workspace.CurrentCamera.CFrame

			pcall(function()
				repentance:PivotTo(CFrame.new(result.Position))
				crucifix:PivotTo(charPivot)
				if entityPart:IsA("BasePart") then
					entityPart.Anchored = true
					entityPart.CanCollide = false
					entityPart.CFrame = entityPivot
				end
			end)

			repentance.Parent = workspace
			if ritualSound and ritualSound:IsA("Sound") then
				pcall(function() ritualSound:Play() end)
			end

			local startClock = os.clock()
			local function waitUntil(t: number)
				while repentance.Parent do
					local elapsed = os.clock() - startClock
					if ritualSound and ritualSound:IsA("Sound") and ritualSound.TimeLength > 0 and ritualSound.IsPlaying then
						if ritualSound.TimePosition >= t or elapsed >= (t + 2) then
							break
						end
					elseif elapsed >= t then
						break
					end
					RunService.RenderStepped:Wait()
				end
			end

			local function fadeOut()
				for _, v in ipairs(pentagram:GetChildren()) do
					if v.Name == "BeamFlat" then
						task.delay(v:GetAttribute("Delay") or 0, function()
							if v and v.Parent then
								pcall(function()
									TweenService:Create(
										v,
										TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
										{ Brightness = 0 }
									):Play()
								end)
							end
						end)
					elseif v.Name == "BeamChain" then
						pcall(function()
							TweenService:Create(
								v,
								TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
								{ Brightness = 0 }
							):Play()
						end)
					end
				end
			end

			-- Đổi màu theo .GiveMeColor
			for _, v in ipairs(GetGiveMeColorList(repentance)) do
				pcall(function()
					if v:IsA("Light") or v:IsA("BasePart") then
						v.Color = CRUCIFIX_COLOR
					elseif v:IsA("ParticleEmitter") or v:IsA("Beam") then
						v.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, CRUCIFIX_COLOR),
							ColorSequenceKeypoint.new(1, CRUCIFIX_COLOR),
						})
					end
				end)
			end

			-- Khóa chặt mô hình Frostbite bám theo EntityPart
			task.spawn(function()
				while entityPart.Parent and repentance.Parent and s and s.Parent do
					pcall(function()
						s:PivotTo(entityPart.CFrame)
					end)
					RunService.RenderStepped:Wait()
				end
				if s and s.Parent then
					s:Destroy()
				end
				MeltIceRoom()
			end)

			-- Vòng phép thụt xuống đất
			local circle = pentagram:FindFirstChild("Circle")
			if circle then
				pcall(function()
					TweenService:Create(
						circle,
						TweenInfo.new(2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
						{ CFrame = circle.CFrame - Vector3.new(0, 25, 0) }
					):Play()
				end)
				task.delay(2, function()
					if circle and circle.Parent then
						circle:Destroy()
					end
				end)
			end

			-- Thánh giá lơ lửng, xoay và tách mảnh Shards
			if handle then
				pcall(function()
					local bp = handle:FindFirstChild("BodyPosition")
					if bp then
						bp.Position = (charPivot * CFrame.new(1, 4, -6)).Position
					end
					local bav = handle:FindFirstChild("BodyAngularVelocity")
					if bav then
						TweenService:Create(
							bav,
							TweenInfo.new(4, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
							{ AngularVelocity = Vector3.new(0, 40, 0) }
						):Play()
					end
				end)

				task.delay(3, function()
					local shards = handle:FindFirstChild("Shards")
					if shards then
						for _, shard in ipairs(shards:GetChildren()) do
							if shard:IsA("BasePart") then
								pcall(function()
									shard.CollisionGroup = "NoPlayer"
									shard.CanCollide = true
									local weld = shard:FindFirstChild("Weld")
									if weld then weld:Destroy() end
									shard.AssemblyAngularVelocity = Vector3.zero
								end)
							end
						end
					end
				end)
			end

			-- Nâng thực thể lên
			if entityPart:IsA("BasePart") then
				pcall(function()
					TweenService:Create(
						entityPart,
						TweenInfo.new(3, Enum.EasingStyle.Elastic, Enum.EasingDirection.In),
						{ CFrame = entityPart.CFrame + Vector3.new(0, 2, 0) }
					):Play()
				end)
			end

			-- Nhịp ánh sáng nghi thức
			local pentBright = pentagram:FindFirstChild("Base")
				and pentagram.Base:FindFirstChild("LightAttach")
				and pentagram.Base.LightAttach:FindFirstChild("LightBright")
			local handleLight = handle and handle:FindFirstChild("Light")

			task.spawn(function()
				waitUntil(2.625)
				if not repentance.Parent then return end

				if pentBright then
					pcall(function()
						TweenService:Create(
							pentBright,
							TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
							{ Brightness = 5, Range = 40 }
						):Play()
					end)
				end
				if handleLight then
					pcall(function()
						TweenService:Create(
							handleLight,
							TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
							{ Brightness = 11.25, Range = 30 }
						):Play()
					end)
				end

				task.wait(1.5)
				if not repentance.Parent then return end

				if pentBright then
					pcall(function()
						TweenService:Create(
							pentBright,
							TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
							{ Brightness = 0, Range = 0 }
						):Play()
					end)
				end
				if handleLight then
					pcall(function()
						TweenService:Create(
							handleLight,
							TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
							{ Brightness = 0, Range = 0 }
						):Play()
					end)
				end

				if handleLight then
					pcall(function()
						TweenService:Create(
							handleLight,
							TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
							{ Brightness = 15, Range = 40 }
						):Play()
					end)
				end

				if theShake then
					pcall(function() theShake:StartFadeOut(3) end)
				end
				fadeOut()

				local bav = handle and handle:FindFirstChild("BodyAngularVelocity")
				if bav then
					pcall(function()
						TweenService:Create(
							bav,
							TweenInfo.new(3, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
							{ AngularVelocity = Vector3.zero }
						):Play()
					end)
				end
			end)

			-- Kéo thực thể xuống & tắt dần âm thanh
			waitUntil(2.5)
			if entityPart:IsA("BasePart") and repentance.Parent then
				pcall(function()
					TweenService:Create(
						entityPart,
						TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
						{ CFrame = entityPart.CFrame - Vector3.new(0, 50, 0) }
					):Play()
				end)
			end

			if s and s.Parent then
				for _, snd in ipairs(s:GetDescendants()) do
					if snd:IsA("Sound") and not snd:GetAttribute("VolumeIgnore") then
						pcall(function()
							TweenService:Create(
								snd,
								TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
								{ Volume = 0 }
							):Play()
						end)
					end
				end
			end

			waitUntil(6.75)

			-- Bùng sáng & nổ hạt kết thúc
			local glow = handle and handle:FindFirstChild("Glow")
			if glow and glow:IsA("BasePart") then
				pcall(function()
					TweenService:Create(
						glow,
						TweenInfo.new(1),
						{ Size = glow.Size * 3, Transparency = 1 }
					):Play()
				end)
			end
			if pentBright then
				pcall(function()
					TweenService:Create(
						pentBright,
						TweenInfo.new(1),
						{ Brightness = 0, Range = 0 }
					):Play()
				end)
			end
			if handleLight then
				pcall(function()
					TweenService:Create(
						handleLight,
						TweenInfo.new(1),
						{ Brightness = 0, Range = 0 }
					):Play()
				end)
			end

			local explodeParticle = handle and handle:FindFirstChild("ExplodeParticle")
			if explodeParticle and explodeParticle:IsA("ParticleEmitter") then
				pcall(function() explodeParticle:Emit(math.random(20, 30)) end)
			end
			if camShaker then
				pcall(function() camShaker:ShakeOnce(7.5, 7.5, 0.25, 1.5) end)
			end

			if s and s.Parent then
				s:Destroy()
			end
			MeltIceRoom()
			Debris:AddItem(repentance, 5)
		end
	end

	-- DỰ PHÒNG AN TOÀN NẾU ASSET TẢI LỖI
	if not successRitual then
		task.spawn(function()
			local startCF = entityPivot
			local t = 0
			while t < 3 and s and s.Parent do
				t = t + RunService.RenderStepped:Wait()
				s:PivotTo(startCF * CFrame.new(0, t * 1.5, 0) * CFrame.Angles(0, math.rad(t * 300), 0))
			end
			if s and s.Parent then
				s:Destroy()
			end
			MeltIceRoom()
		end)
	end
end

local function CheckCrucifix()
	if not s:GetAttribute("FullySpawned") or s:GetAttribute("BeingBanished") then return end

	local char = plr.Character
	if not char then return end

	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		local name = tool.Name:lower()
		if name:find("crucifix") or name:find("cruxy") then
			local rootPart = char:FindFirstChild("HumanoidRootPart")
			local primaryPart = s.PrimaryPart or entity
			if rootPart and primaryPart then
				local dist = (primaryPart.Position - rootPart.Position).Magnitude
				if dist <= 45 then
					TriggerCrucifixBanish(tool)
				end
			end
		end
	end
end

task.spawn(function()
	while s and s.Parent do
		CheckCrucifix()
		task.wait(0.2)
	end
end)

-- ========================================================

local diedConn

local function setupCharacter(char)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end

	if diedConn then diedConn:Disconnect() end
		diedConn = hum.Died:Connect(function()
		active = false
		TriggerFrostbiteDeathHintOnce()
	end)
end

if plr.Character then
	setupCharacter(plr.Character)
end
plr.CharacterAdded:Connect(setupCharacter)

task.spawn(function()
	while active do
		task.wait(1)
		if not active then break end
		local chr = plr.Character
		if chr then
			local hum = chr:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local isProtected = IsLighterActive(chr)
								if not isProtected and active then
					hum:TakeDamage(5)
					pcall(function()
						local stats = ReplicatedStorage:FindFirstChild("GameStats")
						local playerStat = stats and stats:FindFirstChild("Player_" .. plr.Name)
						if playerStat and playerStat:FindFirstChild("Total") then
							local cause = (FrostbiteDeathConfig.Cause and FrostbiteDeathConfig.Cause ~= "")
								and FrostbiteDeathConfig.Cause
								or "Frostbite"
							playerStat.Total.DeathCause.Value = cause
						end
					end)
					if hum.Health <= 0 then
						active = false
						TriggerFrostbiteDeathHintOnce()
					end
				end
			else
				active = false
			end
		else
			active = false
		end
	end
end)

local cleanedUp = false
local function Cleanup()
	if cleanedUp then return end
	cleanedUp = true
	active = false

	if spawnSoundTween then
		pcall(function() spawnSoundTween:Cancel() end)
	end

	if introShake then
		pcall(function() introShake:StartFadeOut(1) end)
	end

	if shakeConnection then
		shakeConnection:Disconnect()
		shakeConnection = nil
	end

	if freezeShake then pcall(function() freezeShake:StartFadeOut(15) end) end

	if diedConn then diedConn:Disconnect() end

	if not _G.FrostbiteAchievementGotten then
		_G.FrostbiteAchievementGotten = true
		task.spawn(function()
			local success, achievementGiver = pcall(function()
				return loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()
			end)
			if success and achievementGiver then
				achievementGiver({
					Title = "Freezing..",
					Desc = "So Cold...",
					Reason = "Encounter Frostbite",
					Image = "rbxassetid://0"
				})
			end
		end)
	end

	local des
	pcall(function()
		if entity and entity.Parent and not s:GetAttribute("BeingBanished") then
			if entity:FindFirstChild("Ambience") then entity.Ambience:Stop() end
			if entity:FindFirstChild("AmbienceFar") then entity.AmbienceFar:Stop() end
			if entity:FindFirstChild("Frostbite_ActiveSound") then entity.Frostbite_ActiveSound:Stop() end
			if freezeShake then freezeShake:StartFadeOut(15) end
			if introShake then introShake:StartFadeOut(1) end

			des = Instance.new("Sound")
			des.SoundId = "rbxassetid://111715441853991"
			des.Looped = false
			des.Volume = 0.8
			des.Parent = SoundService
			des:Play()

			Debris:AddItem(des, 6)
		end
	end)

	pcall(function()
		if attachment then
			for _, name in ipairs({ "face", "BlackTrail", "Heylois" }) do
				if attachment:FindFirstChild(name) then attachment[name].Enabled = false end
			end
		end
	end)

	pcall(function()
		if partEmitter then
			partEmitter.Enabled = false
		end
		local frostPart = entity:FindFirstChild("Part") or entity:FindFirstChild("part")
		if frostPart then
			for _, particle in ipairs(frostPart:GetDescendants()) do
				if particle:IsA("ParticleEmitter") then
					particle.Enabled = false
				end
			end
		end
	end)

	if des and des.IsLoaded then
		des.Ended:Wait()
	else
		task.wait(3)
	end

	if attachment then
		for _, name in ipairs({ "BlackTrai3l", "BlackTrai2l", "smoke" }) do
			if attachment:FindFirstChild(name) then attachment[name].Enabled = false end
		end
	end

	task.wait(2)

	pcall(function()
		if s and s.Parent then s:Destroy() end
	end)

	-- Chỉ bắt đầu làm ấm/tan hiệu ứng khi thực thể biến mất
	task.spawn(MeltIceRoom)

	if frost and not isRemake then
		local tweenOut = TweenService:Create(frost, TweenInfo.new(7), {
			TintColor = Color3.fromRGB(255, 255, 255),
			Saturation = 0,
			Contrast = 0
		})
		tweenOut:Play()
		tweenOut.Completed:Connect(function()
			if frost then frost:Destroy() end
		end)
	end
end

local latestRoomVal = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom", 10)
local roomConnection
if latestRoomVal then
	roomConnection = latestRoomVal.Changed:Connect(function()
		if roomConnection then
			roomConnection:Disconnect()
			roomConnection = nil
		end
		Cleanup()
	end)
end

if plr.Character then
	local hum = plr.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			if roomConnection then
				roomConnection:Disconnect()
				roomConnection = nil
			end
			Cleanup()
		end)
	end
end
