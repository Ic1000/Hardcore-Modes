local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local CaptionHolder = LocalPlayer.PlayerGui.MainUI:WaitForChild("CaptionHolder")

local function UpdateGradient(TextLabel)
	local Gradient = TextLabel:FindFirstChildOfClass("UIGradient")

	if Gradient then
		Gradient.Enabled = true

		Gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 225, 225)),
			ColorSequenceKeypoint.new(0.52807, Color3.fromRGB(255, 120, 105)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 45, 35))
		})
	end
end

CaptionHolder.ChildAdded:Connect(function(Child)
	if Child:IsA("TextLabel") then
		UpdateGradient(Child)
	end
end)

--// CẤU HÌNH MODE (1 đến 4 mode; hiện tại 3 mode -> trên 2, dưới 1 căn giữa)
local MODES = {
	{
		Name = "Hardcore",
		Desc = "Recreation",
		Flag = "HardcoreModes",
	},
	{
		Name = "Remake",
		Desc = "Recreation",
		Flag = "HardcoreRemake",
	},
	{
		Name = "Fixed",
		Desc = "Refixed",
		Flag = "HardcoreFixed",
	},
	-- Có thể thêm mode thứ 4 (tối đa 4 mode):
	-- { Name = "Custom", Desc = "Chế độ tùy chỉnh", Flag = "CustomMode" },
}

--// KHỐI SCRIPT CHÍNH BÊN DƯỚI (Chạy sau khi chọn mode & load xong)
local function runMainScript()
	-- ========================================================
	--     HARDCORE SCRIPT RECREATED (RESTORED & FIXED)
	-- ========================================================

	local isRemake = (env.HardcoreRemake == true) or (_G.HardcoreRemake == true) or (env.SelectedMode == "Remake")

	if _G.HardcoreScriptExecuted == true then
		pcall(function()
			local mainGame = LocalPlayer:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Initiator", 5):WaitForChild("Main_Game", 5)
			if mainGame then
				require(mainGame).caption("Script đã được kích hoạt trước đó! Đang hủy lệnh....", true)
			end
		end)
		warn("[Hardcore System] Phát hiện cố gắng chạy lại Script! Đã hủy lệnh...")
		return
	end

	local HardcoreInit = Workspace:FindFirstChild("HardcoreInit")
	if HardcoreInit and HardcoreInit.Value == true then
		_G.HardcoreScriptExecuted = true
		return
	end

	_G.HardcoreScriptExecuted = true

	if not HardcoreInit then
		HardcoreInit = Instance.new("BoolValue")
		HardcoreInit.Name = "HardcoreInit"
		HardcoreInit.Value = true
		HardcoreInit.Parent = Workspace
	else
		HardcoreInit.Value = true
	end

	local function IsInDoorsGameLevel()
		local gameData = ReplicatedStorage:FindFirstChild("GameData")
		local currentRooms = Workspace:FindFirstChild("CurrentRooms")
		if not gameData or not currentRooms then return false end
		local latestRoom = gameData:FindFirstChild("LatestRoom")
		if not latestRoom then return false end
		if #currentRooms:GetChildren() == 0 and latestRoom.Value == 0 then return false end
		return true
	end

	if not IsInDoorsGameLevel() then
		warn("[Hardcore System] Cảnh báo: Script chỉ hoạt động khi đã vào ván chơi DOORS! Đang tự hủy...")
		pcall(function()
			local hint = Instance.new("Hint")
			hint.Parent = Workspace
			hint.Text = "❌ LỖI: Màn chơi không hợp lệ! Đang tự hủy..."
			task.wait(3)
			hint:Destroy()
		end)
		if HardcoreInit then HardcoreInit:Destroy() end
		_G.HardcoreScriptExecuted = nil
		return
	end

	task.spawn(function()
		local p = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom").Value
		if p >= 1 then
			LocalPlayer:Kick("Executed Script At Door 2... Remember This")
		end
	end)

	_G.AssetsLoaded = false

	local function GetGitSoundID(url, fileName)
		fileName = tostring(fileName)
		local filePath = "customObject_Sound_" .. fileName .. ".mp3"
		pcall(function()
			if not isfile or not isfile(filePath) then
				writefile(filePath, game:HttpGet(url))
			end
		end)
		local customFn = getcustomasset or getsynasset
		if customFn then
			local ok, asset = pcall(customFn, filePath)
			if ok and asset then
				return asset
			end
		end
		return ""
	end
	
	local KnownEntities = {
		"Rebound", "Cease", "Frostbite", "Silence", "Multimonster",
		"Ripper", "Shocker", "DeerGod", "Dread", "A-90", "A-200"
	}

	local function MatchKnownEntity(rawText)
		if typeof(rawText) ~= "string" or rawText == "" then
			return nil
		end
		local lower = rawText:lower()
		for _, entityName in ipairs(KnownEntities) do
			if lower:find(entityName:lower(), 1, true) then
				return entityName
			end
		end
		if lower:find("multi") or lower:find("a-60") or lower:find("a60") then
			return "Multimonster"
		end
		return nil
	end

	local function CaptureDeathCause()
		-- 1. Kiểm tra DeathCause trong GameStats
		local statsFolder = ReplicatedStorage:FindFirstChild("GameStats")
		local playerStats = statsFolder and statsFolder:FindFirstChild("Player_" .. LocalPlayer.Name)
		local totalStats = playerStats and playerStats:FindFirstChild("Total")
		local deathCauseObj = totalStats and totalStats:FindFirstChild("DeathCause")

		if deathCauseObj and tostring(deathCauseObj.Value) ~= "" then
			local matched = MatchKnownEntity(tostring(deathCauseObj.Value))
			if matched then
				return matched
			end
		end

		-- 2. Kiểm tra Attribute / Value trên LocalPlayer hoặc Character nếu có
		local attrCause = LocalPlayer:GetAttribute("DeathCause")
			or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("DeathCause"))
		if attrCause then
			local matched = MatchKnownEntity(tostring(attrCause))
			if matched then
				return matched
			end
		end

		-- 3. Fallback: tìm thực thể đang có trong Workspace lúc chết
		for _, entityName in ipairs(KnownEntities) do
			if Workspace:FindFirstChild(entityName) then
				return entityName
			end
		end

		return nil
	end

	local function PlayerHasCrucifix()
		local backpack = LocalPlayer:FindFirstChild("Backpack")
		local char = LocalPlayer.Character
		if backpack then
			for _, item in ipairs(backpack:GetChildren()) do
				if item.Name:lower():find("crucifix") or item.Name:lower():find("cruxy") then
					return true
				end
			end
		end
		if char then
			for _, item in ipairs(char:GetChildren()) do
				if item:IsA("Tool") and (item.Name:lower():find("crucifix") or item.Name:lower():find("cruxy")) then
					return true
				end
			end
		end
		return false
	end

	local function spawncruxy(tablePart)
		if isRemake then return end -- Tắt cơ chế thánh giá ở Remake
		if PlayerHasCrucifix() or Workspace:FindFirstChild("Cruxy") then return end
		pcall(function()
			local modelAssets = game:GetObjects("rbxassetid://11631916882")
			if not modelAssets or not modelAssets[1] then return end
			local sourceHandle = modelAssets[1]:IsA("BasePart") and modelAssets[1] or modelAssets[1]:FindFirstChild("Handle", true)
			if not sourceHandle then
				modelAssets[1]:Destroy()
				return
			end
			local cruxyPart = sourceHandle:Clone()
			modelAssets[1]:Destroy()
			cruxyPart.Parent = Workspace
			cruxyPart.Name = "Cruxy"
			cruxyPart.Anchored = true
			cruxyPart.CanCollide = false

			local minThickness = math.min(cruxyPart.Size.X, cruxyPart.Size.Y, cruxyPart.Size.Z)
			local surfaceY = tablePart.Position.Y + (tablePart.Size.Y / 2) + (minThickness / 2) + 0.04
			local spawnPos = Vector3.new(tablePart.Position.X, surfaceY, tablePart.Position.Z)
			local randomAngleY = math.rad(math.random(0, 360))
			local lookDir = Vector3.new(math.cos(randomAngleY), 0, math.sin(randomAngleY))
			cruxyPart.CFrame = CFrame.lookAt(spawnPos, spawnPos + lookDir, Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))

			local light1 = Instance.new("PointLight")
			light1.Brightness = 10000
			light1.Parent = cruxyPart
			light1.Enabled = true
			light1.Color = Color3.fromRGB(255, 0, 0)
			light1.Range = 1

			local light2 = Instance.new("PointLight")
			light2.Brightness = 3
			light2.Parent = cruxyPart
			light2.Enabled = true
			light2.Color = Color3.fromRGB(0, 255, 255)
			light2.Range = 10

			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "prompty"
			prompt.MaxActivationDistance = 7
			prompt.HoldDuration = 0
			prompt.ObjectText = "Crucifix"
			prompt.ActionText = "Take"
			prompt.RequiresLineOfSight = false
			prompt.Style = "Custom"
			prompt.Parent = cruxyPart

			prompt.Triggered:Connect(function(triggerPlayer)
				if triggerPlayer and triggerPlayer ~= LocalPlayer then return end
				pcall(function()
					prompt.Enabled = false
					prompt:Destroy()
					cruxyPart:Destroy()

					local grabbedModel = game:GetObjects("rbxassetid://11631916882")
					local toolToGive = nil
					if grabbedModel and grabbedModel[1] then
						local rootObj = grabbedModel[1]
						if rootObj:IsA("Tool") then
							toolToGive = rootObj
						else
							local handle = rootObj:IsA("BasePart") and rootObj or rootObj:FindFirstChild("Handle", true)
							if handle then
								local tool = Instance.new("Tool")
								tool.Name = "Crucifix"
								tool.RequiresHandle = true
								handle.Name = "Handle"
								handle.Anchored = false
								handle.CanCollide = false
								handle.Parent = tool
								toolToGive = tool
								if rootObj ~= handle then
									rootObj:Destroy()
								end
							end
						end
					end

					if toolToGive then
						toolToGive.Name = "Crucifix"
						toolToGive.Parent = LocalPlayer.Backpack

						local INSPECT_ID = "rbxassetid://97939285526557"
						local remoteInspect = toolToGive:FindFirstChild("RemoteInspect") or Instance.new("RemoteEvent")
						remoteInspect.Name = "RemoteInspect"
						remoteInspect.Parent = toolToGive

						local animsFolder = toolToGive:FindFirstChild("Animations") or Instance.new("Folder")
						animsFolder.Name = "Animations"
						animsFolder.Parent = toolToGive

						local inspectAnim = animsFolder:FindFirstChild("inspect") or Instance.new("Animation")
						inspectAnim.Name = "inspect"
						inspectAnim.Parent = animsFolder
						inspectAnim.AnimationId = INSPECT_ID

						local isEquipped = false
						local isInspecting = false
						local inspectTrack = nil
						local inspectAngle = 0
						local defaultGrip = toolToGive.Grip
						local c1Writable = true
						local savedR_C1 = nil
						local savedL_C1 = nil
						local renderConn = nil

						local function stopInspect()
							isInspecting = false
							if inspectTrack then
								pcall(function()
									inspectTrack:Stop(0.15)
									inspectTrack:Destroy()
								end)
								inspectTrack = nil
							end
						end

						local function toggleInspect()
							if not isEquipped then return end
							if isInspecting then
								stopInspect()
								return
							end
							isInspecting = true
							local char = LocalPlayer.Character
							local hum = char and char:FindFirstChildOfClass("Humanoid")
							local animator = hum and hum:FindFirstChildOfClass("Animator")
							if animator then
								pcall(function()
									local track = animator:LoadAnimation(inspectAnim)
									track.Priority = Enum.AnimationPriority.Action
									track.Looped = true
									track:Play(0.15)
									task.wait(0.1)
									if track.Length > 0 then
										inspectTrack = track
									else
										track:Stop()
										track:Destroy()
									end
								end)
							end
						end

						remoteInspect.OnClientEvent:Connect(toggleInspect)
						if remoteInspect:IsA("RemoteEvent") then
							pcall(function()
								remoteInspect:GetPropertyChangedSignal("Parent"):Connect(function()
									if not remoteInspect.Parent then
										stopInspect()
									end
								end)
							end)
						end

						task.spawn(function()
							local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
							if not playerGui then return end
							for _, guiObj in ipairs(playerGui:GetDescendants()) do
								if guiObj:IsA("GuiButton") then
									local n = guiObj.Name:lower()
									local img = (guiObj:IsA("ImageButton") and guiObj.Image:lower()) or ""
									if n:find("inspect") or n:find("magnif") or img:find("97939285526557") then
										guiObj.MouseButton1Click:Connect(function()
											if isEquipped then
												pcall(function() remoteInspect:FireServer() end)
												toggleInspect()
											end
										end)
									end
								end
							end
						end)

						renderConn = RunService.RenderStepped:Connect(function(dt)
							local char = LocalPlayer.Character
							if not char or not isEquipped then return end
							if isInspecting and not inspectTrack then
								inspectAngle = (inspectAngle + dt * 2.5) % (math.pi * 2)
								pcall(function()
									toolToGive.Grip = CFrame.new(0, -0.1, -0.35)
										* CFrame.Angles(math.rad(-20), inspectAngle, math.rad(15))
								end)
								return
							end
							pcall(function()
								toolToGive.Grip = defaultGrip
							end)
							if c1Writable then
								local rightArm = char:FindFirstChild("RightUpperArm")
								local leftArm = char:FindFirstChild("LeftUpperArm")
								local rShoulder = rightArm and rightArm:FindFirstChild("RightShoulder")
								local lShoulder = leftArm and leftArm:FindFirstChild("LeftShoulder")
								if rShoulder and lShoulder then
									if not savedR_C1 then savedR_C1 = rShoulder.C1 end
									if not savedL_C1 then savedL_C1 = lShoulder.C1 end
									local okR = pcall(function()
										rShoulder.C1 = savedR_C1 * CFrame.Angles(math.rad(-90), math.rad(-15), 0)
									end)
									local okL = pcall(function()
										lShoulder.C1 = savedL_C1 * CFrame.new(-0.2, -0.3, -0.5)
									end)
									if not okR or not okL then
										c1Writable = false
									end
								end
							end
						end)

						toolToGive.Equipped:Connect(function()
							isEquipped = true
							savedR_C1 = nil
							savedL_C1 = nil
							pcall(function() LocalPlayer:SetAttribute("Crucified", true) end)
						end)

						toolToGive.Unequipped:Connect(function()
							isEquipped = false
							stopInspect()
							pcall(function() toolToGive.Grip = defaultGrip end)
							local char = LocalPlayer.Character
							if char and savedR_C1 and savedL_C1 then
								local rShoulder = char:FindFirstChild("RightUpperArm") and char.RightUpperArm:FindFirstChild("RightShoulder")
								local lShoulder = char:FindFirstChild("LeftUpperArm") and char.LeftUpperArm:FindFirstChild("LeftShoulder")
								if rShoulder then pcall(function() rShoulder.C1 = savedR_C1 end) end
								if lShoulder then pcall(function() lShoulder.C1 = savedL_C1 end) end
							end
							pcall(function() LocalPlayer:SetAttribute("Crucified", false) end)
						end)

						toolToGive.Destroying:Connect(function()
							isEquipped = false
							stopInspect()
							if renderConn then
								renderConn:Disconnect()
								renderConn = nil
							end
						end)
					end

					local mainGame = require(LocalPlayer.PlayerGui.MainUI.Initiator.Main_Game)
					mainGame.caption("You grab the crucifix.", true)
					task.wait(3)
					mainGame.caption('It has a text on the back: "Made in China"', true)
					task.wait(3)
					mainGame.caption("It only works with custom entities.", true)
				end)
			end)
		end)
	end

	_G.EncounteredEntitiesCount = 0
	local function RecordEntityEncounter(entityName)
		_G.EncounteredEntitiesCount = (_G.EncounteredEntitiesCount or 0) + 1
	end

			local function SetupDeathListener(char)
		local humanoid = char:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.Died:Once(function()
				env.MisDeathCount = (env.MisDeathCount or 0) + 1
				local cause = CaptureDeathCause()
				if cause then
					env.LastDeathCause = cause
				end

				task.wait(2.5)
				pcall(function()
					local mainGame = LocalPlayer:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Initiator", 5):WaitForChild("Main_Game", 5)
					if mainGame then
						task.wait(2)
						require(mainGame).caption("Hardcore Entity ", true)
						task.wait(3.5)
						require(mainGame).caption(string.format("Counter: %d", _G.EncounteredEntitiesCount or 0), true)
					end
				end)
			end)
		end
	end 

	LocalPlayer.CharacterAdded:Connect(SetupDeathListener)
	if LocalPlayer.Character then SetupDeathListener(LocalPlayer.Character) end

	local function Notify(text, bool)
		pcall(function()
			local mainGame = LocalPlayer:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Initiator", 5):WaitForChild("Main_Game", 5)
			if mainGame then
				require(mainGame).caption(text, bool or true)
			end
		end)
	end

Notify("Execute Success", true)

	_G.SeekActive = false
	_G.FigureActive = false
	_G.BossActive = false

	local LastSeekState = false
	local SeekCooldownTimer = 0
	local CachedEntityScripts = {}
	local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")

	-- Visual Script 2 cho Remake: chỉ giữ Death-Sound, RushAmbush, Light-Hardcore, Seek, Figure
	local VisualScripts2 = {
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Death-Sound",
		"https://raw.githubusercontent.com/vokfhehnbfhixiusushiicshshjjjssGSHHDXGX/REBLAHARDCOREDI/refs/heads/main/RushAmbush",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Light-Hardcore",
		"https://raw.githubusercontent.com/Ic1000/Misc/refs/heads/main/ItemModified",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Seek",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Figure",
	}

	local VisualScripts = isRemake and VisualScripts2 or {
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Figure",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Eyes",
		"https://raw.githubusercontent.com/Ic1000/Misc/refs/heads/main/ItemModified",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/ModifierSystem.lua",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Interacting-System",
		"https://raw.githubusercontent.com/KJXJSJJCHHCHFHDHHJCJJDKSKDKOPAPPJD/HAXRHCHHCHCHJSJSLKKKJDPQOIJXHBS/refs/heads/main/MovingPrompt",
		"https://raw.githubusercontent.com/cakmay227-svg/REBLAHARDCOREDI/refs/heads/main/Hidable-Table",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Light-Hardcore",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Death-Sound",
		"https://raw.githubusercontent.com/cakmay227-svg/REBLAHARDCOREDI/refs/heads/main/Hidable-Window",
		"https://raw.githubusercontent.com/vokfhehnbfhixiusushiicshshjjjssGSHHDXGX/REBLAHARDCOREDI/refs/heads/main/RushAmbush",
		"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Seek"
	}

	local EntityScripts = {
		["Rebound"]      = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Rebound.lua",
		["Cease"]        = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Cease.lua",
		["Frostbite"]    = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/FrostBite.lua",
		["Silence"]      = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Silence.lua",
		["Multimonster"] = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Multimonster.lua",
		["Ripper"]       = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Ripper.lua",
		["Shocker"]      = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Shocker.lua",
		["DeerGod"]      = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/DeerGod.lua",
		["Dread"]        = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Dread.lua",
		["A-90"]         = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/A-90.lua",
		["A-200"]     = "https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/A-200.lua"
	}

	local roomConnection = nil
	local function startChecking()
		if roomConnection then return end
		roomConnection = latestRoom.Changed:Connect(function(value)
			if value > 0 then
				local character = LocalPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				pcall(function()
					ReplicatedStorage.GameStats["Player_" .. LocalPlayer.Name].Total.DeathCause.Value = "Hardcore System"
				end)
				local remoteFolder = ReplicatedStorage:FindFirstChild("RemotesFolder")
				if remoteFolder and remoteFolder:FindFirstChild("DeathHint") then
					firesignal(remoteFolder.DeathHint.OnClientEvent, {
						"Remember This...",
						"If Is Loading Asset Then..",
						"Open The Door."
					}, "Blue")
				end
				if humanoid then
					humanoid.Health = 0
				end
			end
		end)
	end

	local function cancelChecking()
		if roomConnection then
			roomConnection:Disconnect()
			roomConnection = nil
		end
	end

	startChecking()

	local hint = Instance.new("Hint")
	hint.Parent = Workspace

	local function EntityCount(tbl)
	local count = 0
	if type(tbl) == "table" then
		for _ in pairs(tbl) do
			count = count + 1
		end
	end
	return count
end

    local AutoCount = EntityCount(EntityScripts)
    local totalAssets = #VisualScripts + AutoCount + 3
	local loadedAssets = 0
	local startTime = os.clock()

		local function UpdateProgress()
		loadedAssets = loadedAssets + 1
		local elapsedTime = string.format("%.2f", os.clock() - startTime)
		hint.Text = string.format("Loading FULL Assets [%d/%d] (%ss)", loadedAssets, totalAssets, elapsedTime)
	end

	hint.Text = "Đang khởi tạo nạp FULL tài nguyên..."

	for i, url in ipairs(VisualScripts) do
		pcall(function() loadstring(game:HttpGet(url))() end)
		UpdateProgress((isRemake and "Visual Script 2 #" or "Visual Script #") .. i)
	end
	
		-- Tỉ lệ gọi Mischievous-Light khi chạy script (0.35 = 35%, chỉnh từ 0 đến 1)
	local mischievousLightChance = 0.25
	if math.random() < mischievousLightChance then
		task.spawn(function()
			pcall(function()
				local code = game:HttpGet("https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Mischievous-Light")
				local fn = loadstring(code)
				if fn then
					fn()
				end
			end)
		end)
	end

	for name, url in pairs(EntityScripts) do
		pcall(function()
			local code = game:HttpGet(url)
			if code and #code > 0 then CachedEntityScripts[name] = code end
		end)
		UpdateProgress("Entity Code: " .. name)
	end

	local InfirmarySoundId = GetGitSoundID("https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Ambience_Infirmary_Entrence.mp3?raw=true", "infermy")
	UpdateProgress("Infirmary Ambience")

	local DarkDepthsSoundId = GetGitSoundID("https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Dark-Depths_Entrencebetter.mp3?raw=true", "dork")
	UpdateProgress("Dark Depths Ambience")

	-- Tắt cơ chế đồ free / ultra rare ngẫu nhiên khi chọn Remake
	if not isRemake then
		task.spawn(function()
			local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
			task.wait(1.5)
			if math.random(1, 100) <= 30 then
				local buffitem = {
					"https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Candle.lua",
					"https://raw.githubusercontent.com/thelostw3r/Scripts/refs/heads/main/PurpleFlashlight.lua",
					"https://raw.githubusercontent.com/binhlforsaken156-sys/Guiding-flash-light/refs/heads/main/Guiding-flash-light.lua",
					"https://raw.githubusercontent.com/aadyian9000/the-thing/main/GoldenGummyFlashlight.lua",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/glitch%20candle",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/glitch%20vial",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/viridis%20vial",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/spiral%20vial",
				}
				pcall(function() loadstring(game:HttpGet(buffitem[math.random(1, #buffitem)]))() end)
			end

			if math.random(1, 400) <= 10 then
				local ultraRareItems = {
					"https://raw.githubusercontent.com/Not-Guestly/Scripts/refs/heads/main/Viridislight-Bottle",
					"https://gist.githubusercontent.com/IdkMyNameLoll/8b05c837bea9effac2554340465b4be1/raw/3f3be0ee72e7f153db39a16a40fa63dce6cde72d/SpiralBottle",
					"https://raw.githubusercontent.com/Not-Guestly/Scripts/refs/heads/main/Viridislight-Jug",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/spiral%20jug",
					"https://raw.githubusercontent.com/cjkdkejjfjfjcjjjcjvjtkrkko92888777/piuyqykpcbbejsjbxhdkkksiaokdjhhsjsjhhxhhd/refs/heads/main/glitcu%20jug",
				}
				pcall(function() loadstring(game:HttpGet(ultraRareItems[math.random(1, #ultraRareItems)]))() end)
			end
		end)
	end

	pcall(function()
		_G.mobile_sprint_config = { usewhileloading = true }
		loadstring(game:HttpGet("https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Sprint.lua"))()
	end)
	UpdateProgress("Sprint System")

	_G.AssetsLoaded = true
	local totalTime = string.format("%.2f", os.clock() - startTime)
	hint.Text = string.format("ĐÃ LOAD FULL 100%% TÀI NGUYÊN! (%s giây) - Bắt đầu chơi!", totalTime)
	task.wait(1.5)
	hint:Destroy()

	cancelChecking()

	Lighting.FogColor = Color3.fromRGB(0, 0, 0)
	Lighting.FogStart = 5
	Lighting.FogEnd = 800

	pcall(function()
		local misc = ReplicatedStorage:FindFirstChild("Misc")
		local eyesFolder = misc and misc:FindFirstChild("Eyes")
		if eyesFolder then
			for _, v in ipairs(eyesFolder:GetDescendants()) do
				if v.Name == "Eye" and v:IsA("Model") then
					local veins = v:FindFirstChild("Veins")
					if veins and veins:FindFirstChild("Decal") then
						veins.Decal.Texture = "rbxassetid://1882220622"
					end
				end
			end
		end
	end)

	local function PreloadLocationSound(locationName, soundId)
		if not soundId or soundId == "" then return end
		pcall(function()
			local soundsFolder = ReplicatedStorage:FindFirstChild("Sounds")
			if not soundsFolder then return end
			if not soundsFolder:FindFirstChild("LA_" .. locationName) then
				local baseSound = soundsFolder:FindFirstChild("LA_The Hotel")
				local cloned = baseSound and baseSound:Clone() or Instance.new("Sound")
				cloned.Name = "LA_" .. locationName
				cloned.SoundId = soundId
				cloned.Parent = soundsFolder
			end
		end)
	end

	local function ShowLocationTitle(locationName, soundId)
		PreloadLocationSound(locationName, soundId)
		pcall(function()
			local initiator = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MainUI"):WaitForChild("Initiator")
			local moduleRef
			if game.PlaceId == 6839171747 then
				local mg = initiator:WaitForChild("Main_Game")
				if mg:FindFirstChild("Reminder") then mg.Reminder.Enabled = true end
				moduleRef = require(mg)
			elseif game.PlaceId == 6516141723 then
				local ml = initiator:WaitForChild("Main_Lobby")
				if ml:FindFirstChild("Reminder") then ml.Reminder.Enabled = true end
				moduleRef = require(ml)
			else
				local mg = initiator:WaitForChild("Main_Game")
				if mg then
					if mg:FindFirstChild("Reminder") then mg.Reminder.Enabled = true end
					moduleRef = require(mg)
				end
			end
			if moduleRef and typeof(moduleRef.titlelocation) == "function" then
				moduleRef.titlelocation(locationName)
			end
		end)
	end

	local DarkDepthsEntered = false

	local function ChangeRoomStyle(room, mode)
		if not room or not room:FindFirstChild("Assets") then return end
		if mode == "Chandelier" then
			for _, v in ipairs(room.Assets:GetDescendants()) do
				if v.Name == "Chandelier" then
					pcall(function() v:Destroy() end)
				end
			end
		end
	end

	task.spawn(function()
		local ambienceDark = Workspace:WaitForChild("Ambience_Dark", 10)
		if ambienceDark then
			ambienceDark.Played:Connect(function()
				DarkDepthsEntered = true
				task.wait(0.01)
				pcall(function()
					local room = Workspace.CurrentRooms:FindFirstChild(tostring(latestRoom.Value))
					if room and room:FindFirstChild("Assets") and room.Assets:FindFirstChild("Light_Fixtures") then
						room.Assets.Light_Fixtures:Destroy()
					end
					ambienceDark:Stop()
					Lighting.FogStart = 10
					Lighting.FogEnd = 10000000
				end)
			end)
		end
	end)

	local CustomPaintings = {
		{ "rbxassetid://11881132074", "Despair" },
		{ "rbxassetid://11881132745", "Odd feline Specimen" },
		{ "rbxassetid://11881654771", "A tryhard..." },
		{ "rbxassetid://7084794697",  "him." }
	}

	local function ApplyRoomPaintings(room)
		if not room or not room:FindFirstChild("Assets") then return end
		local paintings = {}
		for _, child in ipairs(room.Assets:GetChildren()) do
			if child.Name:find("Painting") then
				table.insert(paintings, child)
			end
		end
		if #paintings == 0 then return end
		local targetPainting = paintings[#paintings] or paintings[1]
		if targetPainting and targetPainting:FindFirstChild("Canvas") then
			local chosen = CustomPaintings[math.random(1, #CustomPaintings)]
			local oldPrompt = targetPainting:FindFirstChild("InteractPrompt")
			if oldPrompt then
				local fakePrompt = oldPrompt:Clone()
				fakePrompt.Name = "fakeInteract"
				fakePrompt.Parent = targetPainting
				oldPrompt:Destroy()
				fakePrompt.Triggered:Connect(function()
					Notify(string.gsub('This painting is titled "NAMEOFTHING"', "NAMEOFTHING", chosen[2]), true)
				end)
			end
			pcall(function()
				local surfaceGui = targetPainting.Canvas:FindFirstChildOfClass("SurfaceGui")
				local imgLabel = surfaceGui and surfaceGui:FindFirstChildOfClass("ImageLabel")
				if imgLabel then
					imgLabel.Image = chosen[1]
				end
			end)
		end
	end

 if not isRemake then
	local CurrentRooms = Workspace:WaitForChild("CurrentRooms")
	local function checkRoom(room)
		if not (room:IsA("Model") and room.Name == "0") then return end
		for _, v in ipairs(room:GetDescendants()) do
			if v:IsA("Model") and v.Name == "Luggage_Cart_Crouch" then
				v:Destroy()
			end
		end
	end
	if CurrentRooms:FindFirstChild("0") then
		checkRoom(CurrentRooms["0"])
	end
 end

	local function LoadGitAudio(url, fileName)
		local filePath = tostring(fileName) .. ".mp3"
		pcall(function()
			if not isfile or not isfile(filePath) then
				writefile(filePath, game:HttpGet(url))
			end
		end)
		local customAssetFn = getcustomasset or getsynasset
		if customAssetFn then
			local ok, asset = pcall(customAssetFn, filePath)
			if ok and asset then
				return asset
			end
		end
		return ""
	end

	local SeekSoundId = LoadGitAudio(
		"https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Here%20i%20come%20but%20WHAT%20THE%20FUCK.mp3?raw=true",
		"customObject_Sound_NewSeek"
	)
	local FigureAmbienceId = LoadGitAudio(
		"https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Figure%20Ambience.mp3?raw=true",
		"customObject_Sound_NewFigure"
	)
	local FigureEndId = LoadGitAudio(
		"https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Figure%20End.mp3?raw=true",
		"customObject_Sound_NewFigureEnd"
	)
	local FigureStartId = LoadGitAudio(
		"https://github.com/Sosnen/Ping-s-Dumbass-projects-/blob/main/Figure%20Start.mp3?raw=true",
		"customObject_Sound_NewFigureStart"
	)

	Workspace.DescendantAdded:Connect(function(desc)
		if not desc:IsA("Sound") or not desc.Parent then return end
		if desc.Name == "SeekMusic" and desc.Parent.Name == "SeekMovingNewClone" and SeekSoundId ~= "" then
			desc.Volume = 2.2
			desc.SoundId = SeekSoundId
		elseif desc.Parent.Name == "FigureSetup" then
			if desc.Name == "Ambience" and FigureAmbienceId ~= "" then
				desc.SoundId = FigureAmbienceId
			elseif desc.Name == "AmbienceEnd" and FigureEndId ~= "" then
				desc.SoundId = FigureEndId
			elseif desc.Name == "AmbienceStart" and FigureStartId ~= "" then
				desc.SoundId = FigureStartId
			end
		end
	end)

	local function HasScaryWall()
		if Workspace:FindFirstChild("ScaryWall") then return true end
		local roomsFolder = Workspace:FindFirstChild("CurrentRooms")
		if roomsFolder then
			for _, room in ipairs(roomsFolder:GetChildren()) do
				if room:FindFirstChild("ScaryWall", true) then return true end
			end
		end
		if Workspace:FindFirstChild("ScaryWall", true) then return true end
		return false
	end

	local function IsMidGame()
		return latestRoom.Value >= 35 and latestRoom.Value < 50
	end

	local function IsUnsafeRoom(allowFigure)
		local currentRoomVal = latestRoom.Value
		local currentRoomsFolder = Workspace:FindFirstChild("CurrentRooms")
		local roomModel = currentRoomsFolder and currentRoomsFolder:FindFirstChild(tostring(currentRoomVal))
		local roomAssets = roomModel and roomModel:FindFirstChild("Assets")

		local hasSeek = Workspace:FindFirstChild("SeekMovingNewClone") or Workspace:FindFirstChild("SeekMoving") or HasScaryWall() or Workspace:FindFirstChild("Seek") ~= nil
		local hasFigure = roomModel and roomModel:FindFirstChild("FigureSetup") or Workspace:FindFirstChild("Figure") ~= nil or Workspace:FindFirstChild("FigureRig") ~= nil
		local hasNest = roomModel and roomModel:FindFirstChild("_NestHandler")
		local hasShop = roomAssets and roomAssets:FindFirstChild("ShopProps")

		if allowFigure then
			return hasSeek or hasNest or hasShop
		end
		return hasSeek or hasFigure or hasNest or hasShop
	end

	local function CheckBossStatus()
		local currentRoomVal = latestRoom.Value
		local seekPresent = Workspace:FindFirstChild("SeekMoving") or Workspace:FindFirstChild("SeekMovingNew") or HasScaryWall() or Workspace:FindFirstChild("Seek") ~= nil
		local figurePresent = Workspace:FindFirstChild("Figure") ~= nil or Workspace:FindFirstChild("FigureRig") ~= nil or currentRoomVal == 50 or currentRoomVal == 100

		if LastSeekState and not seekPresent then
			SeekCooldownTimer = tick() + 6
		end
		LastSeekState = seekPresent

		_G.SeekActive = seekPresent
		_G.FigureActive = figurePresent
		_G.BossActive = (seekPresent or figurePresent)
		return _G.BossActive
	end

	task.spawn(function()
		while task.wait(0.3) do CheckBossStatus() end
	end)

	local function SafeSpawnEntity(entityName, allowDuringFigure)
		if IsUnsafeRoom(allowDuringFigure) or tick() < SeekCooldownTimer then return end
		--(entityName)
		RecordEntityEncounter(entityName)
		pcall(function()
			local scriptContent = CachedEntityScripts[entityName] or game:HttpGet(EntityScripts[entityName])
			local loadedScript = loadstring(scriptContent)
			if loadedScript then loadedScript() end
		end)
	end

--New Cease System
	local function IsCeaseRushFloor()
		local gameDataObj = ReplicatedStorage:FindFirstChild("GameData")
		local floorObj = gameDataObj and gameDataObj:FindFirstChild("Floor")
		if not floorObj then return false end
		local f = tostring(floorObj.Value):lower()
		return f == "hotel" or f == "mines" or f == "retro"
	end

	local ceaseRushChance = 0.4 -- Tỉ lệ trúng true (0.4 = 40%, chỉnh tùy ý từ 0 đến 1)

	Workspace.DescendantRemoving:Connect(function(obj)
		if obj and obj.Name == "RushMoving" and IsCeaseRushFloor() then
			local rollTrue = math.random() < ceaseRushChance
			if not rollTrue then
				return -- Trúng false thì bỏ qua
			end

			task.delay(10, function()
				if IsCeaseRushFloor() and not IsUnsafeRoom(false) and tick() >= SeekCooldownTimer and not Workspace:FindFirstChild("Cease") then
					local code = CachedEntityScripts["Cease"] or (EntityScripts["Cease"] and game:HttpGet(EntityScripts["Cease"]))
					if code then
					--("Cease")
						RecordEntityEncounter("Cease")
						pcall(function()
							local fn = loadstring(code)
							if fn then fn() end
						end)
					end
				end
			end)
		end
	end)

	--// KHI BẬT REMAKE: Bỏ cơ chế chance & bỏ env buff thực thể, dùng timer Min/Max + giữ spawn an toàn
	if isRemake then
		local remakeTimers = {
			["Shocker"]      = { min = 30, max = 70, minRoom = 1, allowFigure = false, requiredroomchanged = false },
			["A-90"]         = { min = 90, max = 180, minRoom = 1, allowFigure = false, requiredroomchanged = false },
			["Rebound"]      = { min = 335 / 2, max = 335, minRoom = 1, allowFigure = false, requiredroomchanged = true },
			["Frostbite"]    = { min = 365 / 2, max = 365, minRoom = 1, allowFigure = false, requiredroomchanged = true },
			["Ripper"]       = { min = 260 / 2, max = 260, minRoom = 1, allowFigure = false, requiredroomchanged = true },
			["DeerGod"]      = { min = 450 / 2, max = 450, minRoom = 1, allowFigure = false, requiredroomchanged = false },
			["Silence"]      = { min = 660 / 2, max = 660, minRoom = 1, allowFigure = false, requiredroomchanged = false },
			["Dread"]        = { min = 650 / 2, max = 650, minRoom = 1, allowFigure = false, requiredroomchanged = true },
			["Cease"]        = { min = 300 / 2, max = 300, minRoom = 1, allowFigure = false, requiredroomchanged = false },
			["Multimonster"] = { min = 636 / 2, max = 636, minRoom = 1, allowFigure = true,  requiredroomchanged = false },
			["A-200"]   = { min = 600, max = 1000, minRoom = 1, allowFigure = false, requiredroomchanged = true },
		}

		for entityName, cfg in pairs(remakeTimers) do
    if EntityScripts[entityName] and not (entityName == "Cease" and IsCeaseRushFloor()) then  
				task.spawn(function()
					while true do
						task.wait(math.random(cfg.min, cfg.max))

						-- Nếu bật requiredroomchanged: bắt buộc đợi người chơi mở cửa sang phòng mới sau khi hết timer
						if cfg.requiredroomchanged then
							local roomBeforeOpen = latestRoom.Value
							repeat
								latestRoom.Changed:Wait()
							until latestRoom.Value ~= roomBeforeOpen
						end

						local roomVal = latestRoom.Value
						local inCleanupZone = (roomVal >= 47 and roomVal < 52) or (roomVal >= 97 and roomVal < 100)

						if roomVal >= (cfg.minRoom or 1)
							and not inCleanupZone
							and not IsUnsafeRoom(cfg.allowFigure == true)
							and tick() >= SeekCooldownTimer
							and not Workspace:FindFirstChild(entityName)
						then
							local code = CachedEntityScripts[entityName] or game:HttpGet(EntityScripts[entityName])
							if code then
							--(entityName)
								RecordEntityEncounter(entityName)
								pcall(function()
									local fn = loadstring(code)
									if fn then fn() end
								end)
							end
						end
					end
				end)
			end
		end
	else
		task.spawn(function()
			while true do
				task.wait(math.random(30, 75))
				if not IsUnsafeRoom(false) and tick() >= SeekCooldownTimer then
					pcall(function()
						if not Workspace:FindFirstChild("Shocker") then
						--("Shocker")
							RecordEntityEncounter("Shocker")
							local scriptContent = CachedEntityScripts["Shocker"] or game:HttpGet(EntityScripts["Shocker"])
							local loadedScript = loadstring(scriptContent)
							if loadedScript then loadedScript() end
						end
					end)
				end
			end
		end)

		task.spawn(function()
			while true do
				task.wait(math.random(200, 600))
				local currentRoomVal = latestRoom.Value
				local inCleanupZone = (currentRoomVal >= 97 and currentRoomVal < 100)
				if currentRoomVal >= 53 and not inCleanupZone and not IsUnsafeRoom(false) and tick() >= SeekCooldownTimer then
					pcall(function()
						if not Workspace:FindFirstChild("A-90") then
						--("A-90")
							RecordEntityEncounter("A-90")
							local scriptContent = CachedEntityScripts["A-90"] or game:HttpGet(EntityScripts["A-90"])
							local loadedScript = loadstring(scriptContent)
							if loadedScript then loadedScript() end
						end
					end)
				end
			end
		end)
		
		task.spawn(function()
			while true do
				task.wait(math.random(600, 1000))
				local currentRoomVal = latestRoom.Value
				local inCleanupZone = (currentRoomVal >= 47 and currentRoomVal < 51) or (currentRoomVal >= 97 and currentRoomVal < 100)
				if currentRoomVal >= 1 and not inCleanupZone and not IsUnsafeRoom(false) and tick() >= SeekCooldownTimer then
					pcall(function()
						if not Workspace:FindFirstChild("A-200") then
						--("A-200")
							RecordEntityEncounter("A-200")
							local scriptContent = CachedEntityScripts["A-200"] or game:HttpGet(EntityScripts["A-200"])
							local loadedScript = loadstring(scriptContent)
							if loadedScript then loadedScript() end
						end
					end)
				end
			end
		end)
	end

	-- Tắt cơ chế Floor 2 khi chọn Remake
	if not isRemake then
		task.spawn(function()
			if ReplicatedStorage.GameData.Floor.Value == "Hotel" then
				pcall(function() loadstring(game:HttpGet("https://raw.githubusercontent.com/Ic1000/Hardcore-Modes/refs/heads/main/Floor2Theme"))() end)
			end
		end)
	end

	latestRoom.Changed:Connect(function(roomVal)
		local currentRooms = Workspace:FindFirstChild("CurrentRooms")
		local roomObj = currentRooms and currentRooms:FindFirstChild(tostring(roomVal))
		local Flor = ReplicatedStorage.GameData.Floor

		if roomObj and Flor.Value == "Hotel" then
			task.spawn(function()
				if roomVal > 52 or DarkDepthsEntered then
					ChangeRoomStyle(roomObj, "Chandelier")
				end
				local assets = roomObj:FindFirstChild("Assets")
				if roomVal == 49 then
					ShowLocationTitle("The Library", "rbxassetid://1835274270")
				elseif roomVal > 64 and roomVal < 80 and assets and assets:FindFirstChild("Bed_Infirmary") then
					ShowLocationTitle("The Infirmary", InfirmarySoundId)
				elseif roomVal > 80 and roomVal < 99 and assets and assets:FindFirstChild("Garden_LanternUnique") then
					ShowLocationTitle("The CourtYard", "rbxassetid://7132953277")
				end
				if roomVal == 53 then
					DarkDepthsEntered = true
					ShowLocationTitle("The Dark Depths", DarkDepthsSoundId)
				elseif roomVal == 90 then
					ShowLocationTitle("The Lonely Garden", "rbxassetid://1847269119")
				elseif roomVal == 100 then
					ShowLocationTitle("The Abandoned Power Station", "rbxassetid://1837449237")
				end
				ApplyRoomPaintings(roomObj)
			end)
		end

		if roomVal <= 7 then return end
		if (roomVal >= 47 and roomVal < 52) or (roomVal >= 97 and roomVal < 100) then
			return
		end

		if not isRemake then
			task.spawn(function()
				task.wait(0.4)
				if PlayerHasCrucifix() or Workspace:FindFirstChild("Cruxy") then return end
				if currentRooms then
					local room = currentRooms:FindFirstChild(tostring(roomVal))
					if room and room:FindFirstChild("Assets") then
						pcall(function()
							for _, asset in ipairs(room.Assets:GetDescendants()) do
								if asset.Name == "Table" or asset.Name == "Rooms_Table" or asset.Name == "Room_Table" then
									local mainPart = asset:FindFirstChild("Main") or asset.PrimaryPart or asset:FindFirstChildWhichIsA("BasePart")
									if mainPart and math.random(1, 100) <= 5 then
										spawncruxy(mainPart)
										break
									end
								end
							end
						end)
					end
				end
			end)
		end
		
		if isRemake then return end

		task.spawn(function()
			task.wait(IsMidGame() and math.random(0.5, 1.5) or math.random(1, 3))
			local isFigureRoom = (roomVal == 50 or roomVal == 100)
			if IsUnsafeRoom(isFigureRoom) or tick() < SeekCooldownTimer then return end

			local isFreezingCold = (env.FreezingCold == true) or (_G.FreezingCold == true)
			local isRebounding = (env.Rebounding == true) or (_G.Rebounding == true)

			local reboundWeight = isRebounding and 12 or 2
			local frostbiteWeight = isFreezingCold and 20 or 6
			local silenceWeight = 6
			local ceaseWeight = IsCeaseRushFloor() and 0 or 5
			local ripperWeight = 7
			local multimonsterWeight = 4
			local deerGodWeight = 3
			local dreadWeight = (roomVal >= 51) and 4 or 1

			local totalWeight = reboundWeight + frostbiteWeight + silenceWeight + ceaseWeight + ripperWeight + multimonsterWeight + deerGodWeight + dreadWeight
			local roll = math.random(1, totalWeight)

			if roll <= reboundWeight then
				SafeSpawnEntity("Rebound")
			elseif roll <= reboundWeight + frostbiteWeight then
				SafeSpawnEntity("Frostbite")
			elseif roll <= reboundWeight + frostbiteWeight + silenceWeight then
				SafeSpawnEntity("Silence")
			elseif roll <= reboundWeight + frostbiteWeight + silenceWeight + ceaseWeight then
				SafeSpawnEntity("Cease")
			elseif roll <= reboundWeight + frostbiteWeight + silenceWeight + ceaseWeight + ripperWeight then
				SafeSpawnEntity("Ripper")
			elseif roll <= reboundWeight + frostbiteWeight + silenceWeight + ceaseWeight + ripperWeight + multimonsterWeight then
				SafeSpawnEntity("Multimonster", true)
			elseif roll <= reboundWeight + frostbiteWeight + silenceWeight + ceaseWeight + ripperWeight + multimonsterWeight + deerGodWeight then
				SafeSpawnEntity("DeerGod")
			elseif dreadWeight > 0 then
				SafeSpawnEntity("Dread")
			end
		end)
	end)

		local roomsFolder = Workspace:WaitForChild("CurrentRooms")
	local SavedClones = {}

	local function syncRoomNodes(room)
		if not room or not room.Parent or SavedClones[room] then return end

		local pathfindNodes = room:FindFirstChild("PathfindNodes")
		local nodes = room:FindFirstChild("Nodes")

		if pathfindNodes and not nodes then
			local children = pathfindNodes:GetChildren()
			if #children == 0 then return end
			local alias = pathfindNodes:Clone()
			alias.Name = "Nodes"
			alias.Parent = room
			SavedClones[room] = alias
		elseif nodes and not pathfindNodes then
			local children = nodes:GetChildren()
			if #children == 0 then return end
			local alias = nodes:Clone()
			alias.Name = "PathfindNodes"
			alias.Parent = room
			SavedClones[room] = alias
		end
	end

	for _, room in ipairs(roomsFolder:GetChildren()) do
		syncRoomNodes(room)
	end

	roomsFolder.ChildAdded:Connect(function(room)
		task.spawn(function()
			local pf = room:WaitForChild("PathfindNodes", 5)
			if pf then
				task.wait(0.25) -- đợi các node con bên trong load đủ
				syncRoomNodes(room)
			end
		end)
	end)

	roomsFolder.ChildRemoved:Connect(function(room)
		if SavedClones[room] then
			pcall(function() SavedClones[room]:Destroy() end)
			SavedClones[room] = nil
		end
	end)

	latestRoom.Changed:Wait()

	if not isRemake then
		task.spawn(function()
			local defaultSound = Instance.new("Sound")
			defaultSound.Name = "AmbientSound"
			defaultSound.SoundId = "rbxassetid://9113731836"
			defaultSound.Volume = 1.8
			defaultSound.PlaybackSpeed = 1
			defaultSound.Looped = true
			defaultSound.Parent = SoundService
			defaultSound:Play()

			local okAudio, soundAsset = pcall(function()
				return GetGitSoundID("https://raw.githubusercontent.com/thelostw3r/ScriptsForMyModes/main/FragmentedHotel.mp3", "FragHotel")
			end)
			if okAudio and typeof(soundAsset) == "string" and soundAsset ~= "" then
				local customAudioInstance = Instance.new("Sound")
				customAudioInstance.Name = "FragmentedHotelAudio"
				customAudioInstance.SoundId = soundAsset
				customAudioInstance.Looped = false
				customAudioInstance.Volume = 2
				customAudioInstance.Parent = SoundService
				customAudioInstance:Play()
			end
		end)
	end

	if not isRemake then
		task.spawn(function()
			local mainUI = LocalPlayer.PlayerGui:FindFirstChild("MainUI")
			if mainUI then
				local mainFrame = mainUI:FindFirstChild("MainFrame")
				local introTextTemplate = mainFrame and mainFrame:FindFirstChild("IntroText")
				if introTextTemplate then
					local introClone = introTextTemplate:Clone()
					introClone.Parent = mainUI
					introClone.Name = "HardcoreIntro"
					introClone.Visible = true
					introClone.Text = "Hardcore Hotel"
					introClone.TextTransparency = 0
					pcall(function()
						TweenService:Create(introClone.Underline, TweenInfo.new(3), {Size = UDim2.new(0.7, 0, 0.015, 6)}):Play()
						task.wait(5)
						TweenService:Create(introClone.Underline, TweenInfo.new(1.3), {Size = UDim2.new(0.44, 0, 0.015, 6)}):Play()
						task.wait(1)
						TweenService:Create(introClone.Underline, TweenInfo.new(2), {ImageTransparency = 1}):Play()
						TweenService:Create(introClone, TweenInfo.new(2), {TextTransparency = 1}):Play()
						TweenService:Create(introClone.Underline, TweenInfo.new(7), {Size = UDim2.new(0, 0, 0.015, 6)}):Play()
						task.wait(2.3)
					end)
					introClone.Visible = false
					task.wait(0.5)
					introClone:Destroy()
				end
			end
		end)
	end

	-- Caption khởi đầu: khi bấm Remake chỉ giữ các đoạn cốt lõi
	Notify("Hardcore Initiated", true)
	task.wait(3)
	Notify("Original Hardcore Made by noonie#0001 (Scripter) and Ping#1841 (Music composer and Modeler)", true)
	task.wait(3)

	if isRemake then
		Notify("This is recreation...", true)
		task.wait(3)
		Notify("Made By Dat(Unofficial)", true)
		task.wait(3)
		Notify("Original Remake By Jay¿¿?? and Zenith??¿¿", true)
		task.wait(3)
		Notify("Good luck!", true)
		return
	end

	Notify("Made By Dat(Unofficial)", true)
	task.wait(3)
	Notify("This is recreation..., not original", true)
	task.wait(math.random(8, 19))

	local randomNotifications = {
		"who tf is joe?!?!", "who th is joe????", "thinknoodles used a script executor for his shears video. ban him now!!!",
		"Good luck!", "!Luck good", "Also try AREA:001!", "🦬 Laser Boars", "Freak L_0 All my homies hate L_0",
		"ew what is dat fit?? retrosloop detected eww!", "Do Not.", "Not Do",
		"Five Nights at Freddy's, Is this where you want to be? I just don't get it!!! Why do you want to stay?",
		"Have fun! (you wont)", "can you send me a krampus key please i dreamed of having it please",
		"Fun have? (wont you!)", "The cute kitties are already behind you (this is your cue to run)",
		"Holy Crap... Lois.. I'm Balling", "hog.", "goh.", "key key key",
		"CEASE your movement. HALT your movement.",
		"it will cost 4353487543987543853485 knobs to open the next door",
		"pathfinding broke for over 2 years, to the hardcore lightstand. so hardcore",
		"@geodude what's up just curious totally wasn't pinging you for a krampus key 🥺 I wannar krampus\nkiwi hasn't released the haste script",
		"RUN.", "NUR.", "#### L_0 All my homies hate L_0", "Holy ####... Lois",
		"Extra help by realCat#3509", "Eat bricks and cook the microwave", "ur fit is so fire 🔥🔥🔥",
		"hello ! it me ! pease !", "BETTER THAN MAYHEM FIGHT ME MIST >:3",
		"lolmat can i get automatic graphication - freeman", "The malevolent rug guys"
	}

	Notify(randomNotifications[math.random(1, #randomNotifications)], true)
end

--// TẠO BẢNG UI CHỌN MODE: LOAD GIẢ MƯỢT + KIỂM TRA THẬT + ĐẠT 100% TỰ DESTROY GUI
local function openModeSelector()
	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	local oldGui = playerGui:FindFirstChild("ModeSelectorUI")
	if oldGui then oldGui:Destroy() end

	if #MODES < 1 or #MODES > 4 then
		error("Số lượng mode phải từ 1 đến 4.")
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ModeSelectorUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local mainCard = Instance.new("Frame")
	mainCard.Name = "MainCard"
	mainCard.AnchorPoint = Vector2.new(0.5, 0.5)
	mainCard.Position = UDim2.new(0.5, 0, 0.5, 0)
	mainCard.Size = UDim2.new(0, 440, 0, 316)
	mainCard.BackgroundColor3 = Color3.fromRGB(24, 22, 26)
	mainCard.BorderSizePixel = 0
	mainCard.Visible = true -- Hiện ngay thanh load khi bật script
	mainCard.Parent = screenGui

	Instance.new("UICorner", mainCard).CornerRadius = UDim.new(0, 12)
	local cardStroke = Instance.new("UIStroke", mainCard)
	cardStroke.Color = Color3.fromRGB(80, 75, 90)
	cardStroke.Thickness = 1.5

	-- Kéo thả di chuyển bảng UI
	do
		local dragging = false
		local dragInput = nil
		local dragStart = nil
		local startPos = nil

		mainCard.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = mainCard.Position

				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end)

		mainCard.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and input == dragInput then
				local delta = input.Position - dragStart
				mainCard.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end)
	end

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "ToggleUI"
	toggleBtn.AnchorPoint = Vector2.new(1, 0)
	toggleBtn.Position = UDim2.new(1, -12, 0, 10)
	toggleBtn.Size = UDim2.new(0, 74, 0, 26)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(52, 48, 62)
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 11
	toggleBtn.TextColor3 = Color3.fromRGB(245, 242, 250)
	toggleBtn.Text = "Ẩn UI"
	toggleBtn.Parent = screenGui
	Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 6)

	toggleBtn.MouseButton1Click:Connect(function()
		mainCard.Visible = not mainCard.Visible
		toggleBtn.Text = mainCard.Visible and "Ẩn UI" or "Mở UI"
	end)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -96, 0, 32)
	titleLbl.Position = UDim2.new(0, 12, 0, 10)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 18
	titleLbl.TextColor3 = Color3.fromRGB(245, 242, 250)
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = "CHỌN MODE"
	titleLbl.Parent = mainCard

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -24, 0, 18)
	subLbl.Position = UDim2.new(0, 12, 0, 42)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 12
	subLbl.TextColor3 = Color3.fromRGB(165, 160, 175)
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.Text = "Đang khởi tạo giao diện..."
	subLbl.Parent = mainCard

	local modesArea = Instance.new("Frame")
	modesArea.Name = "ModesArea"
	modesArea.Position = UDim2.new(0, 12, 0, 66)
	modesArea.Size = UDim2.new(1, -24, 0, 118)
	modesArea.BackgroundTransparency = 1
	modesArea.Parent = mainCard

	local topRow = Instance.new("Frame")
	topRow.Name = "TopRow"
	topRow.Size = UDim2.new(1, 0, 0, 54)
	topRow.Position = UDim2.new(0, 0, 0, 0)
	topRow.BackgroundTransparency = 1
	topRow.Parent = modesArea

	local bottomRow = Instance.new("Frame")
	bottomRow.Name = "BottomRow"
	bottomRow.Size = UDim2.new(1, 0, 0, 54)
	bottomRow.Position = UDim2.new(0, 0, 0, 62)
	bottomRow.BackgroundTransparency = 1
	bottomRow.Parent = modesArea

	local barBg = Instance.new("Frame")
	barBg.Name = "ProgressBg"
	barBg.Position = UDim2.new(0, 12, 0, 192)
	barBg.Size = UDim2.new(1, -24, 0, 14)
	barBg.BackgroundColor3 = Color3.fromRGB(35, 33, 40)
	barBg.BorderSizePixel = 0
	barBg.Parent = mainCard
	Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

	local barFill = Instance.new("Frame")
	barFill.Name = "ProgressFill"
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(90, 175, 255)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

	local pctLbl = Instance.new("TextLabel")
	pctLbl.Name = "ProgressLabel"
	pctLbl.Size = UDim2.new(1, -24, 0, 16)
	pctLbl.Position = UDim2.new(0, 12, 0, 208)
	pctLbl.BackgroundTransparency = 1
	pctLbl.Font = Enum.Font.GothamMedium
	pctLbl.TextSize = 11
	pctLbl.TextColor3 = Color3.fromRGB(190, 188, 200)
	pctLbl.TextXAlignment = Enum.TextXAlignment.Left
	pctLbl.TextTruncate = Enum.TextTruncate.AtEnd
	pctLbl.Text = "0%"
	pctLbl.Parent = mainCard

	local logBox = Instance.new("ScrollingFrame")
	logBox.Name = "RealtimeLog"
	logBox.Position = UDim2.new(0, 12, 0, 226)
	logBox.Size = UDim2.new(1, -24, 0, 78)
	logBox.BackgroundColor3 = Color3.fromRGB(16, 15, 19)
	logBox.BorderSizePixel = 0
	logBox.ScrollBarThickness = 3
	logBox.CanvasSize = UDim2.new(0, 0, 0, 0)
	logBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
	logBox.Parent = mainCard
	Instance.new("UICorner", logBox).CornerRadius = UDim.new(0, 6)

	local logLayout = Instance.new("UIListLayout", logBox)
	logLayout.Padding = UDim.new(0, 2)
	logLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local logOrder = 0
	local function pushLog(msg, color)
		if not screenGui or not screenGui.Parent then return end
		logOrder += 1
		local line = Instance.new("TextLabel")
		line.LayoutOrder = logOrder
		line.Size = UDim2.new(1, -8, 0, 15)
		line.BackgroundTransparency = 1
		line.Font = Enum.Font.Code
		line.TextSize = 11
		line.TextWrapped = false
		line.TextTruncate = Enum.TextTruncate.AtEnd
		line.TextColor3 = color or Color3.fromRGB(210, 210, 220)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Text = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(msg))
		line.Parent = logBox
		task.defer(function()
			if logBox and logBox.Parent then
				logBox.CanvasPosition = Vector2.new(0, math.max(0, logBox.AbsoluteCanvasSize.Y - logBox.AbsoluteWindowSize.Y))
			end
		end)
	end

	local function setProgress(current, total, statusText, color)
		if not barFill or not barFill.Parent or not pctLbl or not pctLbl.Parent then return end
		local ratio = math.clamp(current / math.max(total, 1), 0, 1)
		barFill.BackgroundColor3 = color or Color3.fromRGB(90, 175, 255)
		barFill.Size = UDim2.new(ratio, 0, 1, 0)
		pctLbl.TextColor3 = color or Color3.fromRGB(190, 188, 200)
		pctLbl.Text = string.format("%s — %d%%", statusText or "Đang tải", math.floor(ratio * 100))
	end

	local function showRealError(errMsg)
		local errStr = tostring(errMsg)
		warn("[Hardcore System] " .. errStr)
		setProgress(100, 100, "LỖI: " .. errStr, Color3.fromRGB(255, 95, 95))
		pushLog("❌ LỖI: " .. errStr, Color3.fromRGB(255, 105, 105))
	end

	local function GetCurrentFloorString()
		local gameDataObj = ReplicatedStorage:FindFirstChild("GameData")
		local floorObj = gameDataObj and gameDataObj:FindFirstChild("Floor")
		if floorObj then
			return tostring(floorObj.Value)
		end
		return "Unknown"
	end

	local function IsValidDoorsGame()
		local gameDataObj = ReplicatedStorage:FindFirstChild("GameData")
		local currentRoomsObj = Workspace:FindFirstChild("CurrentRooms")
		local latestRoomObj = gameDataObj and gameDataObj:FindFirstChild("LatestRoom")
		if not gameDataObj or not currentRoomsObj or not latestRoomObj then
			return false
		end
		if #currentRoomsObj:GetChildren() == 0 and latestRoomObj.Value == 0 then
			return false
		end
		return true
	end

	--// 1. THANH LOAD GUI GIẢ KHI BẬT SCRIPT (0% -> 100%) + KIỂM TRA LỖI THẬT
	local bootSteps = {
		{ p = 25,  msg = "Đang kiểm tra môi trường..." },
		{ p = 55,  msg = "Đang đọc dữ liệu phòng & Floor..." },
		{ p = 85,  msg = "Đang dựng bảng chọn mode..." },
		{ p = 100, msg = "Load GUI hoàn tất 100%!" },
	}

	for _, step in ipairs(bootSteps) do
		setProgress(step.p, 100, step.msg)
		pushLog(step.msg, Color3.fromRGB(170, 200, 255))
		task.wait(0.16)
	end

	local floorValueStr = GetCurrentFloorString()
	local floorTagText = "." .. floorValueStr .. "."

	if not env or not LocalPlayer or not IsValidDoorsGame() then
		showRealError("Game chưa hợp lệ hoặc chưa vào ván DOORS (" .. floorTagText .. ")")
		task.wait(2.5)
		if screenGui then screenGui:Destroy() end
		return
	end

	local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	if not char then
		showRealError("Không tìm thấy Character của người chơi.")
		task.wait(2.5)
		if screenGui then screenGui:Destroy() end
		return
	end

	subLbl.Text = "Floor: " .. floorTagText .. " • Kéo khung để di chuyển • Chọn 1 mode"
	pushLog("Sẵn sàng — Floor hiện tại: " .. floorTagText, Color3.fromRGB(130, 240, 160))

	local pendingMode = nil
	local chosenMode = nil
	local isStarting = false
	local modeButtons = {}

	-- Popup xác nhận Chơi / Hủy
	local confirmCard = Instance.new("Frame")
	confirmCard.Name = "ConfirmModeCard"
	confirmCard.AnchorPoint = Vector2.new(0.5, 0.5)
	confirmCard.Position = UDim2.new(0.5, 0, 0.5, 0)
	confirmCard.Size = UDim2.new(0, 260, 0, 132)
	confirmCard.BackgroundColor3 = Color3.fromRGB(30, 28, 34)
	confirmCard.BorderSizePixel = 0
	confirmCard.Visible = false
	confirmCard.ZIndex = 10
	confirmCard.Parent = screenGui
	Instance.new("UICorner", confirmCard).CornerRadius = UDim.new(0, 10)
	local cfStroke = Instance.new("UIStroke", confirmCard)
	cfStroke.Color = Color3.fromRGB(120, 110, 140)
	cfStroke.Thickness = 1.5

	local confirmTitle = Instance.new("TextLabel")
	confirmTitle.Size = UDim2.new(1, -16, 0, 56)
	confirmTitle.Position = UDim2.new(0, 8, 0, 8)
	confirmTitle.BackgroundTransparency = 1
	confirmTitle.Font = Enum.Font.GothamBold
	confirmTitle.TextSize = 13
	confirmTitle.TextWrapped = true
	confirmTitle.TextColor3 = Color3.fromRGB(245, 242, 250)
	confirmTitle.ZIndex = 11
	confirmTitle.Text = "Xác nhận chạy mode?"
	confirmTitle.Parent = confirmCard

	local playBtn = Instance.new("TextButton")
	playBtn.Name = "PlayBtn"
	playBtn.Position = UDim2.new(0, 12, 1, -44)
	playBtn.Size = UDim2.new(0.5, -18, 0, 34)
	playBtn.BackgroundColor3 = Color3.fromRGB(65, 145, 95)
	playBtn.BorderSizePixel = 0
	playBtn.Font = Enum.Font.GothamBold
	playBtn.TextSize = 13
	playBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	playBtn.Text = "Chơi"
	playBtn.ZIndex = 11
	playBtn.Parent = confirmCard
	Instance.new("UICorner", playBtn).CornerRadius = UDim.new(0, 7)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Name = "CancelBtn"
	cancelBtn.Position = UDim2.new(0.5, 6, 1, -44)
	cancelBtn.Size = UDim2.new(0.5, -18, 0, 34)
	cancelBtn.BackgroundColor3 = Color3.fromRGB(150, 58, 66)
	cancelBtn.BorderSizePixel = 0
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 13
	cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancelBtn.Text = "Hủy"
	cancelBtn.ZIndex = 11
	cancelBtn.Parent = confirmCard
	Instance.new("UICorner", cancelBtn).CornerRadius = UDim.new(0, 7)

	local function setModeButtonsEnabled(enabled)
		for _, b in ipairs(modeButtons) do
			b.Active = enabled
			b.TextTransparency = enabled and 0 or 0.45
		end
	end

	--// 2. KHI BẤM CHƠI: LOAD GIẢ 0% -> 100% + CHẠY THẬT + ĐẠT 100% TỰ DESTROY GUI
		local function startSelectedMode(modeData)
		if isStarting then return end
		isStarting = true
		chosenMode = modeData
		confirmCard.Visible = false
		setModeButtonsEnabled(false)

		if modeData.Flag and modeData.Flag ~= "" then
			env[modeData.Flag] = true
			_G[modeData.Flag] = true
		end
		env.SelectedMode = modeData.Name
		_G.SelectedMode = modeData.Name

		pushLog("Đang khởi chạy mode: " .. tostring(modeData.Name) .. " (" .. floorTagText .. ")", Color3.fromRGB(130, 240, 160))

		local earlyError = nil

		task.spawn(function()
			local ok, err = pcall(runMainScript)
			if not ok then
				earlyError = tostring(err)
				warn("[Hardcore System] Lỗi trong mode '" .. tostring(modeData.Name) .. "': " .. earlyError)
				_G.HardcoreScriptExecuted = nil
				local initObj = Workspace:FindFirstChild("HardcoreInit")
				if initObj then pcall(function() initObj:Destroy() end) end
			end
		end)

		local modeSteps = {
			{ p = 25,  msg = "Đang áp dụng cờ mode..." },
			{ p = 55,  msg = "Đang chuẩn bị thực thể & âm thanh..." },
			{ p = 85,  msg = "Đang hoàn tất khởi chạy..." },
			{ p = 100, msg = "Hoàn tất 100%! Đang tắt GUI..." },
		}

		for _, step in ipairs(modeSteps) do
			if earlyError then
				break
			end
			setProgress(step.p, 100, step.msg)
			pushLog(step.msg, Color3.fromRGB(170, 205, 255))
			task.wait(0.18)
		end

		if earlyError then
			isStarting = false
			chosenMode = nil
			pendingMode = nil
			setModeButtonsEnabled(true)
			showRealError("Mode '" .. tostring(modeData.Name) .. "' lỗi: " .. earlyError)
			return
		end

		-- Đạt 100% -> Destroy GUI ngay lập tức
		if screenGui then
			screenGui:Destroy()
			screenGui = nil
		end
	end

	playBtn.MouseButton1Click:Connect(function()
		if not pendingMode or isStarting then return end
		startSelectedMode(pendingMode)
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		if isStarting then return end
		pendingMode = nil
		confirmCard.Visible = false
		setModeButtonsEnabled(true)
		pushLog("Đã hủy chọn mode.", Color3.fromRGB(240, 190, 110))
	end)

	local function createModeBtn(modeData, parentRow, xPos, widthScale, offsetX)
		local btn = Instance.new("TextButton")
		btn.Name = "Mode_" .. tostring(modeData.Name)
		btn.Position = UDim2.new(xPos, offsetX, 0, 0)
		btn.Size = UDim2.new(widthScale, -6, 1, 0)
		btn.BackgroundColor3 = Color3.fromRGB(38, 35, 44)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 14
		btn.TextColor3 = Color3.fromRGB(240, 238, 245)
		btn.Text = modeData.Name .. "\n<font size=\"11\" color=\"#A8A2B8\">" .. tostring(modeData.Desc or modeData.Flag) .. "</font>"
		btn.RichText = true
		btn.Parent = parentRow

		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", btn)
		st.Color = Color3.fromRGB(105, 98, 120)
		st.Thickness = 1

		table.insert(modeButtons, btn)
		btn.MouseButton1Click:Connect(function()
			if chosenMode or pendingMode or isStarting then return end
			pendingMode = modeData
			setModeButtonsEnabled(false)
			confirmTitle.Text = "Vào mode \"" .. tostring(modeData.Name) .. "\" (" .. floorTagText .. ")?"
			confirmCard.Visible = true
		end)
	end

	local topCount = math.min(#MODES, 2)
	local bottomCount = math.max(#MODES - 2, 0)

	if topCount == 1 then
		createModeBtn(MODES[1], topRow, 0.25, 0.5, 3)
	elseif topCount == 2 then
		createModeBtn(MODES[1], topRow, 0, 0.5, 0)
		createModeBtn(MODES[2], topRow, 0.5, 0.5, 6)
	end

	if bottomCount == 1 then
		createModeBtn(MODES[3], bottomRow, 0.25, 0.5, 3)
	elseif bottomCount == 2 then
		createModeBtn(MODES[3], bottomRow, 0, 0.5, 0)
		createModeBtn(MODES[4], bottomRow, 0.5, 0.5, 6)
	else
		bottomRow.Visible = false
	end
end

openModeSelector()
