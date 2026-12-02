local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local CurrentRooms = Workspace:WaitForChild("CurrentRooms")
local GameData = ReplicatedStorage:FindFirstChild("GameData")
local LatestRoom = GameData and GameData:FindFirstChild("LatestRoom")

---====== Load spawner ======---

local spawner = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Entity%20Spawner/V2/Source.lua"))()

--- Modifier Support
local speed = getgenv().FasterTrouble and 50 or 25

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

local entity = spawner.Create({
	Entity = {
		Name = "Silence",
		Asset = "rbxassetid://11535812658",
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
		Type = "Guiding",
		Hints = {
			"You died to silence...",
			"Hes Really Quiet So Be Careful To His Sound!",
			"Hes Also Slow, So Hide Until You Dont Hear Him Anymore",
			"Im Sure Youll Make it!"
		},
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

entity:SetCallback("OnDespawned", function()
	local player = Players.LocalPlayer
	if player and not player:FindFirstChild("SilenceAchievementUnlocked") then
		local flag = Instance.new("BoolValue")
		flag.Name = "SilenceAchievementUnlocked"
		flag.Value = true
		flag.Parent = player

		pcall(function()
			local achievementGiver = loadstring(game:HttpGet("https://raw.githubusercontent.com/RegularVynixu/Utilities/main/Doors/Custom%20Achievements/Source.lua"))()

			achievementGiver({
				Title = "I Cant Hear You",
				Desc = "Soundproof!",
				Reason = "Survive Silence",
				Image = "rbxassetid://0"
			})
		end)
	end
end)

---====== Run entity ======---

entity:Run()
