-- ========================================================
--     MULTIMONSTER SCRIPT (LET PLAYING SOUNDS FINISH)
-- ========================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
local isRemake = (env.HardcoreRemake == true) or (_G.HardcoreRemake == true) or (env.SelectedMode == "Remake")

if not LoadCustomInstance then
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Functions.lua"))()
	end)
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local CurrentRooms = Workspace:WaitForChild("CurrentRooms")

local debounce = false
local isJumpscaring = false
local isCrucifixed = false
local destroyedsounds = false
local activeBreakingSound = nil
local activeSpawnedModel = nil

local speed
if (getgenv and getgenv().FasterTrouble) or _G.FasterTrouble then
	speed = 400
else
	speed = math.random(267, 350)
end

-- Chỉ tạo & phát doorSound1/doorSound2 khi KHÔNG phải Remake
local doorSound1, doorSound2
if not isRemake then
	doorSound1 = Instance.new("Sound")
	doorSound1.SoundId = "rbxassetid://9126281820"
	doorSound1.Volume = 3
	doorSound1.Parent = SoundService

	doorSound2 = Instance.new("Sound")
	doorSound2.SoundId = "rbxassetid://9126281769"
	doorSound2.Volume = 3
	doorSound2.Parent = SoundService
end

local entityLastPosition = nil
local entityMoveDirection = Vector3.new(0, 0, -1)

local ALL_JUMPSCARE_IMAGES = {
	"rbxassetid://114943702871183",
	"rbxassetid://77042919484581",
	"rbxassetid://113785746563976",
	"rbxassetid://106324997569765",
	"rbxassetid://93365716697080",
	"rbxassetid://72735059720396",
}

-- Theo dõi riêng các Sound do script Multimonster tạo để dọn sạch khi despawn mà không làm mute game
local scriptSounds = setmetatable({}, { __mode = "k" })
local activeBreakSounds = {}

local function RegisterScriptSound(snd: Sound?)
	if snd and typeof(snd) == "Instance" and snd:IsA("Sound") then
		scriptSounds[snd] = true
	end
	return snd
end

local function CleanupSingleSound(snd: Sound?)
	if not snd or typeof(snd) ~= "Instance" then return end
	scriptSounds[snd] = nil
	pcall(function()
		snd.Looped = false
		snd:Stop()
		snd:Destroy()
	end)
end

local function GetGitSound(GithubSnd, SoundName)
	local sound = Instance.new("Sound")

	local success = pcall(function()
		if writefile and isfile and not isfile(SoundName .. ".mp3") then
			writefile(SoundName .. ".mp3", game:HttpGet(GithubSnd))
		end
	end)

	local assetFunc = getcustomasset or getsynasset
	if success and assetFunc then
		local assetSuccess, assetResult = pcall(function()
			return assetFunc(SoundName .. ".mp3")
		end)
		if assetSuccess and assetResult then
			sound.SoundId = assetResult
			return RegisterScriptSound(sound)
		end
	end

	sound.SoundId = GithubSnd
	return RegisterScriptSound(sound)
end

local function StopAllBreakingSounds()
	if activeBreakingSound then
		CleanupSingleSound(activeBreakingSound)
		activeBreakingSound = nil
	end

	for _, s in ipairs({ doorSound1, doorSound2 }) do
		if s then
			pcall(function()
				s.Looped = false
				s:Stop()
				s.TimePosition = 0
			end)
		end
	end

	for i = #activeBreakSounds, 1, -1 do
		CleanupSingleSound(activeBreakSounds[i])
		table.remove(activeBreakSounds, i)
	end
end

local function HookDeathSoundStop(char)
	if not char then return end
	local charHum = char:WaitForChild("Humanoid", 5)
	if charHum then
		charHum.Died:Connect(function()
			StopAllBreakingSounds()
		end)
	end
end

if LocalPlayer.Character then
	HookDeathSoundStop(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(HookDeathSoundStop)

-- Chỉ dọn các Sound thuộc về Multimonster, KHÔNG đụng đến Sound của phòng/game
local function CleanupMultimonsterSounds(targetModel)
	StopAllBreakingSounds()

	if targetModel then
		for _, desc in ipairs(targetModel:GetDescendants()) do
			if desc:IsA("Sound") and not desc:GetAttribute("VolumeIgnore") then
				CleanupSingleSound(desc)
			end
		end
	end

	for snd in pairs(scriptSounds) do
		CleanupSingleSound(snd)
	end
end

-- ========================================================
-- FLING OBJECT HITBOX + ÂM THANH DÙNG CHUNG (RBX + GITHUB)
-- ========================================================
local TARGET_MASS = 0
local HITBOX_SIZE = Vector3.new(60, 60, 60)

local FLING_SOUNDS = {
	{ id = 4004052860, pitch = 0.5, speed = 0.5 },
	{ id = 7142857558, pitch = 0.5, speed = 0.5 },
	{ id = 2174790942, pitch = 0.4, speed = 0.4 },
	{ id = 7142843615, pitch = 0.4, speed = 0.4 },
	{ id = 9125992545, pitch = 0.5, speed = 0.5 },
}

local GIT_BREAK_SOUNDS = {
	{ "https://github.com/Ic1000/Misc/raw/refs/heads/main/ripbreak2.mp3", "ripbreak2" },
	{ "https://github.com/Ic1000/Misc/raw/refs/heads/main/ripperbreak3.mp3", "ripbreak3" },
	{ "https://github.com/Ic1000/Misc/raw/refs/heads/main/ripbreak1.mp3", "ripbreak1" },
}

local cachedGitBreakIds = {}
if not isRemake then
	task.spawn(function()
		for i, entry in ipairs(GIT_BREAK_SOUNDS) do
			local ok, snd = pcall(function()
				return GetGitSound(entry[1], entry[2])
			end)
			if ok and snd and snd.SoundId ~= "" then
				cachedGitBreakIds[i] = snd.SoundId
				snd:Destroy()
			end
		end
	end)
end

local blacklist = {
	"wardrobe", "rafter", "bed", "rug", "carpet", "sideroom", "key",
	"drawer", "breaker", "table", "desk", "gold", "dresser", "rift",
	"chest", "floor", "wall", "door", "ceiling", "light", "beam",
	"model", "chandelier", "window", "curtain", "gate", "stairs",
	"vent", "lattice", "barrelstack", "smoothie", "rolltop", "dupe",
	"boards", "crucifix", "flashlight", "moonfloat", "lockpick",
	"candle", "skeleton key", "fireplace",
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
		if string.find(name, "book", 1, true) then return not hasAncestorContaining(object, "book") end
		if string.find(name, "light", 1, true) then return not hasAncestorContaining(object, "book") end
		if string.find(name, "wall", 1, true) then return not hasAncestorContaining(object, "pillar") end
		if string.find(name, "board", 1, true) then return not hasAncestorContaining(object, "wooden") end
	end
	for _, blacklistName in ipairs(blacklist) do
		if string.find(name, blacklistName, 1, true) then return true end
	end
	return false
end

local function isInside(instance, model)
	return instance == model or instance:IsDescendantOf(model)
end

local function hasTargetParent(model, room)
	local parent = model.Parent
	while parent and parent ~= room do
		if parent:IsA("Model") and not isBlacklisted(parent) then return true end
		parent = parent.Parent
	end
	return false
end

local function shakeCollision(collision)
	if isRemake or isCrucifixed or not collision or collision.Anchored then return end
	if collision:GetAttribute("PingPongActive") then return end
	collision:SetAttribute("PingPongActive", true)

	task.spawn(function()
		local dirSign = 1
		local cycles = 0

		while not isRemake and not isCrucifixed and collision and collision.Parent and not collision.Anchored and cycles < 24 do
			cycles += 1
			local mass = math.max(collision.AssemblyMass, 1)

			local moveDir = Vector3.new(entityMoveDirection.X, 0, entityMoveDirection.Z)
			if moveDir.Magnitude < 0.01 then
				moveDir = Vector3.new(1, 0, 0)
			else
				moveDir = moveDir.Unit
			end

			-- Hướng ngang (trái/phải) + đảo chiều qua lại mỗi nhịp
			local sideDir = Vector3.new(-moveDir.Z, 0, moveDir.X) * dirSign
			local angle = math.rad(math.random(-35, 35))
			local pushDir = (moveDir * 0.65 + sideDir * 0.85)
			if pushDir.Magnitude > 0.01 then
				pushDir = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(pushDir.Unit).Unit
			else
				pushDir = sideDir
			end

			local upBoost = (cycles % 2 == 1) and math.random(8, 18) or -math.random(4, 10)
			local impulse = (pushDir * math.random(22, 42) + Vector3.new(0, upBoost, 0)) * mass

			-- Triệt bớt vận tốc cũ để đổi hướng qua lại rõ rệt thay vì bay trôi một chiều
			collision.AssemblyLinearVelocity = collision.AssemblyLinearVelocity * 0.35
			collision:ApplyImpulse(impulse)
			collision:ApplyAngularImpulse(Vector3.new(
				math.random(-2, 2) * dirSign,
				math.random(-3, 3),
				math.random(-2, 2) * dirSign
			) * mass * 12)

			dirSign = -dirSign
			task.wait(0.08)
		end

		if collision and collision.Parent then
			collision:SetAttribute("PingPongActive", false)
		end
	end)
end

local function buildCollision(model)
	if isRemake or isCrucifixed then return nil end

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
		if not isRemake and not isCrucifixed and not collision.Anchored then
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

local function playSharedBreakSound(position)
	if isRemake or isCrucifixed then return end
	local curHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if curHum and curHum.Health <= 0 then return end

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

	-- 1. Âm thanh Roblox
	local data = FLING_SOUNDS[math.random(1, #FLING_SOUNDS)]
	local rbxSound = Instance.new("Sound")
	rbxSound.Name = "RbxFlingSound"
	rbxSound.SoundId = "rbxassetid://" .. data.id
	rbxSound.PlaybackSpeed = data.speed
	pcall(function() rbxSound.Pitch = data.pitch end)
	rbxSound.TimePosition = 0.017
	rbxSound.Volume = not destroyedsounds and (math.random(28, 38) / 10) or 1.5
	rbxSound.RollOffMaxDistance = 130
	rbxSound.Parent = holder
	RegisterScriptSound(rbxSound)
	table.insert(activeBreakSounds, rbxSound)
	rbxSound:Play()

	-- 2. Âm thanh GitHub phát chung cùng lúc
	if #cachedGitBreakIds > 0 then
		local gitSound = Instance.new("Sound")
		gitSound.Name = "GitBreakingSound"
		gitSound.SoundId = cachedGitBreakIds[math.random(1, #cachedGitBreakIds)]
		gitSound.PlaybackSpeed = 1
		gitSound.Volume = not destroyedsounds and 4 or 2
		gitSound.RollOffMaxDistance = 130
		gitSound.Parent = holder
		RegisterScriptSound(gitSound)
		table.insert(activeBreakSounds, gitSound)
		gitSound:Play()
	end

	destroyedsounds = true

	task.delay(8, function()
		CleanupSingleSound(rbxSound)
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
	if isRemake or isCrucifixed or isFlung(model) then return end
	flungModels[model] = true
	model:SetAttribute("EntityFlung", true)

	local ok, cf = pcall(function()
		return (model:GetBoundingBox())
	end)
	local center = ok and cf.Position or model:GetPivot().Position

	local collision = buildCollision(model)
	if not collision then return end

	collision:SetAttribute("Picked", true)
	playSharedBreakSound(center)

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

local function attachFlingHitbox(entityModel)
	if isRemake then return function() end end

	local rootPart = entityModel.PrimaryPart or entityModel:FindFirstChildWhichIsA("BasePart", true)
	if not rootPart then return function() end end

	local cf = entityModel:GetBoundingBox()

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
		if isRemake or isCrucifixed or not hitbox or not entityModel.Parent then
			cleanup()
			return
		end

		acc += dt
		if acc < 0.05 then return end
		acc = 0

		local origin = hitbox.Position
		local failed = {}

		for _, part in ipairs(Workspace:GetPartBoundsInBox(hitbox.CFrame, hitbox.Size, params)) do
			if not part:IsDescendantOf(entityModel) then
				local target = resolveTarget(part)
				if target and not isFlung(target) and (failed[target] or 0) < 3 then
					if hasLineOfSight(origin, part, target, entityModel, hitbox) then
						flingModel(target)
					else
						failed[target] = (failed[target] or 0) + 1
					end
				end
			end
		end
	end)

	entityModel.Destroying:Once(cleanup)
	return cleanup
end

local function TriggerExtremeShake()
	task.spawn(function()
		pcall(function()
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health <= 0 then return end

			local CameraShakerModule = require(ReplicatedStorage:WaitForChild("CameraShaker", 5))
			local camera = Workspace.CurrentCamera
			if CameraShakerModule and camera then
				local despawnShake = CameraShakerModule.new(Enum.RenderPriority.Camera.Value, function(cf)
					if Workspace.CurrentCamera then
						Workspace.CurrentCamera.CFrame = Workspace.CurrentCamera.CFrame * cf
					end
				end)
				despawnShake:Start()
				despawnShake:ShakeOnce(40, 30, 3, 6)
			end
		end)
	end)
end

-- ========================================================
--               CHECK ĐIỀU KIỆN XUẤT HIỆN                  --
-- ========================================================
if Workspace:FindFirstChild("SeekMovingNewClone") then
	repeat
		task.wait()
	until not Workspace:FindFirstChild("SeekMovingNewClone")
end

local customScream = Instance.new("Sound")
customScream.Name = "CustomSpawnScream"
customScream.SoundId = "rbxassetid://112497140615036"
customScream.Volume = 10
customScream.Parent = SoundService

local SCREAM_SOUND_NAMES = {
	["BEGIN SCREAM CLOSE"] = true,
	["Far Scream"] = true,
	["Close Scream"] = true,
	["BEGIN SCREAM FAR"] = true,
}

local function ApplyPreloadedScreamToModel(targetModel)
	if not targetModel or not customScream or not customScream.SoundId or customScream.SoundId == "" then
		return
	end

	for _, desc in ipairs(targetModel:GetDescendants()) do
		if desc:IsA("Sound") and SCREAM_SOUND_NAMES[desc.Name] then
			pcall(function()
				desc.SoundId = customScream.SoundId
				desc.Volume = math.max(desc.Volume, 3)
			end)
		end
	end
end

local achievementGiver = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()

if ((getgenv and getgenv().MultimonsterAchievementGiven) or _G.MultimonsterAchievementGiven) == nil then
	if getgenv then
		getgenv().MultimonsterAchievementGiven = false
	else
		_G.MultimonsterAchievementGiven = false
	end
end

local function GiveMultimonsterAchievement()
	local alreadyGiven = (getgenv and getgenv().MultimonsterAchievementGiven) or _G.MultimonsterAchievementGiven
	if not alreadyGiven then
		if getgenv then
			getgenv().MultimonsterAchievementGiven = true
		else
			_G.MultimonsterAchievementGiven = true
		end
		pcall(function()
			achievementGiver({
				Title = "A Nostalgic Frights...",
				Desc = "Might Come Back...",
				Reason = "Survive the rare Entity Designed as Multimonster.",
				Image = "rbxassetid://100946605902758",
			})
		end)
	end
end

-- ========================================================
-- LOAD OGHUNGERNEWSPAWNER & TẠO ENTITY
-- ========================================================
if getgenv then
	getgenv().OgHungerNewSpawner = nil
else
	_G.OgHungerNewSpawner = nil
end

local success, Spawner = pcall(function()
	return loadstring(game:HttpGet("https://raw.githubusercontent.com/Ic1000/Misc/refs/heads/main/Oghungerspawner"))()
end)

if not success or not Spawner then
	warn("[MULTIMONSTER] Không tải được OgHungerNewSpawner")
	return
end

local entity = Spawner:Create({
	Entity = {
		Name = "multimonster",
		Asset = "rbxassetid://74103016339839",
		HeightOffset = -0.5,
	},
	Lights = {
	Flicker = {
		Enabled = false,
		Duration = 1,
		AllRooms = false,
		OnEnterRoom = false,
	},
	Shatter = true,
	ShatterAllRooms = true,
	Repair = false
},
	Earthquake = {
		Enabled = false,
	},
	Spawned = {
		ChangeColorWhenSpawn = false,
		Rainbow = false,
		Color = Color3.fromRGB(0, 85, 255),
	},
	CameraShake = {
		Enabled = true,
		Range = 150,
		Values = { 18, 25, 0.05, 0.1 },
	},
	Movement = {
		Speed = speed,
		SpeedFast = 470,
		MoveFastNotEnter = false,
		IsMoveWhenWHere = false,
		Delay = math.random(1, 1.5),
		Reversed = false,
		EndWhenEnterLatestRoom = false,
		EndDelay = 0,
		ReboundMoving = false,
		TweenSecond = 1.5,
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
			SpeedMultiplier = 1,
		},
	},
	Jumpscare = {
		Enabled = false,
		Image1 = "rbxassetid://11253398403",
		Image2 = "rbxassetid://12293509957",
		Sound1 = "rbxassetid://0",
		Sound2 = "rbxassetid://109582246349306",
		Tease = {
			[1] = true,
			Min = 1,
			Max = 1,
		},
		Flashing = {
			[1] = true,
			[2] = Color3.fromRGB(255, 255, 255),
		},
		Shake = true,
	},
	Rebounding = {
		Enabled = true,
		Type = "Ambush",
		Min = 2,
		Max = math.random(5, 6),
		Delay = math.random(1, 2),
	},
	Damage = {
		Enabled = true,
		KillOnMove = false,
		Range = 60,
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
				"rbxassetid://236777652",
			},
			FlashDuration = 1.6,
		},
	},
	Crucifixion = {
		Type = "Curious",
		Enabled = true,
		Range = 60,
		Resist = false,
		Break = true,
	},
	Death = {
    Type = "Auto", -- "Auto" | "Guiding" | "Curious" | "Blue" | "Yellow"
    AutoFloorByGuiding = true, -- Hotel & Mines -> Guiding; floor khác -> Curious
    CounterKey = "", -- Rỗng thì tự lấy Entity.Name để đếm riêng
    Limit = nil, -- nil/0/không phải số = không giới hạn; số > 0 (vd: 3) = chạm mốc quay lại từ đầu
    Hints = {"You Died To Multimonster.", "Run.", "And.", "Hide If You Can."},
    GuidingHints = {
        [1] = {"You died because of Multimonster.", "Multimonster is extremely fast and darts back and forth continuously.", "Hide whenever possible and avoid letting the entity see you."},
        [2] = {"You died to Multimonster again.", "Remember to hide when you hear breathing, and stay out of the entity's line of sight.", "Remember this well."},
    },
    CuriousHints = {
        [1] = {"Oh, did you die because of a Multimonster?", "Run fast and hide if you can.", "Just That."},
        [2] = {"Oh, you died to a Multimonster again.", "Are you a very slow runner?", "Hide, if you can remember to do so."},
    },
    Cause = "Multimonster"
		}
})

if not entity then return end

-- ========================================================
--                      CALLBACKS                         --
-- ========================================================
entity:SetCallback("OnCrucified", function()
	isCrucifixed = true
	CleanupMultimonsterSounds(activeSpawnedModel)
	local womp = entity.Model or Workspace:FindFirstChild("multimonster")
		activeSpawnedModel = nil

	if womp then
		pcall(function()
			for _, v in ipairs(womp:GetDescendants()) do
				if v:IsA("Sound") and v.IsPlaying then
					v:Stop()
				end
			end
		end)
	end
end)

entity:SetCallback("OnSpawned", function()
		isCrucifixed = false
	entityLastPosition = nil
	activeSpawnedModel = entity.Model or Workspace:WaitForChild("multimonster", 5)

	local part = activeSpawnedModel
	if not part then return end	

	ApplyPreloadedScreamToModel(part)
	
	if not isCrucifixed and customScream and customScream.Parent then
		customScream:Play()
	end

		local object = part:WaitForChild("RushNew", 5)
	if not object then return end

	local screamConn
	screamConn = part.DescendantAdded:Connect(function(desc)
		if isCrucifixed or not part or not part.Parent then
			if screamConn then screamConn:Disconnect() screamConn = nil end
			return
		end
		if desc:IsA("Sound") and SCREAM_SOUND_NAMES[desc.Name] and customScream and customScream.SoundId ~= "" then
			pcall(function()
				desc.SoundId = customScream.SoundId
				desc.Volume = math.max(desc.Volume, 3)
			end)
		end
	end)
	part.Destroying:Once(function()
		if screamConn then screamConn:Disconnect() screamConn = nil end
	end)
	
	if not isRemake then
    attachFlingHitbox(part)
end

local lastPivotPos = nil
local moveConn
moveConn = RunService.Heartbeat:Connect(function()
	if isCrucifixed or not part or not part.Parent then
		if moveConn then moveConn:Disconnect() end
		return
	end
	local curPos = part:GetPivot().Position
	if lastPivotPos then
		local delta = curPos - lastPivotPos
		if delta.Magnitude > 0.02 then
			entityMoveDirection = delta.Unit
		end
	end
	lastPivotPos = curPos
	entityLastPosition = curPos
end)

	local attachment = object:WaitForChild("Main", 5)
	local e = attachment and attachment:WaitForChild("Face", 5)

	if object:IsA("BasePart") then object.CanCollide = false end
	if not e then return end

	local originalTexture = e.Texture
	task.spawn(function()
		local textures = {
			"rbxassetid://12145534911", "rbxassetid://12145554242",
			"rbxassetid://12145599498", "rbxassetid://12145599275",
			"rbxassetid://12155335619", "rbxassetid://12145598814",
			"rbxassetid://12146135062", "rbxassetid://11378285585",
		}
		while not isCrucifixed and part and part.Parent and e and e.Parent do
			for _, tex in ipairs(textures) do
				if isCrucifixed or not (part and part.Parent and e and e.Parent) then break end
				e.Texture = tex
				task.wait(0)
			end
		end
		if e and e.Parent then
			e.Texture = originalTexture
		end
	end)
end)

entity:SetCallback("OnKillPlayer", function()
	if isCrucifixed then return end

	local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local HumanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	local womp = entity.Model or Workspace:WaitForChild("multimonster", 2)

	if not womp then return end
	local wompwomp = womp:FindFirstChild("RushNew")
	if not wompwomp then return end

	if not character:GetAttribute("Hiding") and not debounce then
		StopAllBreakingSounds()
		debounce = true
		isJumpscaring = true

		local prevWalkSpeed = humanoid and humanoid.WalkSpeed or 16

		pcall(function()
			for _, v in ipairs(womp:GetDescendants()) do
				if v:IsA("Sound") and v.IsPlaying then
					v:Stop()
				end
			end
		end)

		pcall(function()
			if HumanoidRootPart then HumanoidRootPart.Anchored = true end

			local savedTransparencies = {}
			if wompwomp:IsA("BasePart") then
				savedTransparencies[wompwomp] = wompwomp.Transparency
				wompwomp.Transparency = 1
			end

			for _, child in ipairs(wompwomp:GetDescendants()) do
				if child:IsA("BasePart") then
					savedTransparencies[child] = child.Transparency
					if child.Name ~= "Main" then
						child.Transparency = 1
					end
				elseif child:IsA("Decal") then
					savedTransparencies[child] = child.Transparency
					child.Transparency = 0
				end
			end

			if wompwomp:IsA("BasePart") then wompwomp.Anchored = true end

							local renderConnection
				renderConnection = RunService.RenderStepped:Connect(function()
					if isCrucifixed or not isJumpscaring then
						if renderConnection then renderConnection:Disconnect() end
						return
					end
					local cam = Workspace.CurrentCamera
					if cam then
						if wompwomp:IsA("Model") then
							wompwomp:PivotTo(cam.CFrame * CFrame.new(0, -0.5, -6))
						elseif wompwomp:IsA("BasePart") then
							wompwomp.CFrame = cam.CFrame * CFrame.new(0, -0.5, -6)
						end
					end
					if humanoid and humanoid.Health > 0 then
						humanoid.WalkSpeed = 0
					end
				end)

			local scareSound = GetGitSound("https://github.com/thefigureblack/audios/blob/main/asixtyScareOmg.mp3?raw=true", "asixtyScareOmg")
if scareSound then
	scareSound.Parent = Workspace
	scareSound.Volume = 7.5
	scareSound:Play()
end

			task.wait(0.5)

			for part, originalTransparency in pairs(savedTransparencies) do
				if part and part.Parent then
					part.Transparency = originalTransparency
				end
			end

			local screenGui = Instance.new("ScreenGui")
			screenGui.Name = "A60_JumpscareGui"
			screenGui.Parent = PlayerGui
			screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

			local randomSelectedImage = ALL_JUMPSCARE_IMAGES[math.random(1, #ALL_JUMPSCARE_IMAGES)]
			local jumpscareImg = Instance.new("ImageLabel")
			jumpscareImg.Name = "JumpscareImage"
			jumpscareImg.Parent = screenGui
			jumpscareImg.AnchorPoint = Vector2.new(0.5, 0.5)
			jumpscareImg.Position = UDim2.new(0.5, 0, 0.5, 0)
			jumpscareImg.Size = UDim2.new(0, 0, 0, 0)
			jumpscareImg.BackgroundTransparency = 1
			jumpscareImg.Image = randomSelectedImage
			jumpscareImg.ImageTransparency = 0
			jumpscareImg.ImageColor3 = Color3.fromRGB(255, 0, 0)

			local colorCorrection = Instance.new("ColorCorrectionEffect", Lighting)
			TweenService:Create(colorCorrection, TweenInfo.new(0.2), {
				Brightness = 0.2,
				Contrast = 0.3,
				Saturation = -0.3,
				TintColor = Color3.fromRGB(255, 0, 4),
			}):Play()

			if HumanoidRootPart then HumanoidRootPart.Anchored = false end

			TweenService:Create(jumpscareImg, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(1.2, 0, 1.4, 0),
				Rotation = math.random(-20, 20),
			}):Play()

			task.wait(0.5)
			isJumpscaring = false

			if humanoid and humanoid.Health > 0 then
				humanoid.WalkSpeed = prevWalkSpeed
			end

			local fadeTween = TweenService:Create(jumpscareImg, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })

			local function SafeCleanup()
	pcall(function()
		if screenGui then screenGui:Destroy() end
		if colorCorrection then colorCorrection:Destroy() end
		if scareSound then
			scareSound:Stop()
			scareSound:Destroy()
		end
	end)
end

			fadeTween:Play()
			fadeTween.Completed:Connect(SafeCleanup)

			Debris:AddItem(screenGui, 4)
			Debris:AddItem(colorCorrection, 3)
			Debris:AddItem(scareSound, 6)

			task.wait(1)
			debounce = false
		end)
	end
end)

entity:SetCallback("OnEnterRoom", function(room, firstTime)
	local curHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if isCrucifixed or isRemake or (curHum and curHum.Health <= 0) then return end
	if doorSound1 then doorSound1:Play() end
    if doorSound2 then doorSound2:Play() end
end)

entity:SetCallback("OnDespawned", function()
	print("multimonster has despawned")
	CleanupMultimonsterSounds(activeSpawnedModel)
		activeSpawnedModel = nil

	if isCrucifixed then
		return
	end

	TriggerExtremeShake()
	GiveMultimonsterAchievement()

	local lighting = Lighting:FindFirstChild("MainColorCorrection")
	if not lighting then
		lighting = Instance.new("ColorCorrectionEffect")
		lighting.Name = "MainColorCorrection"
		lighting.Parent = Lighting
	end

	lighting.TintColor = Color3.fromRGB(255, 30, 30)
	lighting.Contrast = 0.5
	lighting.Saturation = 0.5

	task.delay(7, function()
		if lighting and lighting.Parent then
			TweenService:Create(lighting, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TintColor = Color3.fromRGB(255, 255, 255),
				Contrast = 0,
				Saturation = 0,
			}):Play()
		end
	end)
end)

entity:Run(true)
