local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Cấu hình
local CLICK_INTERVAL = 10 -- Thời gian giữa các lần tự động nhấn (giây)
local TOGGLE_KEY = Enum.KeyCode.RightShift -- Phím tắt bật/tắt màn hình đen

-- Trạng thái
local isBlackScreenActive = false
local isSelectingPosition = false
local targetPosition = Vector2.new(500, 300) -- Tọa độ mặc định

-- 1. Tạo giao diện (ScreenGui)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BlackScreenAutoUI"
screenGui.IgnoreGuiInset = true -- Phủ kín cả thanh TopBar của Roblox
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Lớp phủ màn hình đen
local blackFrame = Instance.new("Frame")
blackFrame.Name = "BlackOverlay"
blackFrame.Size = UDim2.new(1, 0, 1, 0)
blackFrame.BackgroundColor3 = Color3.new(0, 0, 0)
blackFrame.BorderSizePixel = 0
blackFrame.Visible = false
blackFrame.ZIndex = 10
blackFrame.Parent = screenGui

-- Điểm đánh dấu tọa độ tự chọn
local targetMarker = Instance.new("Frame")
targetMarker.Name = "TargetMarker"
targetMarker.Size = UDim2.new(0, 16, 0, 16)
targetMarker.AnchorPoint = Vector2.new(0.5, 0.5)
targetMarker.Position = UDim2.new(0, targetPosition.X, 0, targetPosition.Y)
targetMarker.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
targetMarker.BorderSizePixel = 2
targetMarker.BorderColor3 = Color3.new(1, 1, 1)
targetMarker.ZIndex = 12
targetMarker.Parent = screenGui

-- Dòng hướng dẫn trên màn hình đen
local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(0, 450, 0, 40)
infoLabel.Position = UDim2.new(0, 20, 0, 20)
infoLabel.BackgroundTransparency = 1
infoLabel.TextColor3 = Color3.fromRGB(160, 160, 160)
infoLabel.TextSize = 16
infoLabel.Font = Enum.Font.SourceSans
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.Text = "Màn hình đen đang bật | Nhấn [RightShift] để tắt"
infoLabel.ZIndex = 11
infoLabel.Parent = blackFrame

-- Nút chọn tọa độ trên màn hình
local selectBtn = Instance.new("TextButton")
selectBtn.Size = UDim2.new(0, 160, 0, 36)
selectBtn.Position = UDim2.new(0, 20, 0, 60)
selectBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
selectBtn.TextColor3 = Color3.new(1, 1, 1)
selectBtn.Text = "Chọn tọa độ Click"
selectBtn.ZIndex = 5
selectBtn.Parent = screenGui

-- 2. Chức năng chọn tọa độ bằng chuột
selectBtn.MouseButton1Click:Connect(function()
	isSelectingPosition = true
	selectBtn.Text = "Click vào điểm muốn chọn..."
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	-- Chọn vị trí mới khi click chuột trái
	if isSelectingPosition and input.UserInputType == Enum.UserInputType.MouseButton1 then
		local mousePos = UserInputService:GetMouseLocation()
		targetPosition = mousePos
		targetMarker.Position = UDim2.new(0, mousePos.X, 0, mousePos.Y)
		isSelectingPosition = false
		selectBtn.Text = string.format("Tọa độ: (%d, %d)", mousePos.X, mousePos.Y)
		return
	end

	-- Bật / Tắt màn hình đen bằng phím RightShift
	if not gameProcessed and input.KeyCode == TOGGLE_KEY then
		isBlackScreenActive = not isBlackScreenActive
		blackFrame.Visible = isBlackScreenActive
		selectBtn.Visible = not isBlackScreenActive
		targetMarker.Visible = not isBlackScreenActive
	end
end)

-- 3. Hàm thực hiện hành động tại tọa độ đã chọn
local function performActionAtTarget(pos)
	-- Ghi chú: Trong Roblox Studio tiêu chuẩn, LocalScript không thể ép chuột hệ điều hành tự click UI ngoài.
	-- Bạn hãy gọi trực tiếp hàm xử lý sự kiện (ví dụ: bắn RemoteEvent hoặc kích hoạt nút) tại đây:
	local guisAtPos = playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y)
	for _, guiObj in ipairs(guisAtPos) do
		if guiObj:IsA("TextButton") or guiObj:IsA("ImageButton") then
			-- Kích hoạt sự kiện nếu bạn dùng BindableEvent hoặc hàm riêng của nút
			print("Đã kích hoạt nút tại tọa độ:", guiObj.Name)
		end
	end
end

-- Vòng lặp tự động chạy theo chu kỳ
task.spawn(function()
	while true do
		task.wait(CLICK_INTERVAL)
		if isBlackScreenActive then
			performActionAtTarget(targetPosition)
		end
	end
end)
