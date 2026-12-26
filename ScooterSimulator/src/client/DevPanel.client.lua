
-- SCOOTERSIMULATOR | DEVELOPER PANEL

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local flying = false

local walkSpeed = 16
local flySpeed = 80

local flightConnection
local velocity
local gyro

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "ScooterDevPanel"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(290, 330)
panel.Position = UDim2.new(0, 25, 0.5, -165)
panel.BackgroundColor3 = Color3.fromRGB(19, 23, 32)
panel.BorderSizePixel = 0
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 80, 105)
stroke.Thickness = 1.5
stroke.Parent = panel

local function createLabel(name, text, y, height, size)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.new(1, -30, 0, height)
	label.Position = UDim2.fromOffset(15, y)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(240, 243, 250)
	label.TextSize = size or 15
	label.Font = Enum.Font.GothamBold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = panel
	return label
end

local function createButton(text, x, y, width, callback, color)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(width, 38)
	button.Position = UDim2.fromOffset(x, y)
	button.BackgroundColor3 = color or Color3.fromRGB(48, 59, 78)
	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 13
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = panel

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = button

	button.MouseButton1Click:Connect(callback)
	return button
end

createLabel("Title", "SCOOTER SIMULATOR", 14, 25, 17)
createLabel("Subtitle", "DEVELOPER CONTROL PANEL", 39, 20, 10)

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -30, 0, 1)
divider.Position = UDim2.fromOffset(15, 68)
divider.BackgroundColor3 = Color3.fromRGB(65, 75, 92)
divider.BorderSizePixel = 0
divider.Parent = panel

-- WALK SPEED
createLabel("WalkTitle", "VITESSE DE MARCHE", 82, 22, 13)

local walkLabel = createLabel("WalkValue", "16 studs/s", 108, 25, 17)
walkLabel.TextColor3 = Color3.fromRGB(100, 190, 255)

local function updateWalkSpeed()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if humanoid and not flying then
		humanoid.WalkSpeed = walkSpeed
	end

	walkLabel.Text = walkSpeed .. " studs/s"
end

createButton("-", 15, 140, 55, function()
	walkSpeed = math.max(8, walkSpeed - 4)
	updateWalkSpeed()
end)

createButton("+", 80, 140, 55, function()
	walkSpeed = math.min(100, walkSpeed + 4)
	updateWalkSpeed()
end)

createButton("RESET", 145, 140, 130, function()
	walkSpeed = 16
	updateWalkSpeed()
end, Color3.fromRGB(65, 75, 95))

-- FLIGHT
createLabel("FlyTitle", "MODE VOL", 195, 22, 13)

local flyButton = createButton(
	"ACTIVER LE VOL",
	15,
	222,
	260,
	function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		if not root or not humanoid then return end

		if flying then
			flying = false

			if flightConnection then
				flightConnection:Disconnect()
				flightConnection = nil
			end

			if velocity then velocity:Destroy() velocity = nil end
			if gyro then gyro:Destroy() gyro = nil end

			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
			humanoid.WalkSpeed = walkSpeed
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)

			flyButton.Text = "ACTIVER LE VOL"
			flyButton.BackgroundColor3 = Color3.fromRGB(45, 155, 105)
			return
		end

		flying = true
		humanoid.PlatformStand = true
		humanoid.AutoRotate = false

		velocity = Instance.new("BodyVelocity")
		velocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		velocity.Velocity = Vector3.zero
		velocity.Parent = root

		gyro = Instance.new("BodyGyro")
		gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
		gyro.P = 9000
		gyro.CFrame = root.CFrame
		gyro.Parent = root

		flyButton.Text = "DÉSACTIVER LE VOL"
		flyButton.BackgroundColor3 = Color3.fromRGB(190, 65, 65)

		flightConnection = RunService.RenderStepped:Connect(function()
			if not root.Parent then return end

			local camera = workspace.CurrentCamera
			local direction = Vector3.zero

			if UIS:IsKeyDown(Enum.KeyCode.Z) or UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then
				direction += camera.CFrame.LookVector
			end

			if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then
				direction -= camera.CFrame.LookVector
			end

			if UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then
				direction -= camera.CFrame.RightVector
			end

			if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then
				direction += camera.CFrame.RightVector
			end

			if UIS:IsKeyDown(Enum.KeyCode.E) then
				direction += Vector3.yAxis
			end

			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
				direction -= Vector3.yAxis
			end

			if direction.Magnitude > 0 then
				direction = direction.Unit
			end

			velocity.Velocity = direction * flySpeed
			gyro.CFrame = camera.CFrame
		end)
	end,
	Color3.fromRGB(45, 155, 105)
)

-- FLIGHT SPEED
local flyLabel = createLabel("FlyValue", "Vitesse de vol : 80", 270, 22, 12)

createButton("-", 15, 295, 55, function()
	flySpeed = math.max(20, flySpeed - 20)
	flyLabel.Text = "Vitesse de vol : " .. flySpeed
end)

createButton("+", 80, 295, 55, function()
	flySpeed = math.min(400, flySpeed + 20)
	flyLabel.Text = "Vitesse de vol : " .. flySpeed
end)

-- RESPAWN
player.CharacterAdded:Connect(function(character)
	flying = false

	if flightConnection then
		flightConnection:Disconnect()
		flightConnection = nil
	end

	if velocity then velocity:Destroy() velocity = nil end
	if gyro then gyro:Destroy() gyro = nil end

	local humanoid = character:WaitForChild("Humanoid")
	humanoid.WalkSpeed = walkSpeed

	flyButton.Text = "ACTIVER LE VOL"
	flyButton.BackgroundColor3 = Color3.fromRGB(45, 155, 105)
end)

print("ScooterSimulator Dev Panel chargé")
