local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Backpack = LocalPlayer:WaitForChild("Backpack")

-- ========================================================
-- 🎨 RANDOM CHỦ ĐỀ NẾN MỖI LẦN CHẠY:
-- "Guiding"      -> Xanh nước biển (Guiding Light)
-- "Curious"      -> Màu vàng (Curious Light)
-- "Mischievous"  -> Màu đỏ (Mischievous Light)
-- ========================================================
local Themes = {
	Guiding = {
		lightColor = Color3.fromRGB(0, 160, 255),
		partColor = Color3.fromRGB(20, 100, 200),
		particleColor = Color3.fromRGB(50, 180, 255),
		toolName = "Guiding Candle",
	},
	Curious = {
		lightColor = Color3.fromRGB(255, 210, 0),
		partColor = Color3.fromRGB(200, 160, 20),
		particleColor = Color3.fromRGB(255, 230, 50),
		toolName = "Curious Candle",
	},
	Mischievous = {
		lightColor = Color3.fromRGB(255, 20, 20),
		partColor = Color3.fromRGB(150, 15, 15),
		particleColor = Color3.fromRGB(255, 50, 50),
		toolName = "Mischievous Candle",
	},
}

local themeKeys = { "Guiding", "Curious", "Mischievous" }
local rng = Random.new()
local CandleTheme = themeKeys[rng:NextInteger(1, #themeKeys)]
local selectedTheme = Themes[CandleTheme]

local TARGET_IDLE_ID = "rbxassetid://10479585177"
local BLOW_SOUND_ID = "rbxassetid://1657723350"
local OPEN_SOUND_ID = "rbxassetid://11702836205"

local lightColor = selectedTheme.lightColor
local partColor = selectedTheme.partColor
local particleColor = selectedTheme.particleColor
local toolName = selectedTheme.toolName

-- 1. Tải Tool an toàn từ Asset ID
local success, result = pcall(function()
	return game:GetObjects("rbxassetid://18499257720")[1]
end)

if not success or not result then
	warn("[Candle Script] Không thể tải Asset Model!")
	return
end

local candleTool = result
candleTool.Name = toolName
candleTool.Grip = CFrame.new(0.205505371, -0.140681446, -0.0234375, 0, 0, 1, 0, 1, 0, -1, 0, 0)

-- Dọn các script mặc định bên trong tool (nếu có) để tránh xung đột trạng thái lửa
for _, desc in ipairs(candleTool:GetDescendants()) do
	if desc:IsA("Script") or desc:IsA("LocalScript") then
		desc.Disabled = true
	end
end

-- 2. Áp dụng màu sắc cho thân nến, hạt và ánh sáng
for _, desc in ipairs(candleTool:GetDescendants()) do
	if desc:IsA("Light") then
		desc.Color = lightColor
	elseif desc:IsA("ParticleEmitter") then
		desc.Color = ColorSequence.new(particleColor)
	elseif desc:IsA("BasePart") then
		desc.Color = partColor
	end
end

-- 3. Tìm đúng các thành phần AttachOn / AttachOff theo cấu trúc model trong Dex
local candleMeshPart = candleTool:FindFirstChild("Candle", true)
local attachOn = (candleMeshPart and candleMeshPart:FindFirstChild("AttachOn")) or candleTool:FindFirstChild("AttachOn", true)
local attachOff = (candleMeshPart and candleMeshPart:FindFirstChild("AttachOff")) or candleTool:FindFirstChild("AttachOff", true)

local fireParticle = (attachOn and attachOn:FindFirstChild("FireParticle")) or candleTool:FindFirstChild("FireParticle", true)
local smokeOn = (attachOn and attachOn:FindFirstChild("Smoke")) or candleTool:FindFirstChild("Smoke", true)
local mainLight = (attachOn and attachOn:FindFirstChild("MainLight")) or candleTool:FindFirstChild("MainLight", true)
local smallLight = (attachOn and attachOn:FindFirstChild("SmallLight")) or candleTool:FindFirstChild("SmallLight", true)

local smokeOff = (attachOff and attachOff:FindFirstChild("SmokeOff")) or candleTool:FindFirstChild("SmokeOff", true)
local guidingStuff = (attachOff and attachOff:FindFirstChild("GuidingLightStuff")) or candleTool:FindFirstChild("GuidingLightStuff", true)

-- Âm thanh bật nến & thổi tắt nến
local openSound = candleTool:FindFirstChild("Sound")
if not openSound or not openSound:IsA("Sound") then
	openSound = Instance.new("Sound")
	openSound.Name = "Sound"
	openSound.SoundId = OPEN_SOUND_ID
	openSound.Volume = 0.5
	openSound.Parent = candleTool
end

local handle = candleTool:FindFirstChild("Handle")
local blowSound = (handle and handle:FindFirstChild("sound_blow")) or candleTool:FindFirstChild("sound_blow", true)
if not blowSound or not blowSound:IsA("Sound") then
	blowSound = Instance.new("Sound")
	blowSound.Name = "sound_blow"
	blowSound.SoundId = BLOW_SOUND_ID
	blowSound.Volume = 0.5
	blowSound.Parent = handle or candleTool
end

-- 4. Kiểm tra thực thể RushNew, RushMoving, AmbushMoving trong Workspace
local DANGER_NAMES = {
	rushnew = true,
	rushmoving = true,
	ambushmoving = true,
}

local function HasDangerEntityInWorkspace()
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if DANGER_NAMES[obj.Name:lower()] then
			return true
		end
	end
	return false
end

-- 5. Hàm đồng bộ trạng thái lửa + ánh sáng xung quanh
local isCandleLit = nil

local function SetCandleState(lit, playBlowEffects)
	if isCandleLit == lit then
		return
	end
	isCandleLit = lit

	if lit then
		-- Luôn cháy khi bình thường
		if fireParticle and fireParticle:IsA("ParticleEmitter") then
			fireParticle.Enabled = true
		end
		if smokeOn and smokeOn:IsA("ParticleEmitter") then
			smokeOn.Enabled = true
		end
		if smokeOff and smokeOff:IsA("ParticleEmitter") then
			smokeOff.Enabled = false
		end
		if guidingStuff and guidingStuff:IsA("ParticleEmitter") then
			guidingStuff.Enabled = false
		end

		if mainLight and mainLight:IsA("Light") then
			mainLight.Color = lightColor
			mainLight.Enabled = true
			mainLight.Brightness = 2.5
			mainLight.Range = 10
		end
		if smallLight and smallLight:IsA("Light") then
			smallLight.Color = lightColor
			smallLight.Enabled = true
			smallLight.Brightness = 0.2
			smallLight.Range = 6
		end
	else
		-- Tắt ngọn lửa & tắt đồng bộ toàn bộ ánh sáng xung quanh
		if fireParticle and fireParticle:IsA("ParticleEmitter") then
			fireParticle.Enabled = false
		end
		if smokeOn and smokeOn:IsA("ParticleEmitter") then
			smokeOn.Enabled = false
		end

		if mainLight and mainLight:IsA("Light") then
			mainLight.Brightness = 0
			mainLight.Enabled = false
		end
		if smallLight and smallLight:IsA("Light") then
			smallLight.Brightness = 0
			smallLight.Enabled = false
		end

		if smokeOff and smokeOff:IsA("ParticleEmitter") then
			smokeOff.Enabled = true
			if playBlowEffects then
				smokeOff:Emit(8)
			end
		end
		if guidingStuff and guidingStuff:IsA("ParticleEmitter") then
			guidingStuff.Enabled = false
		end

		if playBlowEffects and blowSound and candleTool.Parent == LocalPlayer.Character then
			pcall(function()
				blowSound:Play()
			end)
		end
	end
end

-- 6. Thiết lập Animation cầm nến
local function getOrCreateIdleAnim(tool)
	local animsFolder = tool:FindFirstChild("Animations")
	if not animsFolder then
		animsFolder = Instance.new("Folder")
		animsFolder.Name = "Animations"
		animsFolder.Parent = tool
	end

	local idleAnim = animsFolder:FindFirstChild("idle") or tool:FindFirstChild("idle", true)
	if not idleAnim then
		idleAnim = Instance.new("Animation")
		idleAnim.Name = "idle"
		idleAnim.Parent = animsFolder
	end

	if idleAnim:IsA("Animation") then
		idleAnim.AnimationId = TARGET_IDLE_ID
		return idleAnim
	end
	return nil
end

local idleAnim = getOrCreateIdleAnim(candleTool)
candleTool.Parent = Backpack

-- Khởi tạo trạng thái ban đầu ngay khi nhận nến
SetCandleState(not HasDangerEntityInWorkspace(), false)

local animationTrack = nil

candleTool.Equipped:Connect(function()
	local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid")
	local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator")

	idleAnim = getOrCreateIdleAnim(candleTool)

	local dangerNow = HasDangerEntityInWorkspace()
	SetCandleState(not dangerNow, false)

	if not dangerNow and openSound then
		pcall(function()
			openSound:Play()
		end)
	end

	if idleAnim then
		local loadSuccess, track = pcall(function()
			return animator:LoadAnimation(idleAnim)
		end)
		if loadSuccess and track then
			animationTrack = track
			animationTrack.Looped = true
			animationTrack:Play()
		end
	end
end)

candleTool.Unequipped:Connect(function()
	if animationTrack then
		animationTrack:Stop()
	end
end)

-- 7. Vòng lặp theo dõi liên tục Workspace để bật/tắt nến tức thì
local monitorConn
monitorConn = RunService.Heartbeat:Connect(function()
	if not candleTool or not candleTool.Parent then
		if monitorConn then
			monitorConn:Disconnect()
		end
		return
	end

	local dangerPresent = HasDangerEntityInWorkspace()
	SetCandleState(not dangerPresent, dangerPresent)
end)
