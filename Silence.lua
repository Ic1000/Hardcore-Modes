local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")

local LocalPlayer = Players.LocalPlayer
local CurrentRooms = Workspace:WaitForChild("CurrentRooms")
local GameData = ReplicatedStorage:FindFirstChild("GameData")
local LatestRoom = GameData and GameData:FindFirstChild("LatestRoom")

local spawner = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Entity%20Spawner/V2/Source.lua"))()

local speed = (getgenv and getgenv().FasterTrouble) and 50 or 25
if _G.SilenceAchievement == nil then
	_G.SilenceAchievement = false
end

local floorObj = GameData and GameData:FindFirstChild("Floor")
local floorName = floorObj and tostring(floorObj.Value) or ""
local deathType = (floorName == "Hotel" or floorName == "Mines") and "Blue" or "Yellow"

local SilenceDeathHints = {
	Blue = {
		"You died to silence...",
		"Hes Really Quiet So Be Careful To His Sound!",
		"Hes Also Slow, So Hide Until You Dont Hear Him Anymore",
		"Im Sure Youll Make it!"
	},
	Yellow = {
		"Silence caught you without cover.",
		"Its footsteps are faint, so rely on audio cues before moving.",
		"Stay hidden until the sound fades completely."
	}
}

local selectedHints = SilenceDeathHints[deathType] or SilenceDeathHints.Blue

---====== Achievement Helper ======---

local function GetAchievementsHolder()
	local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
	if not playerGui then return nil end

	local mainUI = playerGui:FindFirstChild("MainUI")
	if mainUI and mainUI:FindFirstChild("AchievementsHolder") then
		return mainUI.AchievementsHolder
	end

	local globalUI = playerGui:FindFirstChild("GlobalUI")
	if globalUI and globalUI:FindFirstChild("AchievementsHolder") then
		return globalUI.AchievementsHolder
	end

	return playerGui:FindFirstChild("AchievementsHolder", true)
end

local function GetUnlockFunction()
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	local rootUI = playerGui and (playerGui:FindFirstChild("MainUI") or playerGui:FindFirstChild("GlobalUI"))

	local moduleScript = rootUI and rootUI:FindFirstChild("AchievementUnlock", true)
	if moduleScript and moduleScript:IsA("ModuleScript") then
		local ok, mod = pcall(require, moduleScript)
		if ok and type(mod) == "function" then
			return mod, moduleScript
		end
	end

	local remotesFolder = ReplicatedStorage:FindFirstChild("RemotesFolder")
	local remoteUnlock = remotesFolder and remotesFolder:FindFirstChild("AchievementUnlock", true)
	if remoteUnlock then
		return function(payload, mode)
			if remoteUnlock:IsA("RemoteEvent") then
				remoteUnlock:FireServer(mode or "Join", payload)
			elseif remoteUnlock:IsA("BindableEvent") then
				remoteUnlock:Fire(mode or "Join", payload)
			end
		end, moduleScript
	end

	return nil, moduleScript
end

local function OverwriteAchievementEntries(tbl, data)
	if type(tbl) ~= "table" then return end
	for _, entry in pairs(tbl) do
		if type(entry) == "table" then
			if data.Title ~= nil then entry.Title = data.Title end
			if data.Desc ~= nil then entry.Desc = data.Desc end
			if data.Reason ~= nil then entry.Reason = data.Reason end
			if data.BadgeId ~= nil then entry.BadgeId = data.BadgeId end
			if data.Category ~= nil then entry.Category = data.Category end
		end
	end
end

local function ApplyLiveAchievementData(liveAch, data, iconAsset)
	if not liveAch then return end

	local frame = liveAch:FindFirstChild("Frame")
	if not frame then return end

	if iconAsset then
		local mainImg = frame:FindFirstChild("ImageLabel")
		if mainImg and mainImg:IsA("ImageLabel") then
			mainImg.Image = iconAsset
		end
	end

	local details = frame:FindFirstChild("Details")
	if details then
		local titleObj = details:FindFirstChild("Title")
		local descObj = details:FindFirstChild("Desc")
		local reasonObj = details:FindFirstChild("Reason")

		if titleObj and data.Title then
			local lbl = titleObj:IsA("TextLabel") and titleObj or titleObj:FindFirstChildWhichIsA("TextLabel", true)
			if lbl then lbl.Text = data.Title end
		end

		if descObj and data.Desc then
			local lbl = descObj:IsA("TextLabel") and descObj or descObj:FindFirstChildWhichIsA("TextLabel", true)
			if lbl then lbl.Text = data.Desc end
		end

		if reasonObj and data.Reason then
			local lbl = reasonObj:IsA("TextLabel") and reasonObj or reasonObj:FindFirstChildWhichIsA("TextLabel", true)
			if lbl then lbl.Text = data.Reason end
		end
	end
end

local function TriggerFakeAchievement(data)
	pcall(function()
		local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
		local mainUI = playerGui and playerGui:FindFirstChild("MainUI")
		local holder = GetAchievementsHolder()
		local unlockFn, unlockModule = GetUnlockFunction()

		local iconAsset = nil
		if data.BadgeId then
			local ok, info = pcall(function()
				return BadgeService:GetBadgeInfoAsync(data.BadgeId)
			end)
			if ok and info and info.IconImageId and info.IconImageId > 0 then
				iconAsset = "rbxassetid://" .. tostring(info.IconImageId)
			end
		end

		local function watchAchievement(obj)
			if not obj then return end
			task.spawn(function()
				for _ = 1, 15 do
					ApplyLiveAchievementData(obj, data, iconAsset)
					task.wait(0.05)
				end
			end)
		end

		local holderConn
		if holder then
			holderConn = holder.ChildAdded:Connect(watchAchievement)
		end

		local mainUIConn
		if mainUI then
			mainUIConn = mainUI.ChildAdded:Connect(function(child)
				if child.Name == "LiveAchievement" then
					watchAchievement(child)
				end
			end)
		end

		local achMod = ReplicatedStorage:FindFirstChild("Achievements")
		if achMod and achMod:IsA("ModuleScript") then
			local ok, sharedAch = pcall(require, achMod)
			if ok then
				OverwriteAchievementEntries(sharedAch, data)
			end
		end

		if unlockModule and unlockModule:IsA("ModuleScript") and debug and debug.getupvalue then
			local ok, mod = pcall(require, unlockModule)
			if ok and type(mod) == "function" then
				for i = 1, 5 do
					local upOk, upVal = pcall(debug.getupvalue, mod, i)
					if upOk and type(upVal) == "table" then
						OverwriteAchievementEntries(upVal, data)
					end
				end
			end
		end

		if unlockFn then
			unlockFn(nil, "Join")
		end

		task.delay(6, function()
			if holderConn then holderConn:Disconnect() end
			if mainUIConn then mainUIConn:Disconnect() end
		end)
	end)
end

---====== Retro Hiding Check ======---

local function GetNearbyRooms()
	local rooms = {}
	local centerIndex = tonumber(LatestRoom and LatestRoom.Value) or tonumber(LocalPlayer:GetAttribute("CurrentRoom"))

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

local function IsHiddenInRetro(char, hrp)
	if not char then return false end
	if char:GetAttribute("Hiding") == true or LocalPlayer:GetAttribute("Hiding") == true then
		return true
	end
	if not hrp then return false end

	for _, room in ipairs(GetNearbyRooms()) do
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

---====== Create entity ======---

local playerDied = false

local entity = spawner.Create({
	Entity = {
		Name = "Silence",
		Asset = "rbxassetid://12797525404",
		HeightOffset = 0
	},
	Lights = {
		Flicker = {
			Enabled = false,
			Duration = 1
		},
		Shatter = true,
		Repair = false
	},
	Earthquake = {
		Enabled = false
	},
	CameraShake = {
		Enabled = false,
		Range = 200,
		Values = {1.5, 20, 0.1, 1}
	},
	Movement = {
		Speed = speed,
		Delay = 0,
		Reversed = false
	},
	Rebounding = {
		Enabled = false,
		Type = "Ambush",
		Min = 1,
		Max = 1,
		Delay = 2
	},
	Damage = {
		Enabled = true,
		Range = 40,
		Amount = 125
	},
	Crucifixion = {
		Enabled = true,
		Range = 40,
		Resist = false,
		Break = true
	},
			Death = {
		Type = deathType,
		Hints = selectedHints,
		Cause = "Silence"
	}	
})

---====== Debug entity ======---

entity:SetCallback("OnStartMoving", function()
	task.spawn(function()
		while entity and entity:IsAlive() do
			local char = LocalPlayer.Character
			local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart"))
			local hidden = IsHiddenInRetro(char, hrp)

			if entity.Config and entity.Config.Damage then
				entity.Config.Damage.Enabled = not hidden
			end
			if entity.Model then
				entity.Model:SetAttribute("Damage", not hidden)
			end

			RunService.Heartbeat:Wait()
		end
	end)
end)

entity:SetCallback("OnDamagePlayer", function(newHealth)
         if newHealth == 0 then
	playerDied = true
    end
end)

entity:SetCallback("OnDespawned", function()
	if not playerDied and _G.SilenceAchievement == false then
	_G.SilenceAchievement = true
		TriggerFakeAchievement({
			Title = "Eyes Closed Ears Open",
			Desc = "Stay silent or I won't be heard.",
			Reason = "Survive Silence.",
			BadgeId = 2129524598,
			Category = 10,
		})
	end
end)

---====== Run entity ======---

entity:Run()
