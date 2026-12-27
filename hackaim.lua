--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- ==========================================
-- CÀI ĐẶT MẶC ĐỊNH
-- ==========================================
local Config = {
	FOVRadius = 150,
	MinFOV = 30,
	MaxFOV = 500,
	AimEnabled = true,
	ESPEnabled = true,
	WallCheck = true,
	MaxESPDistance = 3000,
}

local Colors = {
	Normal = Color3.fromRGB(255, 255, 255),
	Locked = Color3.fromRGB(255, 50, 70),
	ESP = Color3.fromRGB(0, 240, 180),
	PanelBg = Color3.fromRGB(16, 18, 24),
	CardBg = Color3.fromRGB(26, 30, 40),
	Accent = Color3.fromRGB(0, 170, 255),
}

-- ==========================================
-- 1. KHỞI TẠO GIAO DIỆN HIỆN ĐẠI
-- ==========================================
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("ProFruitAimESP")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ProFruitAimESP"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

-- Vòng tròn FOV ở giữa màn hình
local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(Config.FOVRadius * 2, Config.FOVRadius * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Parent = screenGui

local circleCorner = Instance.new("UICorner")
circleCorner.CornerRadius = UDim.new(1, 0)
circleCorner.Parent = fovCircle

local circleStroke = Instance.new("UIStroke")
circleStroke.Thickness = 2
circleStroke.Color = Colors.Normal
circleStroke.Transparency = 0.15
circleStroke.Parent = fovCircle

-- Khung vuông bao quanh mục tiêu đang bị Aim khóa
local targetBox = Instance.new("Frame")
targetBox.Name = "LockedTargetBox"
targetBox.AnchorPoint = Vector2.new(0.5, 0.5)
targetBox.Size = UDim2.fromOffset(60, 90)
targetBox.BackgroundColor3 = Colors.Locked
targetBox.BackgroundTransparency = 0.88
targetBox.Visible = false
targetBox.Parent = screenGui

local boxCorner = Instance.new("UICorner")
boxCorner.CornerRadius = UDim.new(0, 6)
boxCorner.Parent = targetBox

local boxStroke = Instance.new("UIStroke")
boxStroke.Thickness = 2.2
boxStroke.Color = Colors.Locked
boxStroke.Parent = targetBox

local lockBadge = Instance.new("TextLabel")
lockBadge.Size = UDim2.new(1, 0, 0, 16)
lockBadge.Position = UDim2.fromOffset(0, -18)
lockBadge.BackgroundTransparency = 1
lockBadge.Text = "LOCKED"
lockBadge.TextColor3 = Colors.Locked
lockBadge.TextStrokeTransparency = 0.3
lockBadge.Font = Enum.Font.GothamBlack
lockBadge.TextSize = 11
lockBadge.Parent = targetBox

-- Bảng điều khiển (Draggable + Thu gọn)
local mainPanel = Instance.new("Frame")
mainPanel.Name = "MainPanel"
mainPanel.Position = UDim2.new(0, 18, 0.5, -105)
mainPanel.Size = UDim2.fromOffset(220, 210)
mainPanel.BackgroundColor3 = Colors.PanelBg
mainPanel.BackgroundTransparency = 0.08
mainPanel.ClipsDescendants = true
mainPanel.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainPanel

local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 1.5
mainStroke.Color = Color3.fromRGB(55, 65, 85)
mainStroke.Parent = mainPanel

-- Header thanh tiêu đề
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 36)
header.BackgroundColor3 = Colors.CardBg
header.BorderSizePixel = 0
header.Parent = mainPanel

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 12)
headerCorner.Parent = header

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -45, 1, 0)
titleLabel.Position = UDim2.fromOffset(12, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "FRUIT AIM & ESP"
titleLabel.TextColor3 = Color3.new(1, 1, 1)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 13
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local togglePanelBtn = Instance.new("TextButton")
togglePanelBtn.Size = UDim2.fromOffset(26, 26)
togglePanelBtn.Position = UDim2.new(1, -32, 0, 5)
togglePanelBtn.BackgroundColor3 = Color3.fromRGB(40, 46, 60)
togglePanelBtn.Text = "—"
togglePanelBtn.TextColor3 = Color3.new(1, 1, 1)
togglePanelBtn.Font = Enum.Font.GothamBold
togglePanelBtn.TextSize = 13
togglePanelBtn.Parent = header

local minBtnCorner = Instance.new("UICorner")
minBtnCorner.CornerRadius = UDim.new(0, 6)
minBtnCorner.Parent = togglePanelBtn

-- Kéo thả bảng điều khiển
local draggingPanel = false
local dragStart: Vector2
local startPos: UDim2

header.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingPanel = true
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startPos = mainPanel.Position
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if draggingPanel and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		mainPanel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingPanel = false
	end
end)

local isMinimized = false
togglePanelBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	mainPanel.Size = if isMinimized then UDim2.fromOffset(220, 36) else UDim2.fromOffset(220, 210)
	togglePanelBtn.Text = if isMinimized then "+" else "—"
end)

-- Thanh trượt chỉnh FOV (Slider)
local fovTitle = Instance.new("TextLabel")
fovTitle.Position = UDim2.fromOffset(12, 44)
fovTitle.Size = UDim2.new(1, -24, 0, 20)
fovTitle.BackgroundTransparency = 1
fovTitle.Text = `Bán kính Aim: {Config.FOVRadius} px`
fovTitle.TextColor3 = Color3.fromRGB(210, 220, 235)
fovTitle.Font = Enum.Font.GothamSemibold
fovTitle.TextSize = 12
fovTitle.TextXAlignment = Enum.TextXAlignment.Left
fovTitle.Parent = mainPanel

local sliderBg = Instance.new("Frame")
sliderBg.Position = UDim2.fromOffset(12, 68)
sliderBg.Size = UDim2.new(1, -24, 0, 8)
sliderBg.BackgroundColor3 = Color3.fromRGB(40, 45, 58)
sliderBg.Parent = mainPanel

local sliderBgCorner = Instance.new("UICorner")
sliderBgCorner.CornerRadius = UDim.new(1, 0)
sliderBgCorner.Parent = sliderBg

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.fromScale((Config.FOVRadius - Config.MinFOV) / (Config.MaxFOV - Config.MinFOV), 1)
sliderFill.BackgroundColor3 = Colors.Accent
sliderFill.Parent = sliderBg

local sliderFillCorner = Instance.new("UICorner")
sliderFillCorner.CornerRadius = UDim.new(1, 0)
sliderFillCorner.Parent = sliderFill

local function setFOVRadius(newVal: number)
	Config.FOVRadius = math.floor(math.clamp(newVal, Config.MinFOV, Config.MaxFOV))
	local ratio = (Config.FOVRadius - Config.MinFOV) / (Config.MaxFOV - Config.MinFOV)
	sliderFill.Size = UDim2.fromScale(ratio, 1)
	fovCircle.Size = UDim2.fromOffset(Config.FOVRadius * 2, Config.FOVRadius * 2)
	fovTitle.Text = `Bán kính Aim: {Config.FOVRadius} px`
end

local slidingFOV = false
sliderBg.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingFOV = true
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingFOV = false
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if slidingFOV and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local relX = math.clamp((input.Position.X - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
		setFOVRadius(Config.MinFOV + relX * (Config.MaxFOV - Config.MinFOV))
	end
end)

-- Hàm tạo nút công tắc đẹp
local function createToggleRow(text: string, yPos: number, initialState: boolean, onToggle: (boolean) -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.fromOffset(12, yPos)
	btn.Size = UDim2.new(1, -24, 0, 32)
	btn.BackgroundColor3 = if initialState then Color3.fromRGB(25, 75, 110) else Colors.CardBg
	btn.Text = `{text}: {if initialState then "BẬT" else "TẮT"}`
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Parent = mainPanel

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = btn

	local state = initialState
	btn.MouseButton1Click:Connect(function()
		state = not state
		btn.BackgroundColor3 = if state then Color3.fromRGB(25, 75, 110) else Colors.CardBg
		btn.Text = `{text}: {if state then "BẬT" else "TẮT"}`
		onToggle(state)
	end)

	return btn
end

createToggleRow("Tự động Aim Chiêu", 88, Config.AimEnabled, function(v)
	Config.AimEnabled = v
	fovCircle.Visible = v
end)

createToggleRow("Định vị & Level", 128, Config.ESPEnabled, function(v)
	Config.ESPEnabled = v
end)

createToggleRow("Kiểm tra vật cản", 168, Config.WallCheck, function(v)
	Config.WallCheck = v
end)

-- ==========================================
-- 2. HÀM LẤY LEVEL NGƯỜI CHƠI (BLOX FRUITS)
-- ==========================================
local function getPlayerLevel(player: Player): string
	-- Kiểm tra thư mục Data.Level (chuẩn Blox Fruits)
	local dataFolder = player:FindFirstChild("Data")
	if dataFolder then
		local lvl = dataFolder:FindFirstChild("Level")
		if lvl and (lvl:IsA("IntValue") or lvl:IsA("NumberValue")) then
			return tostring(lvl.Value)
		end
	end

	-- Dự phòng kiểm tra leaderstats
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local lvl = leaderstats:FindFirstChild("Level") or leaderstats:FindFirstChild("Lv")
		if lvl and (lvl:IsA("IntValue") or lvl:IsA("NumberValue")) then
			return tostring(lvl.Value)
		end
	end

	return "?"
end

-- ==========================================
-- 3. HỆ THỐNG ĐỊNH VỊ NGƯỜI CHƠI (ESP)
-- ==========================================
type ESPItem = {
	highlight: Highlight,
	billboard: BillboardGui,
	infoLabel: TextLabel,
}

local espObjects: { [Player]: ESPItem } = {}

local function clearESP(player: Player)
	local item = espObjects[player]
	if item then
		item.highlight:Destroy()
		item.billboard:Destroy()
		espObjects[player] = nil
	end
end

local function attachESP(player: Player, character: Model)
	clearESP(player)

	local rootPart = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not rootPart or not character.Parent then return end

	local highlight = Instance.new("Highlight")
	highlight.Name = "PlayerESP_Highlight"
	highlight.Adornee = character
	highlight.FillColor = Colors.ESP
	highlight.FillTransparency = 0.8
	highlight.OutlineColor = Colors.ESP
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = screenGui

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PlayerESP_Tag"
	billboard.Adornee = rootPart
	billboard.Size = UDim2.fromOffset(260, 38)
	billboard.StudsOffset = Vector3.new(0, 3.8, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = screenGui

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.fromScale(1, 1)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = Colors.ESP
	infoLabel.TextStrokeTransparency = 0.3
	infoLabel.Font = Enum.Font.GothamBold
	infoLabel.TextSize = 12
	infoLabel.Text = player.DisplayName
	infoLabel.Parent = billboard

	espObjects[player] = {
		highlight = highlight,
		billboard = billboard,
		infoLabel = infoLabel,
	}
end

local function registerPlayer(player: Player)
	if player == LocalPlayer then return end

	if player.Character then
		task.spawn(attachESP, player, player.Character)
	end

	player.CharacterAdded:Connect(function(char: Model)
		attachESP(player, char)
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	registerPlayer(plr)
end

Players.PlayerAdded:Connect(registerPlayer)
Players.PlayerRemoving:Connect(clearESP)

-- ==========================================
-- 4. KIỂM TRA TẦM NHÌN & LỌC MỤC TIÊU
-- ==========================================
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function canSeeTarget(targetPart: BasePart, targetChar: Model): boolean
	if not Config.WallCheck then
		return true
	end

	local origin = Camera.CFrame.Position
	local direction = targetPart.Position - origin

	local ignoreList: { Instance } = { targetChar }
	if LocalPlayer.Character then
		table.insert(ignoreList, LocalPlayer.Character)
	end
	rayParams.FilterDescendantsInstances = ignoreList

	local hit = workspace:Raycast(origin, direction, rayParams)
	return hit == nil
end

local function findBestTarget(): BasePart?
	if not Config.AimEnabled then
		return nil
	end

	local viewportSize = Camera.ViewportSize
	local screenCenter = Vector2.new(viewportSize.X * 0.5, viewportSize.Y * 0.5)

	local bestPart: BasePart? = nil
	local closestDist = Config.FOVRadius

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local root = plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?

			if hum and hum.Health > 0 and root then
				local screenPos, isOnScreen = Camera:WorldToViewportPoint(root.Position)
				if isOnScreen then
					local distFromCenter = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
					if distFromCenter <= closestDist and canSeeTarget(root, plr.Character) then
						closestDist = distFromCenter
						bestPart = root
					end
				end
			end
		end
	end

	return bestPart
end

-- ==========================================
-- 5. ÉP CHIÊU THỨC BAY VÀO MỤC TIÊU (FIX LỖI BAY THEO CHUỘT)
-- ==========================================
local LockedTarget: BasePart? = nil

-- Hàm công khai cho script Trái Ác Quỷ tự tạo của bạn
_G.GetFruitAimPosition = function(): Vector3
	if LockedTarget and LockedTarget.Parent then
		return LockedTarget.Position
	end
	return Mouse.Hit.Position
end

-- Tự động chuyển hướng Mouse.Hit & Mouse.Target sang người bị khóa (cho các chiêu/trái có sẵn)
pcall(function()
	local hookmetamethod = (getgenv and getgenv().hookmetamethod) or hookmetamethod
	local checkcaller = (getgenv and getgenv().checkcaller) or checkcaller

	if hookmetamethod then
		local oldIndex
		oldIndex = hookmetamethod(game, "__index", function(self, key)
			if not checkcaller() and self == Mouse and Config.AimEnabled and LockedTarget and LockedTarget.Parent then
				if key == "Hit" then
					return LockedTarget.CFrame
				elseif key == "Target" then
					return LockedTarget
				end
			end
			return oldIndex(self, key)
		end)
	end
end)

-- ==========================================
-- 6. VÒNG LẶP CẬP NHẬT KHUNG VUÔNG & ĐỊNH VỊ
-- ==========================================
RunService.RenderStepped:Connect(function()
	LockedTarget = findBestTarget()
	circleStroke.Color = if LockedTarget then Colors.Locked else Colors.Normal

	-- Cập nhật khung vuông quanh người bị khóa trong vòng tròn
	if LockedTarget and LockedTarget.Parent then
		local head = LockedTarget.Parent:FindFirstChild("Head") :: BasePart?
		local topWorld = if head then head.Position + Vector3.new(0, 1.2, 0) else LockedTarget.Position + Vector3.new(0, 2.8, 0)
		local bottomWorld = LockedTarget.Position - Vector3.new(0, 3.2, 0)

		local topScreen, topVisible = Camera:WorldToViewportPoint(topWorld)
		local bottomScreen, bottomVisible = Camera:WorldToViewportPoint(bottomWorld)

		if topVisible or bottomVisible then
			local boxHeight = math.clamp(math.abs(bottomScreen.Y - topScreen.Y), 36, 450)
			local boxWidth = boxHeight * 0.65
			local centerY = (topScreen.Y + bottomScreen.Y) * 0.5

			targetBox.Position = UDim2.fromOffset(topScreen.X, centerY)
			targetBox.Size = UDim2.fromOffset(boxWidth, boxHeight)
			targetBox.Visible = true
		else
			targetBox.Visible = false
		end
	else
		targetBox.Visible = false
	end

	-- Cập nhật định vị ESP + Level
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?

	for plr, item in pairs(espObjects) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if Config.ESPEnabled and root and hum and hum.Health > 0 then
			local distance = if myRoot then math.floor((root.Position - myRoot.Position).Magnitude) else 0
			local inRange = distance <= Config.MaxESPDistance

			item.highlight.Enabled = inRange
			item.billboard.Enabled = inRange

			if inRange then
				local isLocked = (LockedTarget == root)
				local drawColor = if isLocked then Colors.Locked else Colors.ESP
				local levelStr = getPlayerLevel(plr)

				item.highlight.FillColor = drawColor
				item.highlight.OutlineColor = drawColor
				item.infoLabel.TextColor3 = drawColor
				item.infoLabel.Text = `[Lv.{levelStr}] {plr.DisplayName} [{distance}m] | HP: {math.floor(hum.Health)}`
			end
		else
			item.highlight.Enabled = false
			item.billboard.Enabled = false
		end
	end
end)
