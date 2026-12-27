--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local TargetLockModule = {}

-- Cấu hình hệ thống khóa mục tiêu
TargetLockModule.FOVRadius = 150
TargetLockModule.MaxDistance = 500
TargetLockModule.Enabled = true
TargetLockModule.WallCheck = true
TargetLockModule.LockNPC = true
TargetLockModule.LockedTarget = nil :: Model?

local maxDistanceSq = TargetLockModule.MaxDistance * TargetLockModule.MaxDistance

-- Bảng màu giao diện (Cyber Action RPG Theme)
local THEME = {
	IdleColor = Color3.fromRGB(0, 225, 255),      -- Xanh Cyan khi đang quét
	LockedColor = Color3.fromRGB(255, 65, 85),    -- Đỏ Neon khi đã khóa
	PanelBg = Color3.fromRGB(16, 20, 28),         -- Nền tối hiện đại
	HeaderBg = Color3.fromRGB(22, 28, 40),        -- Nền thanh tiêu đề
	PanelStroke = Color3.fromRGB(45, 55, 75),     -- Viền bảng điều khiển
	TextPrimary = Color3.fromRGB(240, 245, 255),
	TextMuted = Color3.fromRGB(150, 165, 190),
	AccentGreen = Color3.fromRGB(45, 210, 125),
}

-- ============================================================================
-- 1. KHỞI TẠO GIAO DIỆN (UI)
-- ============================================================================
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("TargetLockSystemGui")
if oldGui then
	oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TargetLockSystemGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Vòng tròn FOV chính ở giữa màn hình
local fovCircle = Instance.new("Frame")
fovCircle.Name = "FOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(TargetLockModule.FOVRadius * 2, TargetLockModule.FOVRadius * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Parent = screenGui

local circleCorner = Instance.new("UICorner")
circleCorner.CornerRadius = UDim.new(1, 0)
circleCorner.Parent = fovCircle

local circleStroke = Instance.new("UIStroke")
circleStroke.Thickness = 1.8
circleStroke.Transparency = 0.25
circleStroke.Color = THEME.IdleColor
circleStroke.Parent = fovCircle

local circleGradient = Instance.new("UIGradient")
circleGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.1),
	NumberSequenceKeypoint.new(0.5, 0.65),
	NumberSequenceKeypoint.new(1, 0.1),
})
circleGradient.Parent = circleStroke

TweenService:Create(
	circleGradient,
	TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
	{ Rotation = 360 }
):Play()

local centerDot = Instance.new("Frame")
centerDot.Name = "CenterDot"
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.fromScale(0.5, 0.5)
centerDot.Size = UDim2.fromOffset(4, 4)
centerDot.BackgroundColor3 = THEME.IdleColor
centerDot.BackgroundTransparency = 0.3
centerDot.BorderSizePixel = 0
centerDot.Parent = fovCircle

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = centerDot

-- Khung khóa mục tiêu 4 góc (Corner Brackets)
local targetBox = Instance.new("Frame")
targetBox.Name = "TargetBox"
targetBox.AnchorPoint = Vector2.new(0.5, 0.5)
targetBox.BackgroundTransparency = 1
targetBox.Visible = false
targetBox.Parent = screenGui

local function createCornerBracket(anchorX: number, anchorY: number, posScaleX: number, posScaleY: number)
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(anchorX, anchorY)
	holder.Position = UDim2.fromScale(posScaleX, posScaleY)
	holder.Size = UDim2.fromOffset(14, 14)
	holder.BackgroundTransparency = 1
	holder.Parent = targetBox

	local hBar = Instance.new("Frame")
	hBar.Size = UDim2.new(1, 0, 0, 2.5)
	hBar.Position = UDim2.fromScale(0, anchorY)
	hBar.AnchorPoint = Vector2.new(0, anchorY)
	hBar.BackgroundColor3 = THEME.LockedColor
	hBar.BorderSizePixel = 0
	hBar.Parent = holder

	local vBar = Instance.new("Frame")
	vBar.Size = UDim2.new(0, 2.5, 1, 0)
	vBar.Position = UDim2.fromScale(anchorX, 0)
	vBar.AnchorPoint = Vector2.new(anchorX, 0)
	vBar.BackgroundColor3 = THEME.LockedColor
	vBar.BorderSizePixel = 0
	vBar.Parent = holder
end

createCornerBracket(0, 0, 0, 0)
createCornerBracket(1, 0, 1, 0)
createCornerBracket(0, 1, 0, 1)
createCornerBracket(1, 1, 1, 1)

local lockCross = Instance.new("Frame")
lockCross.AnchorPoint = Vector2.new(0.5, 0.5)
lockCross.Position = UDim2.fromScale(0.5, 0.5)
lockCross.Size = UDim2.fromOffset(6, 6)
lockCross.Rotation = 45
lockCross.BackgroundColor3 = THEME.LockedColor
lockCross.BorderSizePixel = 0
lockCross.Parent = targetBox

-- ============================================================================
-- 2. BẢNG ĐIỀU KHIỂN CÓ THỂ KÉO THẢ & THU GỌN (PHÍM P HOẶC CHẠM)
-- ============================================================================
local EXPANDED_SIZE = UDim2.fromOffset(220, 165)
local COLLAPSED_SIZE = UDim2.fromOffset(46, 46)
local isExpanded = false

-- Khung chứa chính (di chuyển cả cụm khi kéo)
local mainWidget = Instance.new("Frame")
mainWidget.Name = "MainWidget"
mainWidget.Position = UDim2.new(1, -66, 0.5, -23)
mainWidget.Size = COLLAPSED_SIZE
mainWidget.BackgroundColor3 = THEME.PanelBg
mainWidget.BackgroundTransparency = 0.08
mainWidget.ClipsDescendants = true
mainWidget.Parent = screenGui

local widgetCorner = Instance.new("UICorner")
widgetCorner.CornerRadius = UDim.new(0, 12)
widgetCorner.Parent = mainWidget

local widgetStroke = Instance.new("UIStroke")
widgetStroke.Thickness = 1.6
widgetStroke.Color = THEME.IdleColor
widgetStroke.Parent = mainWidget

-- Trạng thái 1: Nút tròn thu gọn
local collapsedBtn = Instance.new("TextButton")
collapsedBtn.Name = "CollapsedBtn"
collapsedBtn.Size = UDim2.fromScale(1, 1)
collapsedBtn.BackgroundTransparency = 1
collapsedBtn.Text = "🎯"
collapsedBtn.TextSize = 22
collapsedBtn.Visible = true
collapsedBtn.Parent = mainWidget

-- Trạng thái 2: Nội dung khi mở rộng
local expandedContent = Instance.new("Frame")
expandedContent.Name = "ExpandedContent"
expandedContent.Size = EXPANDED_SIZE
expandedContent.BackgroundTransparency = 1
expandedContent.Visible = false
expandedContent.Parent = mainWidget

-- Thanh tiêu đề (Kéo để di chuyển, ấn để thu gọn)
local headerBar = Instance.new("TextButton")
headerBar.Name = "HeaderBar"
headerBar.Size = UDim2.new(1, 0, 0, 34)
headerBar.BackgroundColor3 = THEME.HeaderBg
headerBar.AutoButtonColor = false
headerBar.Text = ""
headerBar.Parent = expandedContent

local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -45, 1, 0)
headerTitle.Position = UDim2.fromOffset(12, 0)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.GothamBold
headerTitle.Text = "TARGET LOCK [P]"
headerTitle.TextColor3 = THEME.IdleColor
headerTitle.TextSize = 12
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = headerBar

local minimizeIcon = Instance.new("TextLabel")
minimizeIcon.AnchorPoint = Vector2.new(1, 0.5)
minimizeIcon.Position = UDim2.new(1, -10, 0.5, 0)
minimizeIcon.Size = UDim2.fromOffset(22, 22)
minimizeIcon.BackgroundColor3 = Color3.fromRGB(32, 40, 56)
minimizeIcon.Font = Enum.Font.GothamBold
minimizeIcon.Text = "—"
minimizeIcon.TextColor3 = THEME.TextPrimary
minimizeIcon.TextSize = 12
minimizeIcon.Parent = headerBar

local minIconCorner = Instance.new("UICorner")
minIconCorner.CornerRadius = UDim.new(0, 6)
minIconCorner.Parent = minimizeIcon

-- Hàm chuyển đổi giữa Thu gọn <-> Mở rộng
local function setWidgetExpanded(expand: boolean)
	isExpanded = expand
	local targetSize = if expand then EXPANDED_SIZE else COLLAPSED_SIZE

	if expand then
		collapsedBtn.Visible = false
		expandedContent.Visible = true
		widgetStroke.Color = THEME.PanelStroke
	else
		expandedContent.Visible = false
		collapsedBtn.Visible = true
		widgetStroke.Color = if TargetLockModule.Enabled then THEME.IdleColor else THEME.PanelStroke
	end

	-- Giữ khung không bị tràn khỏi cạnh phải màn hình khi mở rộng
	local camera = workspace.CurrentCamera
	if camera then
		local viewport = camera.ViewportSize
		local nextWidth = targetSize.X.Offset
		local nextHeight = targetSize.Y.Offset
		local clampedX = math.clamp(mainWidget.AbsolutePosition.X, 8, math.max(8, viewport.X - nextWidth - 8))
		local clampedY = math.clamp(mainWidget.AbsolutePosition.Y, 8, math.max(8, viewport.Y - nextHeight - 8))
		mainWidget.Position = UDim2.fromOffset(clampedX, clampedY)
	end

	TweenService:Create(
		mainWidget,
		TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = targetSize }
	):Play()
end

-- Hàm hỗ trợ vừa Kéo thả (Drag) vừa Ấn (Click) cho một nút
local function bindDragAndClick(handle: GuiObject, onClick: () -> ())
	local dragging = false
	local moved = false
	local dragStartPos = Vector2.zero
	local widgetStartPos = Vector2.zero

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStartPos = Vector2.new(input.Position.X, input.Position.Y)
			widgetStartPos = mainWidget.AbsolutePosition
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStartPos
			if delta.Magnitude > 5 then
				moved = true
			end
			if moved then
				local camera = workspace.CurrentCamera
				local maxX = if camera then camera.ViewportSize.X - mainWidget.AbsoluteSize.X - 8 else 1920
				local maxY = if camera then camera.ViewportSize.Y - mainWidget.AbsoluteSize.Y - 8 else 1080
				local newX = math.clamp(widgetStartPos.X + delta.X, 8, math.max(8, maxX))
				local newY = math.clamp(widgetStartPos.Y + delta.Y, 8, math.max(8, maxY))
				mainWidget.Position = UDim2.fromOffset(newX, newY)
			end
		end
	end)

	handle.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and not moved then
				onClick()
			end
			dragging = false
		end
	end)
end

-- Ấn vào nút tròn để mở, ấn vào thanh tiêu đề để thu gọn (kéo cả 2 đều di chuyển được)
bindDragAndClick(collapsedBtn, function()
	setWidgetExpanded(true)
end)

bindDragAndClick(headerBar, function()
	setWidgetExpanded(false)
end)

-- Phím tắt 'P' để đóng / mở nhanh
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.P then
		setWidgetExpanded(not isExpanded)
	end
end)

-- Các nút tùy chọn bên trong bảng mở rộng
local function createToggleRow(text: string, posY: number, initialState: boolean, callback: (boolean) -> ())
	local state = initialState

	local rowBtn = Instance.new("TextButton")
	rowBtn.Size = UDim2.new(1, -24, 0, 28)
	rowBtn.Position = UDim2.fromOffset(12, posY)
	rowBtn.BackgroundColor3 = Color3.fromRGB(26, 32, 44)
	rowBtn.Text = ""
	rowBtn.Parent = expandedContent

	local rCorner = Instance.new("UICorner")
	rCorner.CornerRadius = UDim.new(0, 6)
	rCorner.Parent = rowBtn

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -45, 1, 0)
	label.Position = UDim2.fromOffset(10, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.Text = text
	label.TextColor3 = THEME.TextPrimary
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = rowBtn

	local indicator = Instance.new("Frame")
	indicator.AnchorPoint = Vector2.new(1, 0.5)
	indicator.Position = UDim2.new(1, -8, 0.5, 0)
	indicator.Size = UDim2.fromOffset(24, 12)
	indicator.BackgroundColor3 = if state then THEME.AccentGreen else Color3.fromRGB(70, 80, 100)
	indicator.Parent = rowBtn

	local indCorner = Instance.new("UICorner")
	indCorner.CornerRadius = UDim.new(1, 0)
	indCorner.Parent = indicator

	rowBtn.MouseButton1Click:Connect(function()
		state = not state
		indicator.BackgroundColor3 = if state then THEME.AccentGreen else Color3.fromRGB(70, 80, 100)
		callback(state)
	end)
end

createToggleRow("Khóa mục tiêu", 42, TargetLockModule.Enabled, function(newState)
	TargetLockModule.SetEnabled(newState)
	if not isExpanded then
		widgetStroke.Color = if newState then THEME.IdleColor else THEME.PanelStroke
	end
end)

createToggleRow("Khóa NPC / Quái", 76, TargetLockModule.LockNPC, function(newState)
	TargetLockModule.LockNPC = newState
end)

-- Thanh trượt chỉnh bán kính FOV
local sliderLabel = Instance.new("TextLabel")
sliderLabel.Size = UDim2.new(1, -24, 0, 18)
sliderLabel.Position = UDim2.fromOffset(12, 112)
sliderLabel.BackgroundTransparency = 1
sliderLabel.Font = Enum.Font.GothamMedium
sliderLabel.Text = `Bán kính FOV: {TargetLockModule.FOVRadius}`
sliderLabel.TextColor3 = THEME.TextMuted
sliderLabel.TextSize = 11
sliderLabel.TextXAlignment = Enum.TextXAlignment.Left
sliderLabel.Parent = expandedContent

local sliderBg = Instance.new("Frame")
sliderBg.Size = UDim2.new(1, -24, 0, 8)
sliderBg.Position = UDim2.fromOffset(12, 136)
sliderBg.BackgroundColor3 = Color3.fromRGB(30, 38, 52)
sliderBg.Parent = expandedContent

local sBgCorner = Instance.new("UICorner")
sBgCorner.CornerRadius = UDim.new(1, 0)
sBgCorner.Parent = sliderBg

local sliderFill = Instance.new("Frame")
sliderFill.Size = UDim2.fromScale((TargetLockModule.FOVRadius - 50) / 350, 1)
sliderFill.BackgroundColor3 = THEME.IdleColor
sliderFill.Parent = sliderBg

local sFillCorner = Instance.new("UICorner")
sFillCorner.CornerRadius = UDim.new(1, 0)
sFillCorner.Parent = sliderFill

local isDraggingSlider = false
local function updateSliderFromInput(inputPosX: number)
	local relX = math.clamp((inputPosX - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
	sliderFill.Size = UDim2.fromScale(relX, 1)
	local newRadius = math.floor(50 + relX * 350)
	TargetLockModule.SetFOVRadius(newRadius)
	sliderLabel.Text = `Bán kính FOV: {newRadius}`
end

sliderBg.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDraggingSlider = true
		updateSliderFromInput(input.Position.X)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if isDraggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		updateSliderFromInput(input.Position.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDraggingSlider = false
	end
end)

-- ============================================================================
-- 3. LOGIC QUÉT & CACHE HIỆU NĂNG CAO
-- ============================================================================
type CachedEntity = {
	Model: Model,
	Humanoid: Humanoid,
	RootPart: BasePart,
}
local npcCache: { [Model]: CachedEntity } = {}

local function registerNPC(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local hum = instance:FindFirstChildOfClass("Humanoid")
	local root = instance:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and root then
		npcCache[instance] = {
			Model = instance,
			Humanoid = hum,
			RootPart = root,
		}
	end
end

task.spawn(function()
	local enemiesFolder = workspace:WaitForChild("Enemies", 10)
	if not enemiesFolder then
		return
	end
	for _, child in ipairs(enemiesFolder:GetChildren()) do
		registerNPC(child)
	end
	enemiesFolder.ChildAdded:Connect(function(child)
		task.defer(registerNPC, child)
	end)
	enemiesFolder.ChildRemoved:Connect(function(child)
		if child:IsA("Model") then
			npcCache[child] = nil
		end
	end)
end)

local sharedRayParams = RaycastParams.new()
sharedRayParams.FilterType = Enum.RaycastFilterType.Exclude
sharedRayParams.RespectCanCollide = true
local ignoreBuffer: { Instance } = table.create(2)

function TargetLockModule.SetFOVRadius(newRadius: number)
	TargetLockModule.FOVRadius = math.clamp(newRadius, 50, 400)
	fovCircle.Size = UDim2.fromOffset(TargetLockModule.FOVRadius * 2, TargetLockModule.FOVRadius * 2)
end

function TargetLockModule.SetMaxDistance(newDistance: number)
	TargetLockModule.MaxDistance = math.max(10, newDistance)
	maxDistanceSq = TargetLockModule.MaxDistance * TargetLockModule.MaxDistance
end

function TargetLockModule.SetEnabled(state: boolean)
	TargetLockModule.Enabled = state
	fovCircle.Visible = state
	if not state then
		TargetLockModule.LockedTarget = nil
		targetBox.Visible = false
	end
end

local function isVisible(camera: Camera, targetPart: BasePart, targetChar: Model): boolean
	if not TargetLockModule.WallCheck then
		return true
	end
	local origin = camera.CFrame.Position
	local direction = targetPart.Position - origin

	table.clear(ignoreBuffer)
	table.insert(ignoreBuffer, targetChar)
	if LocalPlayer.Character then
		table.insert(ignoreBuffer, LocalPlayer.Character)
	end
	sharedRayParams.FilterDescendantsInstances = ignoreBuffer

	return workspace:Raycast(origin, direction, sharedRayParams) == nil
end

local function findBestPlayer(camera: Camera, center: Vector2): Model?
	local bestPlayerChar: Model? = nil
	local shortestDist = TargetLockModule.FOVRadius
	local origin = camera.CFrame.Position

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			if LocalPlayer.Team and plr.Team == LocalPlayer.Team then
				continue
			end
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local root = plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and hum.Health > 0 and root and not plr.Character:FindFirstChildOfClass("ForceField") then
				local offset = root.Position - origin
				if offset:Dot(offset) <= maxDistanceSq then
					local screenPos, onScreen = camera:WorldToViewportPoint(root.Position)
					if onScreen then
						local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
						if dist <= shortestDist and isVisible(camera, root, plr.Character) then
							shortestDist = dist
							bestPlayerChar = plr.Character
						end
					end
				end
			end
		end
	end
	return bestPlayerChar
end

local function findBestNPC(camera: Camera, center: Vector2): Model?
	if not TargetLockModule.LockNPC then
		return nil
	end
	local bestNPC: Model? = nil
	local shortestDist = TargetLockModule.FOVRadius
	local origin = camera.CFrame.Position

	for model, data in pairs(npcCache) do
		if model.Parent and model ~= LocalPlayer.Character then
			if data.Humanoid.Health > 0 and not model:FindFirstChildOfClass("ForceField") then
				local offset = data.RootPart.Position - origin
				if offset:Dot(offset) <= maxDistanceSq then
					local screenPos, onScreen = camera:WorldToViewportPoint(data.RootPart.Position)
					if onScreen then
						local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
						if dist <= shortestDist and isVisible(camera, data.RootPart, model) then
							shortestDist = dist
							bestNPC = model
						end
					end
				end
			end
		end
	end
	return bestNPC
end

local function findBestTarget(camera: Camera): Model?
	local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)

	local playerTarget = findBestPlayer(camera, center)
	if playerTarget then
		return playerTarget
	end

	return findBestNPC(camera, center)
end

local lastLockedState = false

RunService.RenderStepped:Connect(function()
	if not TargetLockModule.Enabled then
		return
	end

	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
	local target = findBestTarget(camera)
	TargetLockModule.LockedTarget = target

	local isLocked = target ~= nil
	if isLocked ~= lastLockedState then
		lastLockedState = isLocked
		local activeColor = if isLocked then THEME.LockedColor else THEME.IdleColor
		circleStroke.Color = activeColor
		centerDot.BackgroundColor3 = activeColor
	end

	if target then
		local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local pos, visible = camera:WorldToViewportPoint(root.Position)
			if visible and pos.Z > 0 then
				local scaleFactor = math.clamp(2200 / pos.Z, 32, 180)
				targetBox.Position = UDim2.fromOffset(pos.X, pos.Y)
				targetBox.Size = UDim2.fromOffset(scaleFactor * 0.7, scaleFactor)
				targetBox.Visible = true
				return
			end
		end
	end

	targetBox.Visible = false
end)

-- ============================================================================
-- 4. API CÔNG KHAI CHO TOOL / KỸ NĂNG
-- ============================================================================
function TargetLockModule.GetAimPosition(): Vector3
	local target = TargetLockModule.LockedTarget
	if target and target.Parent then
		local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = target:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			return root.Position
		end
	end

	local camera = workspace.CurrentCamera
	if camera then
		local centerRay = camera:ViewportPointToRay(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
		table.clear(ignoreBuffer)
		if LocalPlayer.Character then
			table.insert(ignoreBuffer, LocalPlayer.Character)
		end
		sharedRayParams.FilterDescendantsInstances = ignoreBuffer

		local hitResult = workspace:Raycast(centerRay.Origin, centerRay.Direction * TargetLockModule.MaxDistance, sharedRayParams)
		if hitResult then
			return hitResult.Position
		end
		return centerRay.Origin + centerRay.Direction * TargetLockModule.MaxDistance
	end

	return Vector3.zero
end

function TargetLockModule.GetLockedCharacter(): Model?
	local target = TargetLockModule.LockedTarget
	if target and target.Parent then
		local hum = target:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			return target
		end
	end
	return nil
end

return TargetLockModule
