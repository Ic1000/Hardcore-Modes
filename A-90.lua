-- ========================================================
--                  STANDALONE A-90 SCRIPT
-- ========================================================
local player = game.Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RandomImageGui"
screenGui.Parent = playerGui
screenGui.ResetOnSpawn = false

local function createImageLabel(parent, imageId, size, position, color, back)
	local imageLabel = Instance.new("ImageLabel")
	imageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	imageLabel.Size = size
	imageLabel.Position = position
	imageLabel.BackgroundTransparency = 1
	imageLabel.Image = "rbxassetid://" .. imageId
	imageLabel.ImageTransparency = 1 
	imageLabel.BackgroundColor3 = back or Color3.new(1, 0, 0)
	imageLabel.ImageColor3 = color or Color3.new(1, 1, 1)
	imageLabel.Parent = parent
	return imageLabel
end

local function applyGlitchEffect(imageLabel, duration)
	local startTime = tick()
	while tick() - startTime < duration do
		imageLabel.Rotation = math.random(-4, 4) 
		task.wait(0.01) 
	end
	imageLabel.Rotation = 0
end

local function applyscareEffect(imageLabel, duration)
	local startTime = tick()
	while tick() - startTime < duration do
		imageLabel.Position = UDim2.new(0.5 + math.random(-5, 5) / 100, 0, 0.5 + math.random(-5, 5) / 100, 0)
		imageLabel.Rotation = math.random(-5, 5) 
		task.wait(0.01) 
	end
	imageLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
	imageLabel.Rotation = 0
end

-- Chỉ kiểm tra Tool đang cầm trên tay (trong Character)
local function IsHoldingCrucifix()
	local char = player.Character
	if not char then
		return false
	end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") then
			local hasTag = false
			pcall(function()
				hasTag = item:HasTag("Crucifix") or item:HasTag("Cruxy")
			end)
			local lowerName = item.Name:lower()
			if hasTag or lowerName:find("crucifix", 1, true) or lowerName:find("cruxy", 1, true) then
				return true
			end
		end
	end
	return false
end

local env = (getgenv and getgenv()) or _G
env.A90DeathCount = env.A90DeathCount or 0

local A90DeathHints = {
	Guiding = {
		[1] = {
			"You died to A-90...",
			"When the red warning flashes, stop moving and stop turning immediately.",
			"Wait until it disappears before continuing."
		},
		[2] = {
			"A-90 caught you again.",
			"Even a small camera or movement input right on cue can cost you.",
			"Freeze completely and stay patient."
		},
		fallback = {
			"A-90 punishes any motion the instant it appears.",
			"Hold still, take your hands off movement keys, and let it pass."
		}
	},
	Curious = {
		[1] = {
			"A-90 recorded a fatal response to your input.",
			"Sudden motion during its appearance triggers the strike.",
			"Hold still next time to observe the difference."
		},
		[2] = {
			"The same outcome occurred with A-90.",
			"Check whether residual movement or camera drift remained.",
			"Pause all inputs until the screen clears."
		},
		fallback = {
			"Repeated encounters with A-90 follow the same rule.",
			"Zero out movement immediately when the cue starts."
		}
	}
}

local function GetCurrentFloorLower()
	local ReSt = game:GetService("ReplicatedStorage")
	local gameData = ReSt:FindFirstChild("GameData")
	local floorObj = gameData and gameData:FindFirstChild("Floor")
	return floorObj and tostring(floorObj.Value):lower() or ""
end

local function ShowA90DeathScreen()
	env.A90DeathCount = (env.A90DeathCount or 0) + 1
	local deathNum = env.A90DeathCount

	local floorName = GetCurrentFloorLower()
	local isGuidingFloor = (floorName == "hotel" or floorName == "mines")
	local hintColor = isGuidingFloor and "Blue" or "Yellow"
	local pool = isGuidingFloor and A90DeathHints.Guiding or A90DeathHints.Curious
	local hints = pool[deathNum] or pool.fallback

	task.spawn(function()
		local deathGui = playerGui:FindFirstChild("MainUI")
			and playerGui.MainUI:FindFirstChild("Death")
		if deathGui and not deathGui.Visible then
			deathGui:GetPropertyChangedSignal("Visible"):Wait()
		end

		local ReSt = game:GetService("ReplicatedStorage")
		local remotes = ReSt:FindFirstChild("RemotesFolder") or ReSt:FindFirstChild("Bricks")
		local deathHint = remotes and remotes:FindFirstChild("DeathHint")
		if deathHint and firesignal then
			pcall(function()
				firesignal(deathHint.OnClientEvent, hints, hintColor)
			end)
		end
	end)
end

local angy = createImageLabel(screenGui, "128097037283645", UDim2.new(0, 400, 0, 400), UDim2.new(0.5, 0, 0.5, 0))
angy.ImageTransparency = 1
angy.ImageColor3 = Color3.new(1, 0, 0)
task.spawn(function()
	applyscareEffect(angy, 2.8) 
end)

local deb = false

spawn(function()
	local mainGame = player:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Initiator", 5):WaitForChild("Main_Game", 5)
	local jsp = player:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Jumpscare", 5)
	if jsp and jsp:FindFirstChild("Jumpscare_A90") then
		local Fce = jsp.Jumpscare_A90:WaitForChild("Face", 5)
		if Fce then
			deb = false
			Fce.Image = "rbxassetid://104997991514855"
			task.spawn(function()
				applyGlitchEffect(Fce, 100) 
			end)
		end
	end
	pcall(function()
		require(mainGame.RemoteListener.Modules.A90)(require(mainGame))
	end)
end)

spawn(function()
	task.wait(2)
	deb = true
end)

spawn(function()
	while task.wait() do
		local jsp = player:WaitForChild("PlayerGui", 5):WaitForChild("MainUI", 5):WaitForChild("Jumpscare", 5)
		if jsp and jsp:FindFirstChild("Jumpscare_A90") and jsp.Jumpscare_A90:FindFirstChild("FaceAngry") then
			if jsp.Jumpscare_A90.FaceAngry.Visible == true then
				if deb == true then
					if screenGui and screenGui.Parent then
						screenGui:Destroy()
					end
					break
				end
				deb = true
				jsp.Jumpscare_A90.FaceAngry.Visible = false

				-- Đang cầm thánh giá trên tay: gây 0 damage, không mất thánh giá, không ghi DeathCause
				if IsHoldingCrucifix() then
					if screenGui and screenGui.Parent then
						screenGui:Destroy()
					end
					break
				end

				angy.ImageTransparency = 0

				local ReSt = game:GetService("ReplicatedStorage") 
				if ReSt:FindFirstChild("GameStats") and ReSt.GameStats:FindFirstChild("Player_".. player.Name) then
					ReSt.GameStats["Player_".. player.Name].Total.DeathCause.Value = "A-90"
				end
				task.wait(1)
				angy.Size = UDim2.new(0, 500, 0, 500)

		local damageAmount = IsHoldingCrucifix() and 0 or 70
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if hum and damageAmount > 0 then
	local diedConn
	diedConn = hum.Died:Once(function()
		ShowA90DeathScreen()
	end)

	hum:TakeDamage(damageAmount)

	task.delay(2, function()
		if diedConn and diedConn.Connected then
			diedConn:Disconnect()
		end
	end)
end

				local TweenService = game:GetService("TweenService")
				local timeInfo = TweenInfo.new(5)
				local bye = TweenService:Create(angy, timeInfo, {ImageTransparency = 1})
				bye:Play()
				
				task.delay(3, function()
					if screenGui then screenGui:Destroy() end
				end)
				break
			end
		end
	end
end)
