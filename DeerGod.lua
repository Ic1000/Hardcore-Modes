-- ========================================================
--     DEER GOD - FIXED CHASE + FASTER TROUBLE CHASE BOOST
--     (Standalone: Full Flicker & Shatter All Rooms)
-- ========================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local HumanoidRootPart = character:WaitForChild("HumanoidRootPart")

player.CharacterAdded:Connect(function(newChar)
	character = newChar
	HumanoidRootPart = newChar:WaitForChild("HumanoidRootPart", 10)
end)

-- Check phòng hợp lệ
if Workspace.CurrentRooms:FindFirstChild("50")
	or Workspace.CurrentRooms:FindFirstChild("100")
	or ReplicatedStorage.GameData.LatestRoom.Value == 6 then
	repeat task.wait() until not Workspace.CurrentRooms:FindFirstChild("50")
		and not Workspace.CurrentRooms:FindFirstChild("100")
		and not (ReplicatedStorage.GameData.LatestRoom.Value == 6)
end

local hit = false
local isDeactivated = false
local isBanishing = false
local crucifixFailed = false
local lookDamageEnabled = true
local damageEnabled = true
local isChasingPlayer = false
local currentTween = nil
local chaseStepConnection = nil
local roomLightConnections = {}
local shatteredRooms = {}

local Floor = ReplicatedStorage.GameData.Floor
local isRetro = (Floor.Value == "Retro")

local env = (getgenv and getgenv()) or _G
local isFasterTrouble = (env.FasterTrouble == true) or (_G.FasterTrouble == true)
local patrolSpeed = isFasterTrouble and 17 or 14
if isRetro then
	patrolSpeed = patrolSpeed * 2
end

local baseChaseSpeed = 16
local fasterTroubleChaseMultiplier = 1.5
local chaseSpeed = isFasterTrouble and (baseChaseSpeed * fasterTroubleChaseMultiplier) or baseChaseSpeed

-- \\ Lighting / Flicker / Shatter Module (tách từ spawner) // --
local PlayerGui = player:WaitForChild("PlayerGui")
local mainGameModule = PlayerGui:WaitForChild("MainUI", 5)
	and PlayerGui.MainUI:FindFirstChild("Initiator")
	and PlayerGui.MainUI.Initiator:FindFirstChild("Main_Game")

local Module_Events = nil
pcall(function()
	local modScript = ReplicatedStorage:FindFirstChild("ModulesClient")
		and ReplicatedStorage.ModulesClient:FindFirstChild("Module_Events")
	if modScript then
		Module_Events = require(modScript)
	end
end)

local Main_Game = {}
pcall(function()
	if mainGameModule then
		Main_Game = require(mainGameModule)
	end
end)

local AmbientStorage = {}

local function GetRoomAmbient(room)
	return room:GetAttribute("AmbientOriginal")
		or room:GetAttribute("Ambient")
		or Color3.fromRGB(67, 51, 56)
end

local function CacheRoomAmbient(room)
	if room and room:IsA("Model") and not AmbientStorage[room] then
		AmbientStorage[room] = GetRoomAmbient(room)
	end
end

local function GetSortedRooms()
	local rooms = Workspace.CurrentRooms:GetChildren()
	table.sort(rooms, function(a, b)
		local numA = tonumber(a.Name) or 0
		local numB = tonumber(b.Name) or 0
		return numA < numB
	end)
	return rooms
end

local function FlickerRoomLights(room, duration)
	if not room or not room.Parent then return end
	CacheRoomAmbient(room)
	if Module_Events and type(Module_Events.flicker) == "function" then
		pcall(Module_Events.flicker, room, duration or 69)
	end
end

local function ShatterRoomLights(room)
	if not room or not room.Parent or shatteredRooms[room] then return end
	shatteredRooms[room] = true
	CacheRoomAmbient(room)

	if Module_Events and type(Module_Events.shatter) == "function" then
		pcall(Module_Events.shatter, room)
	end

	-- Fallback phá đèn trực tiếp nếu room không bị Module_Events xử lý hết
	for _, desc in ipairs(room:GetDescendants()) do
		if desc:IsA("Model") and (desc.Name == "LightStand" or desc.Name == "Chandelier") then
			desc:SetAttribute("Shattered", true)
			local neon = desc:FindFirstChild("Neon", true)
			if neon and neon:IsA("BasePart") then
				neon.Transparency = 1
			end
			for _, sub in ipairs(desc:GetDescendants()) do
				if sub:IsA("Light") then
					if sub:GetAttribute("OGBrightness") == nil then
						sub:SetAttribute("OGBrightness", sub.Brightness)
					end
					sub.Brightness = 0
					sub.Enabled = false
				elseif sub:IsA("Sound") and sub.Name == "Break" then
					pcall(function() sub:Play() end)
				end
			end
		end
	end
end

local function FixRoomLights(room)
	if not room or not room.Parent then return end
	local roomEntrance = room:FindFirstChild("RoomEntrance")
	if not roomEntrance then return end

	local camera = Workspace.CurrentCamera
	if camera then
		for _, c in ipairs(camera:GetChildren()) do
			if c.Name == "Piece" then
				c:Destroy()
			end
		end
	end

	if Module_Events and type(Module_Events.toggle) == "function" then
		pcall(Module_Events.toggle, room, true, AmbientStorage[room])
	end

	for _, v in ipairs(room:GetDescendants()) do
		if v:IsA("Model") and (v.Name == "LightStand" or v.Name == "Chandelier") and v:GetAttribute("Shattered") then
			local primary = v.PrimaryPart or v:FindFirstChildWhichIsA("BasePart", true)
			local dist = primary and (roomEntrance.Position - primary.Position).Magnitude or 0
			task.delay(dist / 150, function()
				local neon = v:FindFirstChild("Neon", true)
				for _, d in ipairs(v:GetDescendants()) do
					if d:IsA("Light") then
						d.Enabled = true
						TweenService:Create(d, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
							Brightness = d:GetAttribute("OGBrightness") or 1
						}):Play()
					elseif d:IsA("Sound") then
						TweenService:Create(d, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
							Volume = d:GetAttribute("OGVolume") or 1
						}):Play()
					end
				end
				if neon and neon:IsA("BasePart") then
					neon.Transparency = 0.2
					neon.Material = Enum.Material.Neon
				end
				v:SetAttribute("Shattered", nil)
			end)
		end
	end
end

local lastEnteredDeerRoomIndex = -1
local lastLightingCheck = 0

local function GetDeerRoomAtPosition(pos)
	if not pos then return nil end
	local roomsFolder = Workspace:FindFirstChild("CurrentRooms")
	if not roomsFolder then return nil end

	-- Ưu tiên raycast trúng trực tiếp phần hình học của phòng
	local whitelist = {}
	for _, room in ipairs(roomsFolder:GetChildren()) do
		if room:IsA("Model") then
			table.insert(whitelist, room)
		end
	end

	if #whitelist > 0 then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = whitelist
		local hitRay = Workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -120, 0), params)
		if hitRay and hitRay.Instance then
			local cur = hitRay.Instance
			while cur and cur.Parent ~= roomsFolder do
				cur = cur.Parent
			end
			if cur and cur.Parent == roomsFolder then
				return cur
			end
		end
	end

	-- Fallback theo khoảng cách tới RoomEntrance/RoomExit nếu raycast hụt
	local bestRoom, bestDist = nil, math.huge
	for _, room in ipairs(roomsFolder:GetChildren()) do
		local anchor = room:FindFirstChild("RoomEntrance") or room:FindFirstChild("RoomExit")
		if anchor and anchor:IsA("BasePart") then
			local d = (anchor.Position - pos).Magnitude
			if d < bestDist then
				bestDist = d
				bestRoom = room
			end
		end
	end
	return (bestDist <= 85) and bestRoom or nil
end

local function ProcessDeerRoomLighting(room, flickerDuration, shatterOnEnter)
	if isDeactivated or hit or not room or not room.Parent then return end
	local idx = tonumber(room.Name)
	if not idx or idx < 0 or idx == lastEnteredDeerRoomIndex then return end

	lastEnteredDeerRoomIndex = idx
	CacheRoomAmbient(room)

	if flickerDuration and flickerDuration > 0 then
		task.spawn(FlickerRoomLights, room, flickerDuration)
	end

	-- Giống logic file spawner: phá đèn khi đi qua phòng (mặc định nhường LatestRoom nếu muốn)
	local latestVal = ReplicatedStorage:FindFirstChild("GameData")
		and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
		and tonumber(ReplicatedStorage.GameData.LatestRoom.Value)

	if shatterOnEnter and (not latestVal or idx ~= latestVal or isRetro) then
		ShatterRoomLights(room)
	end
end

local function StartPerRoomDeerLighting(flickerDuration, shatterOnEnter)
	-- Chỉ cache ambient các phòng đang có, KHÔNG shatter hàng loạt
	for _, room in ipairs(GetSortedRooms()) do
		CacheRoomAmbient(room)
	end

	local childAddedConn = Workspace.CurrentRooms.ChildAdded:Connect(function(newRoom)
		if isDeactivated or hit then return end
		CacheRoomAmbient(newRoom)
	end)
	table.insert(roomLightConnections, childAddedConn)

	local stepConn = RunService.Heartbeat:Connect(function()
		if isDeactivated or hit or not ambush or not ambush.Parent then return end
		if tick() - lastLightingCheck < 0.12 then return end
		lastLightingCheck = tick()

		local room = GetDeerRoomAtPosition(ambush.Position)
		if room then
			ProcessDeerRoomLighting(room, flickerDuration, shatterOnEnter)
		end
	end)
	table.insert(roomLightConnections, stepConn)
end

local function StopFullRoomLightingControl()
	for _, conn in ipairs(roomLightConnections) do
		if conn and conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(roomLightConnections)
end

-- Tải Repentance asset
local function LoadRepentanceAsset()
	local ok, inst = pcall(function()
		if typeof(LoadCustomInstance) == "function" then
			return LoadCustomInstance("https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main/Assets/Repentance.rbxm")
		end
		return nil
	end)
	if ok and inst then
		return inst
	end

	local okGet, objs = pcall(function()
		return game:GetObjects("https://github.com/RegularVynixu/DOORS-Entity-Spawner-V2/raw/main/Assets/Repentance.rbxm")
	end)
	if okGet and objs and objs[1] then
		return objs[1]
	end
	return nil
end

local RepentanceTemplate = LoadRepentanceAsset()

local achievementGiver = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()

if getgenv().DeerGodAchievement == nil then
	getgenv().DeerGodAchievement = false
end

local function GiveDeerGodAchievement()
	if not getgenv().DeerGodAchievement then
		getgenv().DeerGodAchievement = true
		pcall(function()
			achievementGiver({
				Title = "Last Chance To Look Away",
				Desc = "Why are you running?",
				Reason = "Survive the rare Entity called Deer God",
				Image = "rbxassetid://114825307168774",
			})
		end)
	end
end

local deerDeathConfig = {
	Type = "Auto",
	AutoFloorByGuiding = true,
	CounterKey = "DeerGod",
	Limit = nil,
	Hints = {
		"Claim has seen you.",
		"It will consume anyone on sight.",
		"Do not look at it directly for too long!",
	},
	GuidingHints = {
		[1] = {
			"Claim has seen you.",
			"It will consume anyone on sight.",
			"Do not look at it directly for too long!",
		},
		[2] = {
			"Deer God found you again.",
			"Break line of sight or hide before its gaze locks on.",
			"Keep moving only when it cannot see you.",
		},
	},
	CuriousHints = {
		[1] = {
			"Deer God registered prolonged eye contact.",
			"Remaining in its direct view escalates the encounter.",
			"Try breaking sightlines sooner next time.",
		},
		[2] = {
			"The same outcome occurred with Deer God.",
			"Watch the angle between your camera and its hitbox.",
			"Adjust your cover timing before it closes in.",
		},
	},
	Cause = "DeerGod",
}

local deerDeathTypes = {
	Yellow = { "yellow", "curious" },
	Blue = { "blue", "guiding" },
}

local function GetDeerFloorName()
	local gameData = ReplicatedStorage:FindFirstChild("GameData")
	local floorObj = gameData and gameData:FindFirstChild("Floor")
	return floorObj and tostring(floorObj.Value) or ""
end

local function ResolveDeerDeathHints(deathCfg)
	env.DeerGodDeathCounts = env.DeerGodDeathCounts or {}

	local cfgType = string.lower(tostring((deathCfg and deathCfg.Type) or "Auto"))
	local isAutoType = (cfgType == "auto" or cfgType == "")
	local autoFloorActive = isAutoType and (deathCfg.AutoFloorByGuiding == true)

	local floorLower = string.lower(GetDeerFloorName())
	local isGuidingFloor = (floorLower == "hotel" or floorLower == "mines")

	local style = "Guiding"
	if autoFloorActive then
		style = isGuidingFloor and "Guiding" or "Curious"
	elseif table.find(deerDeathTypes.Yellow, cfgType) then
		style = "Curious"
	elseif table.find(deerDeathTypes.Blue, cfgType) then
		style = "Guiding"
	else
		style = "Guiding"
	end

	local counterKey = (typeof(deathCfg.CounterKey) == "string" and deathCfg.CounterKey ~= "")
		and deathCfg.CounterKey
		or "DeerGod"

	local rawCount = (env.DeerGodDeathCounts[counterKey] or 0) + 1
	env.DeerGodDeathCounts[counterKey] = rawCount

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

-- Camera Shake Setup
local CameraShaker = require(ReplicatedStorage.CameraShaker)
local camShake = CameraShaker.new(Enum.RenderPriority.Camera.Value, function(cf)
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera.CFrame = Workspace.CurrentCamera.CFrame * cf
	end
end)
camShake:Start()
camShake:Shake(CameraShaker.Presets.Earthquake)

local function LoadModelFlexible(source, cacheName)
	if type(source) ~= "string" or source == "" then
		return nil
	end

	local filePrefix = cacheName or "Custom_Entity_Model"
	local isUrl = source:match("^https?://") ~= nil

	if isUrl then
		local rawUrl = source:gsub("^https://github%.com/([^/]+/[^/]+)/blob/(.+)$", "https://raw.githubusercontent.com/%1/%2")
		if rawUrl:find("raw%.githubusercontent%.com") and not rawUrl:find("?") then
			rawUrl = rawUrl .. "?raw=true"
		end

		local fileName = filePrefix .. ".rbxm"
		if type(writefile) == "function" then
			local ok, body = pcall(function()
				return game:HttpGet(rawUrl)
			end)
			if ok and type(body) == "string" and #body > 0 then
				pcall(writefile, fileName, body)
			end
		end

		local getter = getcustomasset or getsynasset
		if type(getter) == "function" and type(isfile) == "function" then
			local okExists, exists = pcall(isfile, fileName)
			if okExists and exists then
				local okAsset, assetId = pcall(getter, fileName)
				if okAsset and assetId and type(game.GetObjects) == "function" then
					local okObjs, objs = pcall(function()
						return game:GetObjects(assetId)
					end)
					if okObjs and type(objs) == "table" and objs[1] then
						return objs[1]
					end
				end
			end
		end

		if type(game.GetObjects) == "function" then
			local okDirect, objsDirect = pcall(function()
				return game:GetObjects(rawUrl)
			end)
			if okDirect and type(objsDirect) == "table" and objsDirect[1] then
				return objsDirect[1]
			end
		end
		return nil
	end

	local assetId = source:match("^rbxassetid://") and source or ("rbxassetid://" .. source)
	if type(game.GetObjects) == "function" then
		local ok, objs = pcall(function()
			return game:GetObjects(assetId)
		end)
		if ok and type(objs) == "table" and objs[1] then
			return objs[1]
		end
	end

	return nil
end

local function GetGitSound(GithubSnd, SoundName)
	local url = GithubSnd
	local filePath = tostring(SoundName) .. ".mp3"
	local okExists, exists = pcall(function()
		return type(isfile) == "function" and isfile(filePath)
	end)
	if not (okExists and exists) and type(writefile) == "function" then
		pcall(function()
			writefile(filePath, game:HttpGet(url))
		end)
	end
	local sound = Instance.new("Sound")
	pcall(function()
		local getter = getcustomasset or getsynasset
		if type(getter) == "function" then
			sound.SoundId = getter(filePath)
		end
	end)
	return sound
end

-- Load Model Deer God
local source = "rbxassetid://12262883448"
local deer = LoadModelFlexible(source, "DeerGod_Model")
if not deer then return end
deer.Name = "DeerGodModel"
deer.Parent = Workspace
deer.PrimaryPart = deer:FindFirstChildWhichIsA("BasePart")
if not deer.PrimaryPart then return end
deer.PrimaryPart.Anchored = true
deer.PrimaryPart.CanCollide = false
local ambush = deer.PrimaryPart

-- Đặt NGAY SAU: local ambush = deer.PrimaryPart
local flickeredRooms = {}

local function ProcessDeerRoomLighting(room, flickerDuration, shatterOnEnter, allowLatestRoom)
	if isDeactivated or hit or not room or not room.Parent then return end
	local idx = tonumber(room.Name)
	if not idx or idx < 0 then return end

	CacheRoomAmbient(room)

	if flickerDuration and flickerDuration > 0 and not flickeredRooms[room] then
		flickeredRooms[room] = true
		task.spawn(FlickerRoomLights, room, flickerDuration)
	end

	local latestVal = ReplicatedStorage:FindFirstChild("GameData")
		and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
		and tonumber(ReplicatedStorage.GameData.LatestRoom.Value)

	local canShatterLatest = allowLatestRoom or isRetro or (not latestVal) or (idx ~= latestVal)
	if shatterOnEnter and canShatterLatest then
		ShatterRoomLights(room)
	end
end

-- Gọi sau khi đã có `ambush`
StartPerRoomDeerLighting(69, true)

local function GetPlayerHRP()
	local char = player.Character
	if not char or not char.Parent then return nil, nil end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if not hrp or not hrp.Parent then return char, nil end
	return char, hrp
end

local function StopChaseConnection()
	isChasingPlayer = false
	if chaseStepConnection then
		chaseStepConnection:Disconnect()
		chaseStepConnection = nil
	end
end

local function CleanupEntity()
	if isDeactivated then return end
	isDeactivated = true
	StopChaseConnection()
	StopFullRoomLightingControl()

	if currentTween then pcall(function() currentTween:Cancel() end) end

	if deer and deer.Parent then
		pcall(function() deer:Destroy() end)
	end
end

local function GetNearbyDeerRooms()
	local rooms = {}
	local latestVal = ReplicatedStorage:FindFirstChild("GameData")
		and ReplicatedStorage.GameData:FindFirstChild("LatestRoom")
		and tonumber(ReplicatedStorage.GameData.LatestRoom.Value)
	local currentVal = tonumber(player:GetAttribute("CurrentRoom"))
	local centerIndex = latestVal or currentVal

	if type(centerIndex) == "number" then
		for idx = math.max(0, centerIndex - 5), centerIndex + 1 do
			local room = Workspace.CurrentRooms:FindFirstChild(tostring(idx))
			if room then
				table.insert(rooms, room)
			end
		end
	else
		for _, room in ipairs(Workspace.CurrentRooms:GetChildren()) do
			table.insert(rooms, room)
		end
	end

	return rooms
end

local function IsDeerHiddenRetro()
	local char, hrp = GetPlayerHRP()
	if not char then return false end
	if char:GetAttribute("Hiding") == true or player:GetAttribute("Hiding") == true then
		return true
	end
	if not hrp then
		return false
	end

	for _, room in ipairs(GetNearbyDeerRooms()) do
		for _, desc in ipairs(room:GetDescendants()) do
			if desc:IsA("Model") then
				local lower = desc.Name:lower()
				if lower:find("wardrobe")
					or lower:find("closet")
					or lower:find("locker")
					or lower:find("bed")
					or lower:find("cabinet")
					or lower:find("hide")
				then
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

local function CanSeePlayer(maxRange)
	local char, hrp = GetPlayerHRP()
	if not ambush or not ambush.Parent or not hrp or not char then
		return false
	end
	if IsDeerHiddenRetro() then
		return false
	end

	local origin = ambush.Position
	local delta = hrp.Position - origin
	local dist = delta.Magnitude
	if maxRange and dist > maxRange then
		return false
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {deer}

	local result = Workspace:Raycast(origin, delta, rayParams)
	return result and result.Instance and result.Instance:IsDescendantOf(char) or false
end

local reChaseCooldown = 0

local function StartChasePlayer()
	if isChasingPlayer or isDeactivated or hit or isBanishing or IsDeerHiddenRetro() then return end
	if tick() < reChaseCooldown then return end

	isChasingPlayer = true

	if currentTween then
		pcall(function() currentTween:Cancel() end)
		currentTween = nil
	end

	chaseStepConnection = RunService.RenderStepped:Connect(function(dt)
		local _, hrp = GetPlayerHRP()
		if isDeactivated or hit or not ambush or not ambush.Parent or not hrp then
			StopChaseConnection()
			return
		end

		if isBanishing then
			StopChaseConnection()
			return
		end

		if IsDeerHiddenRetro() then
			reChaseCooldown = tick() + 1.0
			StopChaseConnection()
			return
		end

		local currentPos = ambush.Position
		local targetPos = hrp.Position
		local diff = targetPos - currentPos
		local dist = diff.Magnitude

		if dist > 0.5 then
			local stepDist = math.min(chaseSpeed * math.min(dt, 0.1), dist)
			local nextPos = currentPos + diff.Unit * stepDist
			local lookAtPos = Vector3.new(targetPos.X, nextPos.Y, targetPos.Z)
			if (lookAtPos - nextPos).Magnitude > 0.001 then
				ambush.CFrame = CFrame.lookAt(nextPos, lookAtPos)
			else
				ambush.CFrame = CFrame.new(nextPos)
			end
		end
	end)
end

local function PlayFailedCrucifixAnim()
	if isBanishing or isDeactivated or hit or not ambush or not ambush.Parent then
		return
	end

	isBanishing = true
	lookDamageEnabled = false
	damageEnabled = false
	StopChaseConnection()

	if currentTween then
		pcall(function() currentTween:Cancel() end)
		currentTween = nil
	end

	local char = select(1, GetPlayerHRP())
	local entityPivot = deer:GetPivot()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char, deer}

	local floorRay = Workspace:Raycast(entityPivot.Position, Vector3.new(0, -1000, 0), params)
	local baseCFrame = floorRay and CFrame.new(floorRay.Position) or CFrame.new(entityPivot.Position)

	local Repentance = RepentanceTemplate and RepentanceTemplate:Clone()
	if camShake then
		camShake:ShakeOnce(5, 20, 2, 1)
	end

	if Repentance then
		local Crucifix = Repentance:FindFirstChild("Crucifix")
		local Handle = Crucifix and Crucifix:FindFirstChild("Handle")
		local Pentagram = Repentance:FindFirstChild("Pentagram")
		local EntityPart = Repentance:FindFirstChild("Entity")
		local Sound = Handle and Handle:FindFirstChild("SoundFail")

		Repentance:PivotTo(baseCFrame)
		if Crucifix and char then
			pcall(function() Crucifix:PivotTo(char:GetPivot()) end)
		end
		if EntityPart then
			EntityPart.CFrame = entityPivot
		end
		Repentance.Parent = Workspace

		if Sound and Sound:IsA("Sound") then
			Sound:Play()
		end

		local function waitUntil(t)
			if Sound and Sound:IsA("Sound") and Sound.Parent then
				repeat RunService.RenderStepped:Wait() until Sound.TimePosition >= t or not Sound.Parent
			else
				task.wait(t)
			end
		end

		local function fadeOut()
			if not Pentagram then return end
			for _, v in ipairs(Pentagram:GetChildren()) do
				if v.Name == "BeamFlat" then
					task.delay(v:GetAttribute("Delay") or 0, function()
						TweenService:Create(
							v,
							TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
							{ Brightness = 0 }
						):Play()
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

		local initColor = Color3.fromRGB(137, 207, 255)
		if Repentance.QueryDescendants then
			for _, v in next, Repentance:QueryDescendants(".GiveMeColor") do
				if v:IsA("Light") or v:IsA("BasePart") then
					v.Color = initColor
				elseif v:IsA("ParticleEmitter") or v:IsA("Beam") then
					v.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, initColor),
						ColorSequenceKeypoint.new(1, initColor)
					})
				end
			end
		end

		if Pentagram and Pentagram:FindFirstChild("Circle") then
			TweenService:Create(
				Pentagram.Circle,
				TweenInfo.new(2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
				{ CFrame = Pentagram.Circle.CFrame - Vector3.new(0, 25, 0) }
			):Play()
			task.delay(2, function()
				if Pentagram.Circle and Pentagram.Circle.Parent then
					Pentagram.Circle:Destroy()
				end
			end)
		end

		if Handle and Handle:FindFirstChild("BodyPosition") and char then
			Handle.BodyPosition.Position = (char:GetPivot() * CFrame.new(1, 4, -6)).Position
		end

		if Handle and Handle:FindFirstChild("BodyAngularVelocity") then
			TweenService:Create(
				Handle.BodyAngularVelocity,
				TweenInfo.new(4, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
				{ AngularVelocity = Vector3.new(0, 40, 0) }
			):Play()
		end

		task.delay(3, function()
			if Handle and Handle:FindFirstChild("Shards") then
				for _, shard in next, Handle.Shards:GetChildren() do
					shard.CollisionGroup = "NoPlayer"
					shard.CanCollide = true
					if shard:FindFirstChild("Weld") then
						shard.Weld:Destroy()
					end
					shard.AssemblyAngularVelocity = Vector3.zero
				end
			end
		end)

		waitUntil(4)

		if Handle and Handle:FindFirstChild("BodyAngularVelocity") then
			TweenService:Create(
				Handle.BodyAngularVelocity,
				TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ AngularVelocity = Vector3.zero }
			):Play()
		end

		if Pentagram and Pentagram:FindFirstChild("Base") and Pentagram.Base:FindFirstChild("LightAttach") and Pentagram.Base.LightAttach:FindFirstChild("LightBright") then
			TweenService:Create(
				Pentagram.Base.LightAttach.LightBright,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }
			):Play()
		end

		if Handle and Handle:FindFirstChild("Light") then
			TweenService:Create(
				Handle.Light,
				TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut),
				{ Brightness = 0, Range = 0, Color = Color3.fromRGB(255, 116, 130) }
			):Play()
		end

		task.spawn(function()
			local colorVal = Instance.new("Color3Value")
			colorVal.Value = Color3.fromRGB(137, 207, 255)

			local colorTween = TweenService:Create(
				colorVal,
				TweenInfo.new(0.5, Enum.EasingStyle.Sine),
				{ Value = Color3.fromRGB(255, 116, 130) }
			)
			colorTween:Play()

			while colorTween.PlaybackState == Enum.PlaybackState.Playing and Repentance.Parent do
				for _, d in next, Repentance:GetDescendants() do
					if d.ClassName == "Beam" then
						d.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, colorVal.Value),
							ColorSequenceKeypoint.new(1, colorVal.Value)
						})
					elseif d.Name == "Glow" and d:IsA("BasePart") then
						d.Color = colorVal.Value
					end
				end
				task.wait()
			end
			colorVal:Destroy()
		end)

		waitUntil(9.625)

		if Handle and Handle:FindFirstChild("Glow") then
			TweenService:Create(
				Handle.Glow,
				TweenInfo.new(1),
				{ Size = Handle.Glow.Size * 3, Transparency = 1 }
			):Play()
		end

		if Pentagram and Pentagram:FindFirstChild("Base") and Pentagram.Base:FindFirstChild("LightAttach") and Pentagram.Base.LightAttach:FindFirstChild("LightBright") then
			TweenService:Create(
				Pentagram.Base.LightAttach.LightBright,
				TweenInfo.new(1),
				{ Brightness = 0, Range = 0 }
			):Play()
		end

		if Handle and Handle:FindFirstChild("Light") then
			TweenService:Create(
				Handle.Light,
				TweenInfo.new(1),
				{ Brightness = 0, Range = 0 }
			):Play()
		end

		fadeOut()
		task.delay(5, function()
			if Repentance and Repentance.Parent then
				Repentance:Destroy()
			end
		end)
	else
		task.wait(2)
	end

	crucifixFailed = true
	isBanishing = false
	lookDamageEnabled = true
	damageEnabled = true

	local curChar = player.Character
	if not isDeactivated and not hit and curChar and not curChar:GetAttribute("Hiding") and CanSeePlayer(120) then
		StartChasePlayer()
	end
end

task.spawn(function()
	while task.wait(0.1) do
		if isDeactivated or hit or crucifixFailed then break end
		local char, hrp = GetPlayerHRP()
		if not isBanishing and ambush and ambush.Parent and char and hrp then
			local equipped = char:FindFirstChildOfClass("Tool")
			if equipped and equipped.Name:lower():find("crucifix") and CanSeePlayer(40) then
				pcall(function() equipped:Destroy() end)
				PlayFailedCrucifixAnim()
				break
			end
		end
	end
end)

-- Bật full cơ chế chớp đèn & phá đèn toàn phòng (thay thế spawner phụ)
-- Thay: StartFullRoomLightingControl(69, true)

local followed = GetGitSound("https://github.com/Tinkgy111/Bang/blob/main/followed.mp3?raw=true", "chase")
followed.Parent = deer
followed.Volume = 1
followed:Play()

-- Mechanism: Take Damage when Looking
task.spawn(function()
	while task.wait(1.5) do
		if hit or isDeactivated or not ambush or not ambush.Parent then break end
		if not lookDamageEnabled or isBanishing then continue end

		local char, hrp = GetPlayerHRP()
		if not char or not hrp then continue end

		local origin = ambush.Position
		local direction = (hrp.Position - origin).Unit
		local ray = Ray.new(origin, direction * 5050)
		local cast = Workspace:Raycast(ray.Origin, ray.Direction)

		if cast and cast.Instance and cast.Instance:IsDescendantOf(char) then
			local cam = Workspace.CurrentCamera
			local _, onScreen = cam and cam:WorldToScreenPoint(ambush.Position)
			if onScreen and not IsDeerHiddenRetro() then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum:TakeDamage(8)
				end
			end
		end
	end
end)

-- Mechanism: Kill/Jumpscare on Close Hitbox
task.spawn(function()
	while task.wait(0.2) do
		if hit or isDeactivated or not ambush or not ambush.Parent then break end
		if not damageEnabled or isBanishing then continue end

		local char, hrp = GetPlayerHRP()
		if not char or not hrp then continue end

		local hitbox = 9
		local origin = ambush.Position
		local direction = (hrp.Position - origin).Unit
		local ray = Ray.new(origin, direction * hitbox)
		local result = Workspace:Raycast(ray.Origin, ray.Direction)

		if result and result.Instance and result.Instance:IsDescendantOf(char) and not IsDeerHiddenRetro() then
			hit = true
			CleanupEntity()

			local playergui = player:WaitForChild("PlayerGui")
			local screenGui = Instance.new("ScreenGui")
			screenGui.Parent = playergui
			screenGui.Name = "Screen Gui"
			screenGui.IgnoreGuiInset = true

			local stop = false
			local done = false

			local kill = Instance.new("Sound")
			kill.Parent = Workspace
			kill.PlaybackSpeed = 3
			kill.SoundId = "rbxassetid://5263560896"
			kill.Name = "Dear god death sound chat"
			kill.Volume = 5
			kill.Looped = true

			local flange = Instance.new("FlangeSoundEffect")
			flange.Parent = kill; flange.Depth = 1; flange.Mix = 1; flange.Rate = 0.2
			local trem = Instance.new("TremoloSoundEffect")
			trem.Parent = kill; trem.Depth = 1; trem.Duty = 0.94; trem.Frequency = 20
			local pitch = Instance.new("PitchShiftSoundEffect")
			pitch.Parent = kill; pitch.Octave = 0.5
			local distort = Instance.new("DistortionSoundEffect")
			distort.Parent = kill; distort.Level = 0.98

			kill:Play()

			local Backgroun = Instance.new("ImageLabel")
			Backgroun.Parent = screenGui
			Backgroun.Size = UDim2.new(1, 0, 1, 0)
			Backgroun.ImageTransparency = 1
			Backgroun.BackgroundTransparency = 0
			Backgroun.BackgroundColor3 = Color3.new(0, 0, 0)
			Backgroun.Image = "rbxassetid://105983470581183"

			local face = Instance.new("ImageLabel")
			face.Parent = screenGui
			face.AnchorPoint = Vector2.new(0.5, 0.5)
			face.Position = UDim2.new(0.5, 0, 0.589, 0)
			face.Size = UDim2.new(0, 860, 0, 860)
			face.Image = "rbxassetid://73683518024275"
			face.ImageTransparency = 0
			face.BackgroundTransparency = 1

			task.spawn(function()
				while task.wait() do
					if stop then break end
					Backgroun.BackgroundTransparency = 0; Backgroun.ImageTransparency = 1
					task.wait(0.1)
					Backgroun.BackgroundTransparency = 1; Backgroun.ImageTransparency = 0
				end
			end)

			task.spawn(function()
				while task.wait() do
					if stop then break end
					Backgroun.Image = "rbxassetid://131073231978514"
					task.wait(0.0589)
					Backgroun.Image = "rbxassetid://105841646930424"
				end
			end)

			task.spawn(function()
				while task.wait() do
					if stop then break end
					face.Rotation = 2; face.Image = "rbxassetid://122859819664215"
					task.wait(0.0589)
					face.Rotation = -2; face.Image = "rbxassetid://84489429478798"
					task.wait(0.0589)
					face.Rotation = 2; face.Image = "rbxassetid://73683518024275"
					task.wait(0.0589)
					face.Rotation = -2
				end
			end)

			local text = Instance.new("ImageLabel")
			text.Parent = screenGui
			text.AnchorPoint = Vector2.new(0.5, 0.5)
			text.Position = UDim2.new(0.5, 0, 0.5, 0)
			text.Size = UDim2.new(0, 300, 0, 300)
			text.Image = "rbxassetid://117106082021449"
			text.ImageTransparency = 0
			text.BackgroundTransparency = 1

			task.spawn(function()
				while task.wait() do
					if stop then break end
					text.Image = "rbxassetid://89229444931090"
					task.wait(0.0589)
					text.Image = "rbxassetid://117106082021449"
				end
			end)

			task.spawn(function()
				while task.wait() do
					if stop then break end
					text.Position = UDim2.new(Random.new():NextNumber(0, 0.5), 0, Random.new():NextNumber(0, 0.6), 0)
					task.wait()
				end
			end)

			task.spawn(function()
				while task.wait() do
					if stop then break end
					text.ImageTransparency = 0; task.wait()
					text.ImageTransparency = 1
				end
			end)

			task.wait(1.6)
			stop = true
			kill:Stop()

			task.spawn(function()
				while task.wait() do
					if done then break end
					face.ImageTransparency = 1
					text.ImageTransparency = 1
					Backgroun.ImageTransparency = 1
					Backgroun.BackgroundTransparency = 1
				end
			end)

			local hints, colour = ResolveDeerDeathHints(deerDeathConfig)
			if hints and #hints > 0 then
				pcall(function()
					local remoteFolder = ReplicatedStorage:FindFirstChild("RemotesFolder")
					if remoteFolder and remoteFolder:FindFirstChild("DeathHint") and firesignal then
						firesignal(remoteFolder.DeathHint.OnClientEvent, hints, colour)
					end
				end)
			end

			local statsFolder = game.ReplicatedStorage:WaitForChild("GameStats", 5)
			if statsFolder then
				local playerStats = statsFolder:WaitForChild("Player_" .. player.Name, 5)
				if playerStats then
					local total = playerStats:WaitForChild("Total", 5)
					local deathCause = total and total:WaitForChild("DeathCause", 5)
					if deathCause then
						deathCause.Value = "DeerGod"
					end
				end
			end

			task.wait(0.2)
			local curHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if curHum then
				curHum.Health = 0
			end
			task.wait(3)
			done = true
		end
	end
end)

-- Map Tracking Logic
local rooms = Workspace.CurrentRooms
local value = ReplicatedStorage.GameData.LatestRoom.Value

local function GetRoomByIndex(idx)
	if idx < 0 then return nil end
	return rooms:FindFirstChild(tostring(idx)) or rooms:FindFirstChild(idx)
end

local function BuildRouteRooms(latestIdx)
	local route = {}
	for idx = latestIdx - 5, latestIdx + 1 do
		local r = GetRoomByIndex(idx)
		if r then
			table.insert(route, { index = idx, model = r })
		end
	end
	return route
end

-- Tracking Line of Sight
task.spawn(function()
	while task.wait(0.25) do
		if hit or isDeactivated or not ambush or not ambush.Parent then break end
		if isBanishing or isChasingPlayer or IsDeerHiddenRetro() then continue end

		if CanSeePlayer(65) then
			StartChasePlayer()
		end
	end
end)

-- Tìm điểm xuất phát ở phòng xa nhất phía sau
local routeRooms = BuildRouteRooms(value)
local spawnRoomEntry = routeRooms[1]

if spawnRoomEntry and spawnRoomEntry.model:FindFirstChild("RoomEntrance") then
	ambush.CFrame = spawnRoomEntry.model.RoomEntrance.CFrame
elseif spawnRoomEntry and spawnRoomEntry.model.PrimaryPart then
	ambush.CFrame = spawnRoomEntry.model.PrimaryPart.CFrame
else
	local currentRoom = GetRoomByIndex(value)
	if currentRoom and currentRoom:FindFirstChild("RoomEntrance") then
		ambush.CFrame = currentRoom.RoomEntrance.CFrame * CFrame.new(0, 0, 50)
	end
end

local function MoveToCFrameAtSpeed(targetCFrame, moveSpeed)
	if not ambush or not ambush.Parent or hit or isDeactivated then return end

	local startPos = ambush.Position
	local goalPos = targetCFrame.Position
	local dist = (goalPos - startPos).Magnitude
	local duration = math.max(dist / math.max(moveSpeed, 1), 0.05)

	if currentTween then pcall(function() currentTween:Cancel() end) end
	currentTween = TweenService:Create(
		ambush,
		TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
		{ CFrame = targetCFrame }
	)
	currentTween:Play()

	while currentTween and currentTween.PlaybackState == Enum.PlaybackState.Playing do
		if hit or isDeactivated or isBanishing or (isChasingPlayer and not IsDeerHiddenRetro()) then
			pcall(function() currentTween:Cancel() end)
			break
		end
		task.wait(0.05)
	end
end

task.spawn(function()
	local function waitIfPaused()
		while (isBanishing or (isChasingPlayer and not IsDeerHiddenRetro())) and not hit and not isDeactivated do
			task.wait(0.1)
		end
	end

	local function moveToRoom(targetRoom)
		if hit or isDeactivated or not targetRoom or not targetRoom:FindFirstChild("RoomEntrance") then return end
		while not hit and not isDeactivated do
			waitIfPaused()
			if hit or isDeactivated then return end

			local goalCF = targetRoom.RoomEntrance.CFrame
			if (ambush.Position - goalCF.Position).Magnitude <= 1.5 then
				return
			end

			MoveToCFrameAtSpeed(goalCF, patrolSpeed)
			if not (isBanishing or (isChasingPlayer and not IsDeerHiddenRetro())) and (ambush.Position - goalCF.Position).Magnitude <= 2.5 then
				return
			end
		end
	end

	for _, entry in ipairs(routeRooms) do
		moveToRoom(entry.model)
	end

	local currentRoom = GetRoomByIndex(value)
	if not hit and not isDeactivated and currentRoom and currentRoom:FindFirstChild("RoomExit") then
		while not hit and not isDeactivated do
			waitIfPaused()
			if hit or isDeactivated then break end

			local curExitCF = currentRoom.RoomExit.CFrame
			if (ambush.Position - curExitCF.Position).Magnitude <= 1.5 then
				break
			end

			MoveToCFrameAtSpeed(curExitCF, patrolSpeed)
			if not (isBanishing or (isChasingPlayer and not IsDeerHiddenRetro())) and (ambush.Position - curExitCF.Position).Magnitude <= 2.5 then
				break
			end
		end
	end

	local nextroom = GetRoomByIndex(value + 1)
	if not hit and not isDeactivated and nextroom and nextroom:FindFirstChild("RoomExit") then
		while not hit and not isDeactivated do
			waitIfPaused()
			if hit or isDeactivated then break end

			local exitCF = nextroom.RoomExit.CFrame
			if (ambush.Position - exitCF.Position).Magnitude <= 1.5 then
				break
			end

			MoveToCFrameAtSpeed(exitCF, patrolSpeed)
			if not (isBanishing or (isChasingPlayer and not IsDeerHiddenRetro())) and (ambush.Position - exitCF.Position).Magnitude <= 2.5 then
				break
			end
		end
	end

	if not hit and not isDeactivated then
	-- Trong moveToRoom(targetRoom), ngay sau khi tới đích:
        ProcessDeerRoomLighting(targetRoom, 69, true, true)
		GiveDeerGodAchievement()
		CleanupEntity()
	end
end)
