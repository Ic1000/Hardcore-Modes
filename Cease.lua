local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local env = (getgenv and getgenv()) or _G
local isRemake = (env.HardcoreRemake == true) or (_G.HardcoreRemake == true) or (env.SelectedMode == "Remake")
if _G.CeaseAchivement == nil then
_G.CeaseAchivement = false
end

local ROOT = "https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main"

local function loadCustomInstance(pathOrId: string): Instance?
	if typeof(pathOrId) ~= "string" or pathOrId == "" then
		return nil
	end

	if LoadCustomInstance then
		local ok, inst = pcall(LoadCustomInstance, pathOrId)
		if ok and typeof(inst) == "Instance" then
			return inst
		end
	end

	if string.find(pathOrId, "http", 1, true) == 1 then
		local fileName = "cease_asset_" .. tostring(#pathOrId) .. "_" .. tostring(os.clock()):gsub("%.", "") .. ".rbxm"
		if isfile and writefile and (getcustomasset or getsynasset) then
			local okWrite = pcall(function()
				writefile(fileName, game:HttpGet(pathOrId))
			end)
			if okWrite and isfile(fileName) then
				local okAsset, assetId = pcall(getcustomasset or getsynasset, fileName)
				if okAsset and assetId then
					local okObj, objs = pcall(function()
						return game:GetObjects(assetId)
					end)
					if okObj and objs and objs[1] then
						return objs[1]
					end
				end
			end
		end
		return nil
	end

	local assetIdStr = pathOrId
	if not string.find(assetIdStr, "rbxassetid://", 1, true) then
		assetIdStr = "rbxassetid://" .. assetIdStr
	end

	local ok, objs = pcall(function()
		return game:GetObjects(assetIdStr)
	end)
	if ok and objs and objs[1] then
		return objs[1]
	end
	return nil
end

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local currentRooms = Workspace:WaitForChild("CurrentRooms") :: Folder
local remotesFolder = ReplicatedStorage:WaitForChild("RemotesFolder") :: Folder
local gameStats = ReplicatedStorage:WaitForChild("GameStats") :: Folder
local gameData = ReplicatedStorage:WaitForChild("GameData", 10) :: Folder

local function getMainGame()
	local mainUI = playerGui:FindFirstChild("MainUI")
	local initiator = mainUI and mainUI:FindFirstChild("Initiator")
	local mainGameMod = initiator and initiator:FindFirstChild("Main_Game")
	if mainGameMod and mainGameMod:IsA("ModuleScript") then
		local ok, mod = pcall(require, mainGameMod)
		if ok and typeof(mod) == "table" then
			return mod
		end
	end
	return {}
end

local mainGame = getMainGame()
local camShakerModule
pcall(function()
	camShakerModule = require(ReplicatedStorage:WaitForChild("CameraShaker", 5))
end)

local repentanceAsset = loadCustomInstance(ROOT .. "/Assets/Repentance.rbxm")

local crucifixTypes = {
	["guiding"] = { Color = Color3.fromRGB(137, 207, 255) },
	["curious"] = { Color = Color3.fromRGB(255, 227, 137) },
}

local deathTypes = {
	["Yellow"] = { "yellow", "curious" },
	["Blue"] = { "blue", "guiding" },
}

local ceaseConfig = {
	Name = "Cease",
	Asset = "rbxassetid://12262854624",
	HeightOffset = 3,
	MoveSpeed = env.FasterTrouble and 100 or 40,
	DamageRange = 40,
	Crucifix = {
		Enabled = true,
		Range = 40,
		Type = "Guiding",
		Resist = false,
	},
		Death = {
		Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
		AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious (bị liệt nếu Type ~= "Auto")
		CounterKey = "Cease",
		Limit = nil, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
		Hints = {
			"You just died to Cease...",
			"It sees through movement and can see anyone through a wardrobe.",
			"Maybe don't hide?",
			"I hope to see you here again.",
		},
		GuidingHints = {
			[1] = {
				"You just died to Cease...",
				"It sees through movement and can see anyone through a wardrobe.",
				"Stop moving completely as it passes—do not hide.",
			},
			[2] = {
				"Cease caught you again.",
				"Keep your hands off movement keys until the room clears.",
				"Hiding won't protect you if you're still moving.",
			},
		},
		CuriousHints = {
			[1] = {
				"Cease recorded movement within its range.",
				"Wardrobes do not block its detection while you move.",
				"Remain completely still next time to observe.",
			},
			[2] = {
				"The same outcome occurred with Cease.",
				"Any slight movement or hiding shuffle triggers it.",
				"Pause all movement until it passes.",
			},
		},
		Cause = "Cease",
	},
}

local lavenderColor = Color3.new(0.454902, 0.529412, 1)
local lightTweenInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function ensureNodes(roomInstance: Instance?)
	if not roomInstance then
		return
	end
	for _, desc in ipairs(roomInstance:GetDescendants()) do
		if desc:IsA("Folder") and desc.Name == "PathfindNodes" then
			if desc.Parent and not desc.Parent:FindFirstChild("Nodes") then
				local nodesClone = desc:Clone()
				nodesClone.Name = "Nodes"
				nodesClone.Parent = desc.Parent
			end
		end
	end
end

for _, room in ipairs(currentRooms:GetChildren()) do
	ensureNodes(room)
end

currentRooms.ChildAdded:Connect(function(child)
	task.wait(0.2)
	ensureNodes(child)
end)

local function setupModelCollisionListener(model: Instance?)
	if not model then
		return
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.CanCollide = false
			desc.CanTouch = false
			desc.CanQuery = false
		end
	end
end

local function changeLightColors()
	for _, room in ipairs(currentRooms:GetChildren()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("Light") then
				TweenService:Create(desc, lightTweenInfo, { Color = lavenderColor }):Play()
			elseif desc:IsA("BasePart") and (desc.Name == "Light" or desc.Name == "Neon" or desc.Name == "Bulb") then
				TweenService:Create(desc, lightTweenInfo, { Color = lavenderColor }):Play()
			end
		end
	end
end

local function applyCeaseFreeze(room: Instance?)
	if isRemake or not room or not room:IsA("Instance") then
		return
	end
	if room:GetAttribute("CeaseFroze") then
		return
	end
	room:SetAttribute("CeaseFroze", true)

	task.spawn(function()
		local originalParts = {}
		local disabledPrompts = {}
		local frostColor = Color3.fromRGB(155, 215, 255)
		local meltTime = 10
		local meltTweenInfo = TweenInfo.new(meltTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("BasePart")
				and desc.Name ~= "Light"
				and desc.Name ~= "Neon"
				and desc.Name ~= "Bulb"
				and desc.Name ~= "Collision"
			then
				originalParts[desc] = {
					Color = desc.Color,
					Material = desc.Material,
				}
				desc.Color = frostColor
				desc.Material = Enum.Material.Ice
			elseif (desc:IsA("ProximityPrompt") or desc:IsA("ClickDetector")) and desc.Enabled then
				disabledPrompts[desc] = true
				desc.Enabled = false
			end
		end

		for part, orig in pairs(originalParts) do
			if part and part.Parent then
				TweenService:Create(part, meltTweenInfo, { Color = orig.Color }):Play()
			end
		end

		task.wait(meltTime)

		for part, orig in pairs(originalParts) do
			if part and part.Parent then
				part.Material = orig.Material
			end
		end

		for promptOrClick in pairs(disabledPrompts) do
			if promptOrClick and promptOrClick.Parent then
				promptOrClick.Enabled = true
			end
		end

		if room and room.Parent then
			room:SetAttribute("CeaseFroze", nil)
		end
	end)
end

local function hasEquipped(name: string): (boolean, Tool?)
	local char = localPlayer.Character
	if not char then
		return false, nil
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool and (tool.Name == name or tool:HasTag(name)) then
		return true, tool
	end
	return false, nil
end

local function getCurrentFloorName(): string
	local floorObj = gameData and gameData:FindFirstChild("Floor")
	return floorObj and tostring(floorObj.Value) or ""
end

local function triggerDeathHintsAndCause(deathCfg: any)
	env.CeaseDeathCounts = env.CeaseDeathCounts or {}

	local cfgType = string.lower(tostring((deathCfg and deathCfg.Type) or "Auto"))
	local isAutoType = (cfgType == "auto" or cfgType == "")
	local autoFloorActive = isAutoType and (deathCfg.AutoFloorByGuiding == true)

	local floorLower = string.lower(getCurrentFloorName())
	local isGuidingFloor = (floorLower == "hotel" or floorLower == "mines")

	local style = "Guiding"
	if autoFloorActive then
		style = isGuidingFloor and "Guiding" or "Curious"
	elseif table.find(deathTypes.Yellow, cfgType) then
		style = "Curious"
	elseif table.find(deathTypes.Blue, cfgType) then
		style = "Guiding"
	else
		style = "Guiding"
	end

	local counterKey = (typeof(deathCfg.CounterKey) == "string" and deathCfg.CounterKey ~= "")
		and deathCfg.CounterKey
		or (ceaseConfig.Name ~= "" and ceaseConfig.Name or "Cease")

	local rawCount = (env.CeaseDeathCounts[counterKey] or 0) + 1
	env.CeaseDeathCounts[counterKey] = rawCount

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

	if hints and #hints > 0 then
		task.spawn(function()
			local deathGui = playerGui:FindFirstChild("MainUI") and playerGui.MainUI:FindFirstChild("Death")
			if deathGui and not deathGui.Visible then
				deathGui:GetPropertyChangedSignal("Visible"):Wait()
			end

			if firesignal and remotesFolder:FindFirstChild("DeathHint") then
				pcall(function()
					firesignal(remotesFolder.DeathHint.OnClientEvent, hints, colour)
				end)
			end
		end)
	end

	local cause = deathCfg and deathCfg.Cause
	if typeof(cause) == "string" and cause ~= "" then
		pcall(function()
			local pStats = gameStats:FindFirstChild("Player_" .. localPlayer.Name)
			if pStats and pStats:FindFirstChild("Total") and pStats.Total:FindFirstChild("DeathCause") then
				pStats.Total.DeathCause.Value = cause
			end
		end)
	end
end

local function onCrucifiedCallback(entityModel: Model?)
	local model = entityModel or Workspace:FindFirstChild(ceaseConfig.Name)
	if not model then
		return
	end
	local repentSound = model:FindFirstChild("Repent", true)
	if repentSound and repentSound:IsA("Sound") then
		pcall(function()
			repentSound.Parent = SoundService
			repentSound:Play()
			repentSound.Ended:Connect(function()
				if repentSound and repentSound.Parent then
					repentSound:Destroy()
				end
			end)
		end)
	end
end

local function crucifixCease(ceaseModel: Model, anchorPart: BasePart, state: { Banished: boolean, Killed: boolean })
	if not repentanceAsset then
		warn("[Cease Crucifix] Repentance asset not loaded.")
		return
	end

	local char = localPlayer.Character
	local entityPivot = anchorPart:GetPivot()

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local excludeList = { ceaseModel }
	if char then
		table.insert(excludeList, char)
	end
	rayParams.FilterDescendantsInstances = excludeList

	local groundResult = Workspace:Raycast(entityPivot.Position, Vector3.new(0, -1000, 0), rayParams)
	if not groundResult then
		return
	end

	state.Banished = true
	ceaseModel:SetAttribute("BeingBanished", true)
	ceaseModel:SetAttribute("Paused", true)
	task.spawn(onCrucifiedCallback, ceaseModel)

	local resist = ceaseConfig.Crucifix.Resist == true
	local activeMainGame = getMainGame()
	local shaker = (activeMainGame and activeMainGame.camShaker) or (mainGame and mainGame.camShaker)
	local activeShake = shaker and shaker:StartShake(5, 20, 2, Vector3.zero)

	local repentance = repentanceAsset:Clone()
	local crucifix = repentance:FindFirstChild("Crucifix")
	local handle = crucifix and crucifix:FindFirstChild("Handle")
	local pentagram = repentance:FindFirstChild("Pentagram")
	local entityPart = repentance:FindFirstChild("Entity")

	if not (crucifix and handle and pentagram and entityPart) then
		repentance:Destroy()
		state.Banished = false
		ceaseModel:SetAttribute("BeingBanished", false)
		ceaseModel:SetAttribute("Paused", false)
		return
	end

	local sound = handle:FindFirstChild(resist and "SoundFail" or "Sound")

	repentance:PivotTo(CFrame.new(groundResult.Position))
	if char then
		crucifix:PivotTo(char:GetPivot())
	end
	entityPart.CFrame = entityPivot
	repentance.Parent = Workspace

	if sound and sound:IsA("Sound") then
		sound:Play()
	end

	local function waitUntil(t: number)
		if not (sound and sound:IsA("Sound")) then
			task.wait(math.max(t, 0.1))
			return
		end
		repeat
			RunService.RenderStepped:Wait()
		until sound.TimePosition >= t or not sound.Playing or not repentance.Parent
	end

	local function fadeOut()
		for _, v in ipairs(pentagram:GetChildren()) do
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

	local typeKey = string.lower(tostring(ceaseConfig.Crucifix.Type or "guiding"))
	local typeData = crucifixTypes[typeKey] or crucifixTypes.guiding
	local color = typeData.Color

	for _, v in next, repentance:QueryDescendants(".GiveMeColor") do
		if v:IsA("Light") or v:IsA("BasePart") then
			v.Color = color
		elseif v:IsA("ParticleEmitter") or v:IsA("Beam") then
			v.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(1, color),
			})
		end
	end

	task.spawn(function()
		if not resist then
			while entityPart.Parent and ceaseModel.Parent do
				ceaseModel:PivotTo(entityPart.CFrame)
				RunService.RenderStepped:Wait()
			end
			if ceaseModel.Parent then
				ceaseModel:Destroy()
			end
		end
	end)

	if pentagram:FindFirstChild("Circle") then
		TweenService:Create(
			pentagram.Circle,
			TweenInfo.new(2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ CFrame = pentagram.Circle.CFrame - Vector3.new(0, 25, 0) }
		):Play()
		task.delay(2, function()
			if pentagram.Circle and pentagram.Circle.Parent then
				pentagram.Circle:Destroy()
			end
		end)
	end

	local currentChar = localPlayer.Character
	if currentChar and handle:FindFirstChild("BodyPosition") then
		handle.BodyPosition.Position = (currentChar:GetPivot() * CFrame.new(1, 4, -6)).Position
	end

	if handle:FindFirstChild("BodyAngularVelocity") then
		TweenService:Create(
			handle.BodyAngularVelocity,
			TweenInfo.new(4, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
			{ AngularVelocity = Vector3.new(0, 40, 0) }
		):Play()
	end

	task.delay(3, function()
		if handle and handle:FindFirstChild("Shards") then
			for _, shard in next, handle.Shards:GetChildren() do
				shard.CollisionGroup = "NoPlayer"
				shard.CanCollide = true
				if shard:FindFirstChild("Weld") then
					shard.Weld:Destroy()
				end
				shard.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end)

	if not resist then
		TweenService:Create(
			entityPart,
			TweenInfo.new(3, Enum.EasingStyle.Elastic, Enum.EasingDirection.In),
			{ CFrame = entityPart.CFrame + Vector3.new(0, 2, 0) }
		):Play()
	end

	task.spawn(function()
		waitUntil(2.625)

		if pentagram:FindFirstChild("Base") and pentagram.Base:FindFirstChild("LightAttach") and pentagram.Base.LightAttach:FindFirstChild("LightBright") then
			TweenService:Create(
				pentagram.Base.LightAttach.LightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 5, Range = 40 }
			):Play()
		end
		if handle:FindFirstChild("Light") then
			TweenService:Create(
				handle.Light,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 11.25, Range = 30 }
			):Play()
		end

		task.wait(1.5)

		if pentagram:FindFirstChild("Base") and pentagram.Base:FindFirstChild("LightAttach") and pentagram.Base.LightAttach:FindFirstChild("LightBright") then
			TweenService:Create(
				pentagram.Base.LightAttach.LightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0 }
			):Play()
		end
		if handle:FindFirstChild("Light") then
			TweenService:Create(
				handle.Light,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0 }
			):Play()
		end

		if not resist then
			if handle:FindFirstChild("Light") then
				TweenService:Create(
					handle.Light,
					TweenInfo.new(1, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
					{ Brightness = 15, Range = 40 }
				):Play()
			end
			if activeShake then
				activeShake:StartFadeOut(3)
			end
			fadeOut()
			if handle:FindFirstChild("BodyAngularVelocity") then
				TweenService:Create(
					handle.BodyAngularVelocity,
					TweenInfo.new(3, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
					{ AngularVelocity = Vector3.zero }
				):Play()
			end
		end
	end)

	if not resist then
		waitUntil(2.5)
		TweenService:Create(
			entityPart,
			TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ CFrame = entityPart.CFrame - Vector3.new(0, 50, 0) }
		):Play()

		for _, s in next, ceaseModel:QueryDescendants("Sound") do
			if s:GetAttribute("VolumeIgnore") then
				continue
			end
			TweenService:Create(
				s,
				TweenInfo.new(3, Enum.EasingStyle.Back, Enum.EasingDirection.In),
				{ Volume = 0 }
			):Play()
		end

		waitUntil(6.75)
	else
		waitUntil(4)
		if handle:FindFirstChild("BodyAngularVelocity") then
			TweenService:Create(
				handle.BodyAngularVelocity,
				TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ AngularVelocity = Vector3.zero }
			):Play()
		end
		if pentagram:FindFirstChild("Base") and pentagram.Base:FindFirstChild("LightAttach") and pentagram.Base.LightAttach:FindFirstChild("LightBright") then
			TweenService:Create(
				pentagram.Base.LightAttach.LightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }
			):Play()
		end
		if handle:FindFirstChild("Light") then
			TweenService:Create(
				handle.Light,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }
			):Play()
		end
		if activeShake then
			activeShake:StartFadeOut(3)
		end

		task.spawn(function()
			local colorVal = Instance.new("Color3Value")
			colorVal.Value = color
			local tween = TweenService:Create(colorVal, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
				Value = Color3.fromRGB(255, 116, 130),
			})
			tween:Play()
			while tween.PlaybackState == Enum.PlaybackState.Playing do
				for _, d in next, repentance:GetDescendants() do
					if d.ClassName == "Beam" then
						d.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, colorVal.Value),
							ColorSequenceKeypoint.new(1, colorVal.Value),
						})
					elseif d.Name == "Glow" then
						d.Color = colorVal.Value
					end
				end
				task.wait()
			end
			colorVal:Destroy()
		end)

		waitUntil(9.625)
	end

	if handle:FindFirstChild("Glow") then
		TweenService:Create(handle.Glow, TweenInfo.new(1), {
			Size = handle.Glow.Size * 3,
			Transparency = 1,
		}):Play()
	end
	if pentagram:FindFirstChild("Base") and pentagram.Base:FindFirstChild("LightAttach") and pentagram.Base.LightAttach:FindFirstChild("LightBright") then
		TweenService:Create(pentagram.Base.LightAttach.LightBright, TweenInfo.new(1), {
			Brightness = 0,
			Range = 0,
		}):Play()
	end
	if handle:FindFirstChild("Light") then
		TweenService:Create(handle.Light, TweenInfo.new(1), {
			Brightness = 0,
			Range = 0,
		}):Play()
	end

	if not resist then
		if handle:FindFirstChild("ExplodeParticle") and handle.ExplodeParticle:IsA("ParticleEmitter") then
			handle.ExplodeParticle:Emit(math.random(20, 30))
		end
		if shaker then
			shaker:ShakeOnce(7.5, 7.5, 0.25, 1.5)
		end
	else
		state.Banished = false
		ceaseModel:SetAttribute("BeingBanished", false)
		ceaseModel:SetAttribute("Paused", false)
		fadeOut()
	end

	task.delay(5, function()
		if repentance and repentance.Parent then
			repentance:Destroy()
		end
	end)
end

local function giveCeaseAchievement()
	if _G.CeaseAchivement then
		return
	end
	_G.CeaseAchivement = true

	task.spawn(function()
		local ok, achievementGiver = pcall(function()
			return loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()
		end)
		if ok and type(achievementGiver) == "function" then
			pcall(function()
				achievementGiver({
					Title = "Stop...",
					Desc = "i don't want a noise.",
					Reason = "Survive Cease.",
					Image = "rbxassetid://104367200417966",
				})
			end)
		end
	end)
end

local function spawnCease()
	if Workspace:FindFirstChild("SeekMovingNewClone") or currentRooms:FindFirstChild("50") then
		warn("[Cease] Cannot spawn during Seek chase or Door 50 Figure room.")
		return
	end

	local ceaseModel = loadCustomInstance(ceaseConfig.Asset)
	if not ceaseModel or not ceaseModel:IsA("Model") then
		warn("[Cease] Failed to load Cease model asset:", tostring(ceaseConfig.Asset))
		return
	end

	ceaseModel.Name = ceaseConfig.Name
	local anchorPart = ceaseModel.PrimaryPart or ceaseModel:FindFirstChildWhichIsA("BasePart", true)
	if not anchorPart then
		warn("[Cease] No BasePart found inside Cease model.")
		ceaseModel:Destroy()
		return
	end

	ceaseModel.PrimaryPart = anchorPart
	anchorPart.Anchored = true
	anchorPart.CanCollide = false
	setupModelCollisionListener(ceaseModel)

	for _, desc in ipairs(ceaseModel:GetDescendants()) do
		if desc:IsA("ParticleEmitter") or desc:IsA("PointLight") or desc:IsA("Beam") then
			desc.Enabled = true
		end
	end

	local latestRoomNum = (gameData and gameData:FindFirstChild("LatestRoom") and gameData.LatestRoom.Value) or 0
	local startRoomIndex = latestRoomNum
	for i = 1, latestRoomNum do
		if currentRooms:FindFirstChild(tostring(i)) then
			startRoomIndex = i
			break
		end
	end

	local heightOffsetVec = Vector3.new(0, ceaseConfig.HeightOffset, 0)
	local startRoom = currentRooms:FindFirstChild(tostring(startRoomIndex))
	if startRoom then
		ensureNodes(startRoom)
		if startRoom:FindFirstChild("RoomEntrance") and startRoom.RoomEntrance:IsA("BasePart") then
			ceaseModel:PivotTo(startRoom.RoomEntrance.CFrame + heightOffsetVec)
		else
			local nodes = startRoom:FindFirstChild("Nodes")
			if nodes and nodes:FindFirstChild("1") and nodes["1"]:IsA("BasePart") then
				ceaseModel:PivotTo(nodes["1"].CFrame + heightOffsetVec)
			end
		end
	end

	ceaseModel.Parent = Workspace
	changeLightColors()
	-- Ngay sau changeLightColors() lúc mới spawn:
applyCeaseFreeze(startRoom)

		local activeMainGame = getMainGame()
	local camShake = (activeMainGame and activeMainGame.camShaker) or (mainGame and mainGame.camShaker)
	if camShake and camShake.ShakeOnce then
		camShake:ShakeOnce(6, 20, 0.2, 2)
	end

	if anchorPart:FindFirstChild("Silence") and anchorPart.Silence:IsA("Sound") then
		anchorPart.Silence:Play()
	end
	if anchorPart:FindFirstChild("Rush") and anchorPart.Rush:IsA("Sound") then
		anchorPart.Rush.Volume = 10
		anchorPart.Rush.RollOffMinDistance = 2
		anchorPart.Rush.RollOffMaxDistance = 150
		anchorPart.Rush.Pitch = 0.1
		anchorPart.Rush:Play()
		TweenService:Create(anchorPart.Rush, TweenInfo.new(6), { Volume = 0.8 }):Play()
	end

	local state = {
		Banished = false,
		Killed = false,
	}
	local alreadyDetected = false

	local function canSeeCharacter(character: Model, maxDistance: number): boolean
		if alreadyDetected or not character or not character:FindFirstChild("HumanoidRootPart") then
			return false
		end
		local origin = anchorPart.Position
		local targetPos = character.HumanoidRootPart.Position
		local delta = targetPos - origin
		if delta.Magnitude == 0 or delta.Magnitude > maxDistance then
			return false
		end

		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { ceaseModel, character }

		local rayResult = Workspace:Raycast(origin, delta.Unit * maxDistance, rayParams)
		if rayResult == nil then
			alreadyDetected = true
			return true
		end
		return false
	end

	task.spawn(function()
		task.wait(3)

		while anchorPart and anchorPart.Parent and ceaseModel.Parent and not state.Killed do
			task.wait(0.2)
			if state.Banished or ceaseModel:GetAttribute("BeingBanished") or ceaseModel:GetAttribute("Paused") then
				continue
			end

			local character = localPlayer.Character
			local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
			local hrp = character and character:FindFirstChild("HumanoidRootPart")

			if humanoid and hrp and humanoid.Health > 0 then
				local distToPlayer = (anchorPart.Position - hrp.Position).Magnitude
				if camShake and distToPlayer < 80 then
					camShake:ShakeOnce(6, 66, 0, 2, 1, 6)
				end

				-- Check Crucifix trước khi bắt người chơi
				if ceaseConfig.Crucifix.Enabled and distToPlayer <= ceaseConfig.Crucifix.Range then
					local hasTool, tool = hasEquipped("Crucifix")
					if hasTool and tool then
						tool:Destroy()
						crucifixCease(ceaseModel, anchorPart, state)
						break
					end
				end

				-- Cơ chế check di chuyển (MoveDirection) kết hợp nấp hoặc tầm nhìn
				local isMoving = humanoid.MoveDirection.Magnitude > 0.05
				if isMoving and distToPlayer <= ceaseConfig.DamageRange then
					if character:GetAttribute("Hiding") == true or canSeeCharacter(character, ceaseConfig.DamageRange) then
												state.Killed = true

						if anchorPart:FindFirstChild("Rush") and anchorPart.Rush:IsA("Sound") then
							anchorPart.Rush:Stop()
						end

						if replicatesignal and typeof(localPlayer.Kill) == "Instance" then
							pcall(function()
								replicatesignal(localPlayer.Kill)
							end)
						elseif humanoid then
							humanoid.Health = 0
						end

						triggerDeathHintsAndCause(ceaseConfig.Death)						
						break
					end
				end
			end
		end
	end)

	local currentLatestRoom = (gameData and gameData:FindFirstChild("LatestRoom") and gameData.LatestRoom.Value) or startRoomIndex
	for roomIdx = startRoomIndex, currentLatestRoom do
		if state.Killed or state.Banished or not ceaseModel.Parent then
			break
		end

		local room = currentRooms:FindFirstChild(tostring(roomIdx))

-- Bên trong vòng lặp for roomIdx = startRoomIndex, currentLatestRoom do:
if room then
	ensureNodes(room)
	changeLightColors()
	applyCeaseFreeze(room)
	setupModelCollisionListener(ceaseModel)

			local nodes = room:FindFirstChild("Nodes")
			if nodes and #nodes:GetChildren() > 0 then
				for nodeIdx = 1, #nodes:GetChildren() do
					if state.Killed or state.Banished or not ceaseModel.Parent then
						break
					end
					local node = nodes:FindFirstChild(tostring(nodeIdx))
					if node and node:IsA("BasePart") then
						local dist = (anchorPart.Position - node.Position).Magnitude
						local duration = math.max(dist / ceaseConfig.MoveSpeed, 0.05)
						local moveTween = TweenService:Create(
							anchorPart,
							TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
							{ CFrame = node.CFrame + heightOffsetVec }
						)
						moveTween:Play()
						moveTween.Completed:Wait()
					end
				end
			elseif room:FindFirstChild("RoomExit") and room.RoomExit:IsA("BasePart") then
				if not (state.Killed or state.Banished or not ceaseModel.Parent) then
					local dist = (anchorPart.Position - room.RoomExit.Position).Magnitude
					local duration = math.max(dist / ceaseConfig.MoveSpeed, 0.05)
					local moveTween = TweenService:Create(
						anchorPart,
						TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
						{ CFrame = room.RoomExit.CFrame + heightOffsetVec }
					)
					moveTween:Play()
					moveTween.Completed:Wait()
				end
			end
		end
	end

		if not state.Banished and ceaseModel.Parent then
		pcall(function()
			local latestVal = (gameData and gameData:FindFirstChild("LatestRoom") and gameData.LatestRoom.Value)
			if latestVal then
				local latestRoomModel = currentRooms:FindFirstChild(tostring(latestVal))
				if latestRoomModel and latestRoomModel:FindFirstChild("Door") and latestRoomModel.Door:FindFirstChild("ClientOpen") then
					latestRoomModel.Door.ClientOpen:FireServer()
				end
			end
		end)

		local char = localPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		if not state.Killed and hum and hum.Health > 0 then
			giveCeaseAchievement()
		end

		anchorPart.Anchored = false
		anchorPart.CanCollide = false
		task.wait(2)
		Debris:AddItem(ceaseModel, 1)
	end
end

spawnCease()
