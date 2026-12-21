local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local COLORS = {
	bg = Color3.fromRGB(14, 15, 24),
	sidebar = Color3.fromRGB(19, 21, 34),
	panel = Color3.fromRGB(28, 30, 48),
	row = Color3.fromRGB(24, 26, 42),
	hover = Color3.fromRGB(43, 46, 72),
	accent = Color3.fromRGB(110, 124, 255),
	accent2 = Color3.fromRGB(190, 100, 255),
	success = Color3.fromRGB(70, 230, 160),
	danger = Color3.fromRGB(255, 90, 110),
	text = Color3.fromRGB(240, 242, 255),
	muted = Color3.fromRGB(140, 146, 178),
	stroke = Color3.fromRGB(44, 48, 76),
	strokeSoft = Color3.fromRGB(32, 35, 56),
}

local COLOR_OPTIONS = {
	{ label = "Белый", value = Color3.fromRGB(255, 255, 255) },
	{ label = "Красный", value = Color3.fromRGB(255, 80, 80) },
	{ label = "Зелёный", value = Color3.fromRGB(80, 230, 120) },
	{ label = "Голубой", value = Color3.fromRGB(80, 200, 255) },
	{ label = "Жёлтый", value = Color3.fromRGB(255, 220, 80) },
	{ label = "Розовый", value = Color3.fromRGB(255, 100, 220) },
	{ label = "Оранжевый", value = Color3.fromRGB(255, 150, 60) },
}

local WEAPON_SKINS = {
	{ label = "Оригинал" },
	{ label = "Золото", color = Color3.fromRGB(255, 200, 60), material = Enum.Material.Metal },
	{ label = "Неон", color = Color3.fromRGB(0, 255, 200), material = Enum.Material.Neon },
	{ label = "Лёд", color = Color3.fromRGB(150, 220, 255), material = Enum.Material.Glass },
	{ label = "Кровь", color = Color3.fromRGB(255, 40, 40), material = Enum.Material.SmoothPlastic },
	{ label = "Тьма", color = Color3.fromRGB(35, 35, 45), material = Enum.Material.Metal },
	{ label = "Роза", color = Color3.fromRGB(255, 80, 200), material = Enum.Material.Neon },
}

local CHARACTER_SKINS = {
	{ label = "Оригинал" },
	{ label = "Золотой", color = Color3.fromRGB(255, 200, 60), material = Enum.Material.Metal },
	{ label = "Неоновый", color = Color3.fromRGB(0, 255, 200), material = Enum.Material.Neon },
	{ label = "Ледяной", color = Color3.fromRGB(150, 220, 255), material = Enum.Material.Glass },
	{ label = "Алый", color = Color3.fromRGB(255, 50, 50), material = Enum.Material.SmoothPlastic },
	{ label = "Тёмный", color = Color3.fromRGB(35, 35, 45), material = Enum.Material.Metal },
}

local function addCorner(inst, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = inst
	return corner
end

local function addStroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or COLORS.stroke
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.Parent = inst
	return s
end

local function addGradient(inst, c1, c2, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rotation or 90
	g.Parent = inst
	return g
end

local function createRecoilGuard(stepName, cfg, isAimApplied)
	local prevCF = nil
	local touchMoved = false
	local inputConn = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			touchMoved = true
		end
	end)

	pcall(function()
		RunService:UnbindFromRenderStep(stepName)
	end)

	RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local cf = camera.CFrame
		if touchMoved then
			touchMoved = false
			prevCF = cf
			return
		end
		if not prevCF then
			prevCF = cf
			return
		end
		if not cfg.aim.noRecoil or isAimApplied() then
			prevCF = cf
			return
		end

		local oldLook = prevCF.LookVector
		local newLook = cf.LookVector
		local oldPitch = math.asin(math.clamp(oldLook.Y, -1, 1))
		local newPitch = math.asin(math.clamp(newLook.Y, -1, 1))
		local oldYaw = math.atan2(-oldLook.X, -oldLook.Z)
		local newYaw = math.atan2(-newLook.X, -newLook.Z)
		local dyaw = newYaw - oldYaw
		if dyaw > math.pi then
			dyaw -= math.pi * 2
		elseif dyaw < -math.pi then
			dyaw += math.pi * 2
		end
		local dpitch = newPitch - oldPitch
		local md = UserInputService:GetMouseDelta()
		local recoilPitch = 0
		if math.abs(md.X) > 1 then
			local sens = -dyaw / md.X
			if sens > 0 then
				recoilPitch = dpitch + md.Y * sens
			end
		elseif math.abs(md.Y) < 0.5 then
			recoilPitch = dpitch
		end

		if math.abs(recoilPitch) > 0.0005 then
			local pitch = math.clamp(newPitch - recoilPitch, -math.pi / 2 + 0.01, math.pi / 2 - 0.01)
			local look = Vector3.new(-math.sin(newYaw) * math.cos(pitch), math.sin(pitch), -math.cos(newYaw) * math.cos(pitch))
			camera.CFrame = CFrame.lookAt(cf.Position, cf.Position + look)
			cf = camera.CFrame
		end
		prevCF = cf
	end)

	return {
		Destroy = function()
			pcall(function()
				RunService:UnbindFromRenderStep(stepName)
			end)
			inputConn:Disconnect()
		end,
	}
end

local KEY_LABELS = {
	MouseButton1 = "ЛКМ",
	MouseButton2 = "ПКМ",
	MouseButton3 = "СКМ",
	Space = "Пробел",
	LeftShift = "LShift",
	RightShift = "RShift",
	LeftControl = "LCtrl",
	RightControl = "RCtrl",
	LeftAlt = "LAlt",
	RightAlt = "RAlt",
	Tab = "Tab",
}

local function keyLabel(bind)
	return KEY_LABELS[bind] or bind
end

local function createToggle(parent, text, default, onChange)
	local row = Instance.new("Frame")
	row.Name = text
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.row
	row.BorderSizePixel = 0
	row.Parent = parent
	addCorner(row, UDim.new(0, 8))
	addStroke(row, COLORS.strokeSoft, 1, 0.4)

	local label = Instance.new("TextLabel")
	label.Parent = row
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(1, -70, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left

	local switch = Instance.new("TextButton")
	switch.Parent = row
	switch.AnchorPoint = Vector2.new(1, 0.5)
	switch.Position = UDim2.new(1, -12, 0.5, 0)
	switch.Size = UDim2.fromOffset(44, 22)
	switch.BackgroundColor3 = COLORS.panel
	switch.Text = ""
	switch.AutoButtonColor = false
	switch.ZIndex = 8
	addCorner(switch, UDim.new(1, 0))
	local switchGrad = Instance.new("UIGradient")
	switchGrad.Color = ColorSequence.new(COLORS.accent, COLORS.accent2)
	switchGrad.Parent = switch
	switchGrad.Enabled = false

	local knob = Instance.new("Frame")
	knob.Parent = switch
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(18, 18)
	knob.BackgroundColor3 = COLORS.muted
	knob.BorderSizePixel = 0
	addCorner(knob, UDim.new(1, 0))

	local state = default == true

	local function apply(animate)
		local color = state and COLORS.accent or COLORS.panel
		local knobColor = state and COLORS.text or COLORS.muted
		local knobPos = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		switchGrad.Enabled = state
		if animate then
			TweenService:Create(switch, TweenInfo.new(0.15), { BackgroundColor3 = color }):Play()
			TweenService:Create(knob, TweenInfo.new(0.15), { BackgroundColor3 = knobColor, Position = knobPos }):Play()
		else
			switch.BackgroundColor3 = color
			knob.BackgroundColor3 = knobColor
			knob.Position = knobPos
		end
	end

	switch.MouseButton1Click:Connect(function()
		state = not state
		apply(true)
		if onChange then
			onChange(state)
		end
	end)

	apply(false)

	return {
		Value = function()
			return state
		end,
		Set = function(v)
			state = v == true
			apply(false)
		end,
	}
end

local function createSlider(parent, text, min, max, default, onChange)
	local row = Instance.new("Frame")
	row.Name = text
	row.Size = UDim2.new(1, 0, 0, 56)
	row.BackgroundColor3 = COLORS.row
	row.BorderSizePixel = 0
	row.Parent = parent
	addCorner(row, UDim.new(0, 8))
	addStroke(row, COLORS.strokeSoft, 1, 0.4)

	local label = Instance.new("TextLabel")
	label.Parent = row
	label.Position = UDim2.new(0, 12, 0, 6)
	label.Size = UDim2.new(1, -80, 0, 18)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Parent = row
	valueLabel.Position = UDim2.new(1, -70, 0, 6)
	valueLabel.Size = UDim2.fromOffset(58, 18)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = tostring(default)
	valueLabel.TextColor3 = COLORS.muted
	valueLabel.TextSize = 13
	valueLabel.Font = Enum.Font.GothamMedium
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right

	local bar = Instance.new("Frame")
	bar.Parent = row
	bar.Position = UDim2.new(0, 12, 0, 36)
	bar.Size = UDim2.new(1, -24, 0, 6)
	bar.BackgroundColor3 = COLORS.panel
	bar.BorderSizePixel = 0
	addCorner(bar, UDim.new(1, 0))

	local fill = Instance.new("Frame")
	fill.Parent = bar
	fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
	fill.BackgroundColor3 = COLORS.accent
	fill.BorderSizePixel = 0
	addCorner(fill, UDim.new(1, 0))
	local fillGrad = Instance.new("UIGradient")
	fillGrad.Color = ColorSequence.new(COLORS.accent, COLORS.accent2)
	fillGrad.Parent = fill

	local hit = Instance.new("TextButton")
	hit.Parent = row
	hit.Position = UDim2.new(0, 12, 0, 28)
	hit.Size = UDim2.new(1, -24, 0, 24)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.AutoButtonColor = false

	local value = default
	local draggingSlider = false

	local function update(fromUser)
		value = math.clamp(math.floor(value + 0.5), min, max)
		fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
		valueLabel.Text = tostring(value)
		if fromUser and onChange then
			onChange(value)
		end
	end

	local function setFromInput(input)
		local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		value = min + (max - min) * rel
		update(true)
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = true
			setFromInput(input)
		end
	end)

	local connChanged = UserInputService.InputChanged:Connect(function(input)
		if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromInput(input)
		end
	end)

	local connEnded = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = false
		end
	end)

	update(false)

	return {
		Value = function()
			return value
		end,
		Set = function(v)
			value = v
			update(false)
		end,
		Destroy = function()
			connChanged:Disconnect()
			connEnded:Disconnect()
		end,
	}
end

local function createCycle(parent, text, options, defaultIndex, onChange)
	local row = Instance.new("Frame")
	row.Name = text
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.row
	row.BorderSizePixel = 0
	row.Parent = parent
	addCorner(row, UDim.new(0, 8))
	addStroke(row, COLORS.strokeSoft, 1, 0.4)

	local label = Instance.new("TextLabel")
	label.Parent = row
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(1, -160, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left

	local button = Instance.new("TextButton")
	button.Parent = row
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(130, 32)
	button.BackgroundColor3 = COLORS.panel
	button.TextColor3 = COLORS.text
	button.TextSize = 13
	button.Font = Enum.Font.GothamMedium
	button.AutoButtonColor = false
	button.ZIndex = 8
	addCorner(button, UDim.new(0, 8))

	local index = defaultIndex or 1

	local function render()
		button.Text = options[index].label
	end

	render()

	button.MouseButton1Click:Connect(function()
		index = index % #options + 1
		render()
		if onChange then
			onChange(options[index].value)
		end
	end)

	return {
		Value = function()
			return options[index].value
		end,
		SetByValue = function(v)
			for i, opt in ipairs(options) do
				if opt.value == v then
					index = i
					render()
					return
				end
			end
		end,
	}
end

local function createKeybind(parent, text, defaultBind, onChange)
	local row = Instance.new("Frame")
	row.Name = text
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.row
	row.BorderSizePixel = 0
	row.Parent = parent
	addCorner(row, UDim.new(0, 8))
	addStroke(row, COLORS.strokeSoft, 1, 0.4)

	local label = Instance.new("TextLabel")
	label.Parent = row
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(1, -160, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left

	local button = Instance.new("TextButton")
	button.Parent = row
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(140, 32)
	button.BackgroundColor3 = COLORS.panel
	button.Text = keyLabel(defaultBind)
	button.TextColor3 = COLORS.text
	button.TextSize = 13
	button.Font = Enum.Font.GothamMedium
	button.AutoButtonColor = false
	button.ZIndex = 8
	addCorner(button, UDim.new(0, 8))

	local current = defaultBind
	local waiting = false

	local function stopWaiting()
		waiting = false
		button.Text = keyLabel(current)
		button.BackgroundColor3 = COLORS.panel
	end

	local conn = UserInputService.InputBegan:Connect(function(input)
		if not waiting then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local name = input.KeyCode.Name
			if name == "Unknown" then
				return
			end
			current = name
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				local apos = button.AbsolutePosition
				local asize = button.AbsoluteSize
				local pos = input.Position
				if pos.X >= apos.X and pos.X <= apos.X + asize.X and pos.Y >= apos.Y and pos.Y <= apos.Y + asize.Y then
					return
				end
			end
			current = input.UserInputType.Name
		else
			return
		end
		stopWaiting()
		if onChange then
			onChange(current)
		end
	end)

	button.MouseButton1Click:Connect(function()
		if waiting then
			stopWaiting()
			return
		end
		waiting = true
		button.Text = "Нажмите клавишу..."
		button.BackgroundColor3 = COLORS.accent
	end)

	return {
		Value = function()
			return current
		end,
		Set = function(bind)
			current = bind
			stopWaiting()
		end,
		Destroy = function()
			conn:Disconnect()
		end,
	}
end

local function createButton(parent, text, onClick)
	local button = Instance.new("TextButton")
	button.Name = text
	button.Parent = parent
	button.Size = UDim2.new(1, 0, 0, 40)
	button.BackgroundColor3 = COLORS.panel
	button.BorderSizePixel = 0
	button.Text = text
	button.TextColor3 = COLORS.text
	button.TextSize = 14
	button.Font = Enum.Font.GothamMedium
	button.AutoButtonColor = false
	button.ZIndex = 8
	addCorner(button, UDim.new(0, 8))
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.hover }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel }):Play()
	end)
	button.MouseButton1Click:Connect(function()
		if onClick then
			pcall(onClick)
		end
	end)
	return button
end

local function createTextBox(parent, text, default)
	local row = Instance.new("Frame")
	row.Name = text
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.row
	row.BorderSizePixel = 0
	row.Parent = parent
	addCorner(row, UDim.new(0, 8))
	addStroke(row, COLORS.strokeSoft, 1, 0.4)

	local label = Instance.new("TextLabel")
	label.Parent = row
	label.Position = UDim2.new(0, 12, 0, 0)
	label.Size = UDim2.new(1, -160, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.text
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left

	local box = Instance.new("TextBox")
	box.Parent = row
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -10, 0.5, 0)
	box.Size = UDim2.fromOffset(140, 32)
	box.BackgroundColor3 = COLORS.panel
	box.BorderSizePixel = 0
	box.Text = default
	box.PlaceholderText = default
	box.TextColor3 = COLORS.text
	box.PlaceholderColor3 = COLORS.muted
	box.TextSize = 13
	box.Font = Enum.Font.GothamMedium
	box.ClearTextOnFocus = false
	box.ZIndex = 8
	addCorner(box, UDim.new(0, 8))

	return {
		box = box,
		Value = function()
			return box.Text
		end,
		Set = function(v)
			box.Text = tostring(v)
		end,
	}
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "lithiumus"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parented = pcall(function()
	screenGui.Parent = game:GetService("CoreGui")
end)
if not parented or not screenGui.Parent then
	screenGui.Parent = player:WaitForChild("PlayerGui")
end

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "Toggle"
toggleButton.Parent = screenGui
toggleButton.Size = UDim2.fromOffset(48, 48)
toggleButton.Position = UDim2.new(0, 16, 0.5, -24)
toggleButton.BackgroundColor3 = COLORS.accent
toggleButton.Text = "L"
toggleButton.TextColor3 = COLORS.text
toggleButton.TextSize = 20
toggleButton.Font = Enum.Font.GothamBlack
toggleButton.AutoButtonColor = false
toggleButton.ZIndex = 10
addCorner(toggleButton, UDim.new(0, 14))

local toggleGrad = Instance.new("UIGradient")
toggleGrad.Color = ColorSequence.new(COLORS.accent, COLORS.accent2)
toggleGrad.Rotation = 45
toggleGrad.Parent = toggleButton

local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = COLORS.text
toggleStroke.Thickness = 1.5
toggleStroke.Transparency = 0.6
toggleStroke.Parent = toggleButton

if isMobile then
	toggleButton.Size = UDim2.fromOffset(56, 56)
	toggleButton.Position = UDim2.new(0, 12, 0, 12)
	toggleButton.TextSize = 24
end

local main = Instance.new("Frame")
main.Name = "Main"
main.Parent = screenGui
main.Size = UDim2.fromOffset(620, 430)
main.AnchorPoint = Vector2.new(0, 0.5)
main.Position = UDim2.new(0, 78, 0.5, 0)
main.BackgroundColor3 = COLORS.bg
main.BorderSizePixel = 0
main.Visible = false
main.ClipsDescendants = true
main.ZIndex = 5
addCorner(main, UDim.new(0, 18))

local mainGradient = Instance.new("UIGradient")
mainGradient.Color = ColorSequence.new(Color3.fromRGB(24, 26, 44), Color3.fromRGB(12, 13, 21))
mainGradient.Rotation = 90
mainGradient.Parent = main

local mainScale = Instance.new("UIScale")
mainScale.Parent = main
local hubScale = 1

local function updateHubScale()
	local size = screenGui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		local cam = workspace.CurrentCamera
		size = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	local scale = math.min(1, (size.X - 24) / 620, (size.Y - 24) / 430)
	hubScale = scale
	mainScale.Scale = scale
	if isMobile or scale < 0.95 then
		main.AnchorPoint = Vector2.new(0.5, 0.5)
		main.Position = UDim2.new(0.5, 0, 0.5, 0)
	else
		main.AnchorPoint = Vector2.new(0, 0.5)
		main.Position = UDim2.new(0, 78, 0.5, 0)
	end
end

screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateHubScale)
updateHubScale()

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = COLORS.accent
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.65
mainStroke.Parent = main

local topGlow = Instance.new("Frame")
topGlow.Name = "TopGlow"
topGlow.Parent = main
topGlow.Position = UDim2.new(0, 22, 0, 0)
topGlow.Size = UDim2.new(1, -44, 0, 2)
topGlow.BackgroundColor3 = COLORS.accent
topGlow.BorderSizePixel = 0
topGlow.ZIndex = 9
addCorner(topGlow, UDim.new(1, 0))
local topGlowGrad = addGradient(topGlow, COLORS.accent, COLORS.accent2, 0)
topGlowGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 1),
})

local header = Instance.new("Frame")
header.Name = "Header"
header.Parent = main
header.Size = UDim2.new(1, 0, 0, 44)
header.BackgroundTransparency = 1
header.BorderSizePixel = 0
header.Active = true
header.ZIndex = 6

local titleDot = Instance.new("Frame")
titleDot.Name = "Dot"
titleDot.Parent = header
titleDot.AnchorPoint = Vector2.new(0, 0.5)
titleDot.Position = UDim2.new(0, 18, 0.5, 0)
titleDot.Size = UDim2.fromOffset(8, 8)
titleDot.BackgroundColor3 = COLORS.accent
titleDot.BorderSizePixel = 0
titleDot.ZIndex = 8
addCorner(titleDot, UDim.new(1, 0))
addGradient(titleDot, COLORS.accent, COLORS.accent2, 45)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Parent = header
title.Position = UDim2.new(0, 34, 0, 0)
title.Size = UDim2.new(0, 90, 1, 0)
title.BackgroundTransparency = 1
title.Text = "lithiumus"
title.TextColor3 = COLORS.text
title.TextSize = 16
title.Font = Enum.Font.GothamBlack
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 7

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitle"
subtitle.Parent = header
subtitle.Position = UDim2.new(0, 128, 0, 0)
subtitle.Size = UDim2.new(0, 120, 1, 0)
subtitle.BackgroundTransparency = 1
subtitle.Text = "defusal"
subtitle.TextColor3 = COLORS.muted
subtitle.TextSize = 11
subtitle.Font = Enum.Font.GothamBold
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 7

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.Parent = header
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, -10, 0.5, 0)
closeButton.Size = UDim2.fromOffset(36, 36)
closeButton.BackgroundColor3 = COLORS.panel
closeButton.Text = "×"
closeButton.TextColor3 = COLORS.muted
closeButton.TextSize = 20
closeButton.Font = Enum.Font.GothamBold
closeButton.AutoButtonColor = false
closeButton.ZIndex = 7
addCorner(closeButton, UDim.new(0, 10))
addStroke(closeButton, COLORS.strokeSoft, 1, 0.25)
closeButton.MouseEnter:Connect(function()
	TweenService:Create(closeButton, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.danger, TextColor3 = COLORS.text }):Play()
end)
closeButton.MouseLeave:Connect(function()
	TweenService:Create(closeButton, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel, TextColor3 = COLORS.muted }):Play()
end)

local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.Parent = main
sidebar.Position = UDim2.fromOffset(0, 44)
sidebar.Size = UDim2.fromOffset(170, 386)
sidebar.BackgroundColor3 = COLORS.sidebar
sidebar.BorderSizePixel = 0
sidebar.ZIndex = 6

local sidebarLine = Instance.new("Frame")
sidebarLine.Name = "Edge"
sidebarLine.Parent = sidebar
sidebarLine.Position = UDim2.new(1, -1, 0, 0)
sidebarLine.Size = UDim2.new(0, 1, 1, 0)
sidebarLine.BackgroundColor3 = COLORS.stroke
sidebarLine.BackgroundTransparency = 0.35
sidebarLine.BorderSizePixel = 0
sidebarLine.ZIndex = 7

local modesTitle = Instance.new("TextLabel")
modesTitle.Parent = sidebar
modesTitle.Position = UDim2.fromOffset(14, 10)
modesTitle.Size = UDim2.fromOffset(140, 16)
modesTitle.BackgroundTransparency = 1
modesTitle.Text = "РЕЖИМЫ"
modesTitle.TextColor3 = COLORS.muted
modesTitle.TextSize = 11
modesTitle.Font = Enum.Font.GothamBold
modesTitle.TextXAlignment = Enum.TextXAlignment.Left
modesTitle.ZIndex = 7

local modesList = Instance.new("ScrollingFrame")
modesList.Name = "Modes"
modesList.Parent = sidebar
modesList.Position = UDim2.fromOffset(10, 34)
modesList.Size = UDim2.fromOffset(150, 270)
modesList.BackgroundTransparency = 1
modesList.BorderSizePixel = 0
modesList.CanvasSize = UDim2.new()
modesList.AutomaticCanvasSize = Enum.AutomaticSize.Y
modesList.ScrollingDirection = Enum.ScrollingDirection.Y
modesList.ScrollBarThickness = 3
modesList.ScrollBarImageColor3 = COLORS.accent
modesList.ZIndex = 7

local modesLayout = Instance.new("UIListLayout")
modesLayout.Parent = modesList
modesLayout.Padding = UDim.new(0, 6)
modesLayout.SortOrder = Enum.SortOrder.LayoutOrder

local defusalTab = Instance.new("TextButton")
defusalTab.Name = "Defusal"
defusalTab.Parent = modesList
defusalTab.Size = UDim2.new(1, 0, 0, 38)
defusalTab.BackgroundColor3 = COLORS.panel
defusalTab.BorderSizePixel = 0
defusalTab.Text = "Defusal"
defusalTab.TextColor3 = COLORS.text
defusalTab.TextSize = 14
defusalTab.Font = Enum.Font.GothamMedium
defusalTab.TextXAlignment = Enum.TextXAlignment.Left
defusalTab.AutoButtonColor = false
defusalTab.ZIndex = 8
addCorner(defusalTab, UDim.new(0, 8))
addStroke(defusalTab, COLORS.strokeSoft, 1, 0.3)
defusalTab.MouseEnter:Connect(function()
	if defusalTab.BackgroundColor3 ~= COLORS.accent then
		TweenService:Create(defusalTab, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.hover }):Play()
	end
end)
defusalTab.MouseLeave:Connect(function()
	if defusalTab.BackgroundColor3 ~= COLORS.accent then
		TweenService:Create(defusalTab, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel }):Play()
	end
end)

local defusalPad = Instance.new("UIPadding")
defusalPad.PaddingLeft = UDim.new(0, 12)
defusalPad.Parent = defusalTab

local blockstrikeTab = Instance.new("TextButton")
blockstrikeTab.Name = "BloxStrike"
blockstrikeTab.Parent = modesList
blockstrikeTab.Size = UDim2.new(1, 0, 0, 38)
blockstrikeTab.BackgroundColor3 = COLORS.panel
blockstrikeTab.BorderSizePixel = 0
blockstrikeTab.Text = "BloxStrike"
blockstrikeTab.TextColor3 = COLORS.text
blockstrikeTab.TextSize = 14
blockstrikeTab.Font = Enum.Font.GothamMedium
blockstrikeTab.TextXAlignment = Enum.TextXAlignment.Left
blockstrikeTab.AutoButtonColor = false
blockstrikeTab.ZIndex = 8
addCorner(blockstrikeTab, UDim.new(0, 8))
addStroke(blockstrikeTab, COLORS.strokeSoft, 1, 0.3)
local blockstrikePad = Instance.new("UIPadding")
blockstrikePad.PaddingLeft = UDim.new(0, 12)
blockstrikePad.Parent = blockstrikeTab
blockstrikeTab.MouseEnter:Connect(function()
	if blockstrikeTab.BackgroundColor3 ~= COLORS.accent then
		TweenService:Create(blockstrikeTab, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.hover }):Play()
	end
end)
blockstrikeTab.MouseLeave:Connect(function()
	if blockstrikeTab.BackgroundColor3 ~= COLORS.accent then
		TweenService:Create(blockstrikeTab, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel }):Play()
	end
end)

local launchButton = Instance.new("TextButton")
launchButton.Name = "Launch"
launchButton.Parent = sidebar
launchButton.Position = UDim2.new(0, 10, 1, -52)
launchButton.Size = UDim2.fromOffset(150, 40)
launchButton.BackgroundColor3 = COLORS.accent
launchButton.BorderSizePixel = 0
launchButton.Text = "Запустить"
launchButton.TextColor3 = COLORS.text
launchButton.TextSize = 15
launchButton.Font = Enum.Font.GothamBold
launchButton.AutoButtonColor = false
launchButton.Visible = false
launchButton.ZIndex = 8
addCorner(launchButton, UDim.new(0, 12))
addGradient(launchButton, COLORS.accent, COLORS.accent2, 0)
addStroke(launchButton, COLORS.accent, 1.5, 0.45)
launchButton.MouseEnter:Connect(function()
	TweenService:Create(launchButton, TweenInfo.new(0.12), { BackgroundTransparency = 0.15 }):Play()
end)
launchButton.MouseLeave:Connect(function()
	TweenService:Create(launchButton, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
end)

local content = Instance.new("Frame")
content.Name = "Content"
content.Parent = main
content.Position = UDim2.fromOffset(170, 44)
content.Size = UDim2.fromOffset(450, 386)
content.BackgroundTransparency = 1
content.ZIndex = 6

local emptyLabel = Instance.new("TextLabel")
emptyLabel.Parent = content
emptyLabel.Size = UDim2.new(1, 0, 1, 0)
emptyLabel.BackgroundTransparency = 1
emptyLabel.Text = "Выберите режим в списке слева"
emptyLabel.TextColor3 = COLORS.muted
emptyLabel.TextSize = 15
emptyLabel.Font = Enum.Font.GothamMedium
emptyLabel.ZIndex = 7

local introFrame = Instance.new("Frame")
introFrame.Parent = content
introFrame.Position = UDim2.fromOffset(16, 16)
introFrame.Size = UDim2.new(1, -32, 1, -32)
introFrame.BackgroundColor3 = COLORS.panel
introFrame.BackgroundTransparency = 0.15
introFrame.BorderSizePixel = 0
introFrame.Visible = false
introFrame.ZIndex = 7
addCorner(introFrame, UDim.new(0, 14))
addStroke(introFrame, COLORS.stroke, 1, 0.35)

local introTitle = Instance.new("TextLabel")
introTitle.Parent = introFrame
introTitle.Position = UDim2.fromOffset(18, 16)
introTitle.Size = UDim2.new(1, -36, 0, 28)
introTitle.BackgroundTransparency = 1
introTitle.Text = "Defusal"
introTitle.TextColor3 = COLORS.text
introTitle.TextSize = 24
introTitle.Font = Enum.Font.GothamBold
introTitle.TextXAlignment = Enum.TextXAlignment.Left
introTitle.ZIndex = 8

local introLine = Instance.new("Frame")
introLine.Parent = introFrame
introLine.Position = UDim2.fromOffset(18, 48)
introLine.Size = UDim2.fromOffset(46, 3)
introLine.BackgroundColor3 = COLORS.accent
introLine.BorderSizePixel = 0
introLine.ZIndex = 8
addCorner(introLine, UDim.new(1, 0))
addGradient(introLine, COLORS.accent, COLORS.accent2, 0)

local introDesc = Instance.new("TextLabel")
introDesc.Parent = introFrame
introDesc.Position = UDim2.fromOffset(18, 60)
introDesc.Size = UDim2.new(1, -36, 0, 44)
introDesc.BackgroundTransparency = 1
introDesc.Text = "Aim, Silent Aim, ESP, скинченджер и конфиги для игры Defusal. Нажмите «Запустить» слева."
introDesc.TextColor3 = COLORS.muted
introDesc.TextSize = 14
introDesc.Font = Enum.Font.GothamMedium
introDesc.TextWrapped = true
introDesc.TextXAlignment = Enum.TextXAlignment.Left
introDesc.TextYAlignment = Enum.TextYAlignment.Top
introDesc.ZIndex = 8

local introFeatures = Instance.new("TextLabel")
introFeatures.Parent = introFrame
introFeatures.Position = UDim2.fromOffset(18, 112)
introFeatures.Size = UDim2.new(1, -36, 0, 140)
introFeatures.BackgroundTransparency = 1
introFeatures.Text = "• Aim — wall check, хитбоксы, FOV-кружок\n• Silent Aim — хук Mouse.Hit / Raycast\n• ESP — tracers, chams, превью персонажа\n• Скины оружия и персонажа\n• Конфиги: сохранить / загрузить"
introFeatures.TextColor3 = COLORS.text
introFeatures.TextSize = 13
introFeatures.Font = Enum.Font.GothamMedium
introFeatures.TextWrapped = true
introFeatures.TextXAlignment = Enum.TextXAlignment.Left
introFeatures.TextYAlignment = Enum.TextYAlignment.Top
introFeatures.ZIndex = 8

local selectedMode = "Defusal"
local activeMode = nil
local controllers = {}
local isOpen = false

local function setOpen(state)
	isOpen = state
	if state then
		main.Visible = true
		mainScale.Scale = hubScale * 0.94
		TweenService:Create(mainScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hubScale }):Play()
	else
		TweenService:Create(mainScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = hubScale * 0.94 }):Play()
		task.delay(0.12, function()
			if not isOpen then
				main.Visible = false
				mainScale.Scale = hubScale
			end
		end)
	end
end

local function showIntro()
	emptyLabel.Visible = false
	introFrame.Visible = true
end

local function hideIntro()
	emptyLabel.Visible = false
	introFrame.Visible = false
end

toggleButton.MouseButton1Click:Connect(function()
	setOpen(not isOpen)
end)

closeButton.MouseButton1Click:Connect(function()
	setOpen(false)
end)

local launchErrorLabel = Instance.new("TextLabel")
launchErrorLabel.Name = "LaunchError"
launchErrorLabel.Parent = content
launchErrorLabel.Position = UDim2.fromOffset(16, 250)
launchErrorLabel.Size = UDim2.new(1, -32, 0, 80)
launchErrorLabel.BackgroundTransparency = 1
launchErrorLabel.Text = ""
launchErrorLabel.TextColor3 = COLORS.danger
launchErrorLabel.TextSize = 13
launchErrorLabel.Font = Enum.Font.GothamMedium
launchErrorLabel.TextWrapped = true
launchErrorLabel.TextXAlignment = Enum.TextXAlignment.Left
launchErrorLabel.TextYAlignment = Enum.TextYAlignment.Top
launchErrorLabel.ZIndex = 20
launchErrorLabel.Visible = false

local GAME_FILES = {
	Defusal = { "lithiumus-defusal.lua", "defusal.lua", "games/defusal.lua", "lithiumus/games/defusal.lua" },
	BloxStrike = { "lithiumus-bloxstrike.lua", "bloxstrike.lua", "games/bloxstrike.lua", "lithiumus/games/bloxstrike.lua" },
}

local GAME_URLS = {
	Defusal = "",
	BloxStrike = "",
}

local GAME_PLACES = {
	Defusal = { 79393329652220 },
	BloxStrike = { 114234929420007 },
}

local function isCorrectPlace(name)
	local places = GAME_PLACES[name]
	if not places then
		return true
	end
	local currentPlace = game and game.PlaceId
	for _, id in ipairs(places) do
		if currentPlace == id then
			return true
		end
	end
	return false
end

if type(getgenv) == "function" then
	local env = getgenv()
	if type(env.LITHIUMUS_GAME_URLS) == "table" then
		for k, v in pairs(env.LITHIUMUS_GAME_URLS) do
			if type(k) == "string" and type(v) == "string" then
				GAME_URLS[k] = v
			end
		end
	end
end

local function stripBom(src)
	if type(src) ~= "string" then
		return src
	end
	if src:sub(1, 3) == "\239\187\191" then
		return src:sub(4)
	end
	return src
end

local function readGameFile(path)
	if type(readfile) ~= "function" then
		return nil
	end
	if type(isfile) == "function" then
		local okFile, exists = pcall(isfile, path)
		if not okFile or not exists then
			return nil
		end
	end
	local ok, data = pcall(readfile, path)
	if ok and type(data) == "string" and #data > 100 then
		return stripBom(data)
	end
	return nil
end

local EMBEDDED_SOURCES = {
	Defusal = [====[
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local mouse = player:GetMouse()

local function makeDefaultCfg()
	return {
		aim = {
			enabled = false, key = "MouseButton2", fov = 140, smooth = 8, distance = 400,
			teamCheck = true, wallCheck = false, part = "Head", priority = "fov", noRecoil = false, noSpread = false,
			showFov = true, fovColor = Color3.fromRGB(255, 255, 255), fovThickness = 2, fovTransparency = 50,
		},
		silent = {
			enabled = false, key = "MouseButton1", fov = 140, distance = 500,
			teamCheck = true, wallCheck = true, part = "Head", priority = "fov",
			showFov = true, fovColor = Color3.fromRGB(255, 150, 60), fovThickness = 2, fovTransparency = 50,
		},
		esp = {
			enabled = false, teamCheck = true, showName = true, showDistance = true, showHealth = true,
			distance = 1000, color = Color3.fromRGB(255, 80, 80),
			showTracers = false, tracerColor = Color3.fromRGB(255, 255, 255), tracerThickness = 2,
			chams = false, chamsColor = Color3.fromRGB(255, 80, 80), chamsOpacity = 75,
		},
		player = { speed = 16, jump = 50, infJump = false, fly = false, flySpeed = 80 },
		skin = { enabled = false, weaponSkin = 1, characterSkin = 1 },
	}
end

return function(ctx)
	local container = ctx.container
	local screenGui = ctx.screenGui
	local isMobile = ctx.isMobile
	local COLORS = ctx.colors
	local COLOR_OPTIONS = ctx.colorOptions
	local WEAPON_SKINS = ctx.weaponSkins
	local CHARACTER_SKINS = ctx.characterSkins
	local createToggle = ctx.ui.createToggle
	local createSlider = ctx.ui.createSlider
	local createCycle = ctx.ui.createCycle
	local createKeybind = ctx.ui.createKeybind
	local createButton = ctx.ui.createButton
	local createTextBox = ctx.ui.createTextBox
	local addCorner = ctx.ui.addCorner
	local addStroke = ctx.ui.addStroke
	local addGradient = ctx.ui.addGradient
	local createRecoilGuard = ctx.ui.createRecoilGuard

	local cfg = makeDefaultCfg()
	local controller = { active = true }
	local conns = {}
	local controls = {}
	local ui = {}
	local espTracked = {}
	local skinOriginals = {}
	local silentTarget = nil
	local touchAimActive = false
	local aimInput = nil
	local flyConn = nil
	local skinTimer = 0
	local aimApplied = false
	local weaponOriginal = {}
	local weaponModTimer = 0
	local WEAPON_ZERO_ATTRS = {
		"RecoilX", "RecoilY", "Spread", "JumpSpread", "LadderSpread",
		"LandSpread", "MoveSpread", "CrouchSpread", "FireSpread",
	}

	local function reg(control)
		table.insert(controls, control)
		return control
	end

	local function makeFovCircle(name)
		local circle = Instance.new("Frame")
		circle.Name = name
		circle.Parent = screenGui
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.new(0.5, 0, 0.5, 0)
		circle.BackgroundTransparency = 1
		circle.BorderSizePixel = 0
		circle.Visible = false
		circle.Active = false
		circle.ZIndex = 20
		addCorner(circle, UDim.new(1, 0))
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Transparency = 0.5
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Parent = circle
		return circle, stroke
	end

	local aimCircle, aimStroke = makeFovCircle("AimFov")
	local silentCircle, silentStroke = makeFovCircle("SilentFov")

	local aimTouchButton = Instance.new("TextButton")
	aimTouchButton.Name = "AimTouch"
	aimTouchButton.Parent = screenGui
	aimTouchButton.AnchorPoint = Vector2.new(1, 0.5)
	aimTouchButton.Position = UDim2.new(1, -12, 0.5, 0)
	aimTouchButton.Size = UDim2.fromOffset(68, 68)
	aimTouchButton.BackgroundColor3 = COLORS.accent
	aimTouchButton.BackgroundTransparency = 0.3
	aimTouchButton.Text = "АИМ"
	aimTouchButton.TextColor3 = COLORS.text
	aimTouchButton.TextSize = 15
	aimTouchButton.Font = Enum.Font.GothamBold
	aimTouchButton.AutoButtonColor = false
	aimTouchButton.Visible = false
	aimTouchButton.ZIndex = 20
	addCorner(aimTouchButton, UDim.new(1, 0))

	table.insert(conns, aimTouchButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			aimInput = input
			touchAimActive = true
			aimTouchButton.BackgroundTransparency = 0.05
		end
	end))

	table.insert(conns, aimTouchButton.InputEnded:Connect(function(input)
		if input == aimInput then
			aimInput = nil
			touchAimActive = false
			aimTouchButton.BackgroundTransparency = 0.3
		end
	end))

	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input == aimInput then
			aimInput = nil
			touchAimActive = false
			aimTouchButton.BackgroundTransparency = 0.3
		end
	end))

	local function getHumanoid()
		local char = player.Character
		if not char then
			return nil, nil
		end
		return char:FindFirstChildOfClass("Humanoid"), char
	end

	local function applySpeed()
		local hum = getHumanoid()
		if hum then
			hum.WalkSpeed = cfg.player.speed
		end
	end

	local function applyJump()
		local hum = getHumanoid()
		if hum then
			hum.UseJumpPower = true
			hum.JumpPower = cfg.player.jump
		end
	end

	local function applyCharacter()
		applySpeed()
		applyJump()
	end

	local function stopFly()
		if flyConn then
			flyConn:Disconnect()
			flyConn = nil
		end
		local hum = getHumanoid()
		if hum then
			hum.PlatformStand = false
		end
	end

	local function startFly()
		stopFly()
		flyConn = RunService.RenderStepped:Connect(function(dt)
			if not cfg.player.fly then
				return
			end
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local cam = workspace.CurrentCamera
			if not root or not hum or not cam then
				return
			end
			hum.PlatformStand = true
			local move = Vector3.new()
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				move += cam.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				move -= cam.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				move += cam.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				move -= cam.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				move += Vector3.yAxis
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				move -= Vector3.yAxis
			end
			if move.Magnitude > 0 then
				root.CFrame = root.CFrame + move.Unit * cfg.player.flySpeed * dt
			end
		end)
	end

	local function isBindPressed(bind)
		if bind:sub(1, 11) == "MouseButton" then
			local mb = Enum.UserInputType[bind]
			return mb ~= nil and UserInputService:IsMouseButtonPressed(mb)
		end
		local key = Enum.KeyCode[bind]
		return key ~= nil and UserInputService:IsKeyDown(key)
	end

	local function isSilentActive()
		if isMobile then
			return true
		end
		return isBindPressed(cfg.silent.key)
	end

	local function isVisible(camera, part, char)
		local origin = camera.CFrame.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = { char }
		if player.Character then
			table.insert(filter, player.Character)
		end
		params.FilterDescendantsInstances = filter
		local result = workspace:Raycast(origin, part.Position - origin, params)
		return result == nil
	end

	local function resolveHitboxPart(char, hitbox)
		if hitbox == "Head" then
			return char:FindFirstChild("Head")
		end
		if hitbox == "Torso" or hitbox == "UpperTorso" or hitbox == "HumanoidRootPart" then
			return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
		end
		if hitbox == "Legs" then
			return char:FindFirstChild("LeftUpperLeg")
				or char:FindFirstChild("LeftLowerLeg")
				or char:FindFirstChild("Left Leg")
				or char:FindFirstChild("RightUpperLeg")
				or char:FindFirstChild("RightLowerLeg")
				or char:FindFirstChild("Right Leg")
		end
		return char:FindFirstChild(hitbox or "Head") or char:FindFirstChild("Head")
	end

	local function findTarget(camera, opts)
		local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
		local bestPart, bestScore = nil, math.huge
		local priority = opts.priority or "fov"
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local sameTeam = plr.Team ~= nil and plr.Team == player.Team
					if not (opts.teamCheck and sameTeam) then
						local part = resolveHitboxPart(char, opts.part)
						if part then
							local dist = (part.Position - camera.CFrame.Position).Magnitude
							if dist <= opts.distance then
								local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
								if onScreen and screenPos.Z > 0 then
									local dx = screenPos.X - center.X
									local dy = screenPos.Y - center.Y
									local d = math.sqrt(dx * dx + dy * dy)
									if d <= opts.fov and (not opts.wallCheck or isVisible(camera, part, char)) then
										local score
										if priority == "health" then
											score = hum.Health * 1000 + d
										elseif priority == "distance" then
											score = dist
										else
											score = d
										end
										if score < bestScore then
											bestPart = part
											bestScore = score
										end
									end
								end
							end
						end
					end
				end
			end
		end
		return bestPart
	end

	local function destroyESP(plr)
		local data = espTracked[plr]
		if data then
			if data.highlight then
				data.highlight:Destroy()
			end
			if data.billboard then
				data.billboard:Destroy()
			end
			if data.tracer then
				data.tracer:Destroy()
			end
			if data.box then
				data.box:Destroy()
			end
			espTracked[plr] = nil
		end
	end

	local function clearESP()
		local list = {}
		for plr in pairs(espTracked) do
			table.insert(list, plr)
		end
		for _, plr in ipairs(list) do
			destroyESP(plr)
		end
	end

	local function buildESP(plr)
		local char = plr.Character
		local head = char and char:FindFirstChild("Head")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not head or not hum then
			return
		end

		local highlight = Instance.new("Highlight")
		highlight.Name = "DefusalESP"
		highlight.FillColor = cfg.esp.color
		highlight.FillTransparency = 0.65
		highlight.OutlineColor = cfg.esp.color
		highlight.OutlineSize = 2
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = false
		highlight.Parent = char

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "DefusalESPTag"
		billboard.Adornee = head
		billboard.Size = UDim2.fromOffset(160, 40)
		billboard.StudsOffset = Vector3.new(0, 2.2, 0)
		billboard.AlwaysOnTop = true
		billboard.LightInfluence = 0
		billboard.MaxDistance = 1000
		billboard.Enabled = false
		billboard.Parent = head

		local nameLabel = Instance.new("TextLabel")
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0, 18)
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 13
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.TextStrokeTransparency = 0.2
		nameLabel.Text = plr.Name
		nameLabel.Parent = billboard

		local barBg = Instance.new("Frame")
		barBg.Size = UDim2.fromOffset(120, 6)
		barBg.AnchorPoint = Vector2.new(0.5, 0)
		barBg.Position = UDim2.new(0.5, 0, 0, 22)
		barBg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
		barBg.BorderSizePixel = 0
		barBg.Parent = billboard
		addCorner(barBg, UDim.new(1, 0))

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.new(1, 0, 1, 0)
		barFill.BackgroundColor3 = Color3.fromRGB(80, 220, 120)
		barFill.BorderSizePixel = 0
		barFill.Parent = barBg
		addCorner(barFill, UDim.new(1, 0))

		local tracer = Instance.new("Frame")
		tracer.Name = "DefusalTracer"
		tracer.Parent = screenGui
		tracer.AnchorPoint = Vector2.new(0.5, 0.5)
		tracer.BackgroundColor3 = cfg.esp.tracerColor
		tracer.BorderSizePixel = 0
		tracer.Visible = false
		tracer.ZIndex = 4

		local box = Instance.new("Frame")
		box.Name = "DefusalBox"
		box.Parent = screenGui
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.Visible = false
		box.ZIndex = 5

		local boxStroke = Instance.new("UIStroke")
		boxStroke.Color = cfg.esp.color
		boxStroke.Thickness = 1.6
		boxStroke.Transparency = 0
		boxStroke.Parent = box

		espTracked[plr] = {
			char = char,
			hum = hum,
			head = head,
			highlight = highlight,
			billboard = billboard,
			nameLabel = nameLabel,
			barBg = barBg,
			barFill = barFill,
			tracer = tracer,
			box = box,
			boxStroke = boxStroke,
		}
	end

	local function updateESP()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local camPos = camera.CFrame.Position
		local viewport = camera.ViewportSize
		local origin = Vector2.new(viewport.X / 2, viewport.Y)
		for _, plr in ipairs(Players:GetPlayers()) do
			local blocked = plr == player or (cfg.esp.teamCheck and plr.Team ~= nil and plr.Team == player.Team)
			if blocked then
				destroyESP(plr)
			else
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local data = espTracked[plr]
				if data and (data.char ~= char or not data.char.Parent) then
					destroyESP(plr)
					data = nil
				end
				if char and hum and hum.Health > 0 then
					if not data then
						buildESP(plr)
						data = espTracked[plr]
					end
					if data then
						local dist = (data.head.Position - camPos).Magnitude
						local visible = dist <= cfg.esp.distance
						data.highlight.Enabled = visible
						data.billboard.Enabled = visible
						if visible then
							data.highlight.OutlineColor = cfg.esp.color
							if cfg.esp.chams then
								data.highlight.FillColor = cfg.esp.chamsColor
								data.highlight.FillTransparency = 1 - math.clamp(cfg.esp.chamsOpacity, 0, 100) / 100
							else
								data.highlight.FillColor = cfg.esp.color
								data.highlight.FillTransparency = 0.65
							end
							data.billboard.MaxDistance = cfg.esp.distance
							local parts = {}
							if cfg.esp.showName then
								table.insert(parts, plr.Name)
							end
							if cfg.esp.showDistance then
								table.insert(parts, "[" .. math.floor(dist) .. "]")
							end
							data.nameLabel.Text = table.concat(parts, " ")
							data.nameLabel.Visible = #parts > 0
							data.barBg.Visible = cfg.esp.showHealth
							local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
							data.barFill.Size = UDim2.new(ratio, 0, 1, 0)
							data.barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(80, 220, 120), ratio)
							if cfg.esp.showTracers then
								local screenPos, onScreen = camera:WorldToViewportPoint(data.head.Position)
								if onScreen and screenPos.Z > 0 then
									local target = Vector2.new(screenPos.X, screenPos.Y)
									local delta = target - origin
									local length = delta.Magnitude
									data.tracer.Visible = length > 1
									data.tracer.Position = UDim2.fromOffset((origin.X + target.X) / 2, (origin.Y + target.Y) / 2)
									data.tracer.Size = UDim2.fromOffset(length, cfg.esp.tracerThickness)
									data.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
									data.tracer.BackgroundColor3 = cfg.esp.tracerColor
								else
									data.tracer.Visible = false
								end
							else
								data.tracer.Visible = false
							end
							local headSize = data.head.Size
							local headHalf = (typeof(headSize) == "Vector3" and headSize.Y or 1.2) * 0.5 + 0.5
							local topPos = data.head.Position + Vector3.new(0, headHalf, 0)
							local bottomPos = data.head.Position - Vector3.new(0, 2.3, 0)
							local okBox, modelCF, modelSize = pcall(function()
								local cf, size = data.char:GetBoundingBox()
								return cf, size
							end)
							if okBox and modelCF and modelSize then
								topPos = modelCF.Position + Vector3.new(0, modelSize.Y / 2, 0)
								bottomPos = modelCF.Position - Vector3.new(0, modelSize.Y / 2, 0)
							end
							local topScreen, topOn = camera:WorldToViewportPoint(topPos)
							local botScreen, botOn = camera:WorldToViewportPoint(bottomPos)
							if topOn and botOn and topScreen.Z > 0 and botScreen.Z > 0 then
								local boxHeight = math.abs(botScreen.Y - topScreen.Y)
								if boxHeight > 4 then
									local boxWidth = math.max(boxHeight * 0.5, 6)
									local centerX = (topScreen.X + botScreen.X) / 2
									local topY = math.min(topScreen.Y, botScreen.Y)
									data.box.Visible = true
									data.box.Position = UDim2.fromOffset(centerX - boxWidth / 2, topY)
									data.box.Size = UDim2.fromOffset(boxWidth, boxHeight)
									data.boxStroke.Color = cfg.esp.color
								else
									data.box.Visible = false
								end
							else
								data.box.Visible = false
							end
						else
							data.tracer.Visible = false
							data.box.Visible = false
						end
					end
				else
					destroyESP(plr)
				end
			end
		end
	end

	local function getWeaponsFolder()
		local okRs, rs = pcall(function()
			if type(game.FindFirstChild) == "function" then
				return game:FindFirstChild("ReplicatedStorage")
			end
			return game:GetService("ReplicatedStorage")
		end)
		if not okRs or not rs then
			return nil
		end
		local okFolder, folder = pcall(function()
			return rs:FindFirstChild("Weapons")
		end)
		if not okFolder then
			return nil
		end
		return folder
	end

	local function restoreWeaponMods()
		for obj, attrs in pairs(weaponOriginal) do
			if obj.Parent then
				for attr, value in pairs(attrs) do
					pcall(function()
						obj:SetAttribute(attr, value)
					end)
				end
			end
		end
		table.clear(weaponOriginal)
	end

	local function applyWeaponMods()
		local folder = getWeaponsFolder()
		local noRecoil = cfg.aim.noRecoil
		local noSpread = cfg.aim.noSpread or silentTarget ~= nil
		if not folder or (not noRecoil and not noSpread) then
			if next(weaponOriginal) ~= nil then
				restoreWeaponMods()
			end
			return
		end
		for _, weapon in ipairs(folder:GetChildren()) do
			for _, attr in ipairs(WEAPON_ZERO_ATTRS) do
				local okGet, value = pcall(function()
					return weapon:GetAttribute(attr)
				end)
				if okGet and type(value) == "number" then
					local isRecoil = attr == "RecoilX" or attr == "RecoilY"
					local shouldZero = (isRecoil and noRecoil) or ((not isRecoil) and noSpread)
					local store = weaponOriginal[weapon]
					if shouldZero then
						if not store then
							store = {}
							weaponOriginal[weapon] = store
						end
						if store[attr] == nil then
							store[attr] = value
						end
						if value ~= 0 then
							pcall(function()
								weapon:SetAttribute(attr, 0)
							end)
						end
					elseif store and store[attr] ~= nil then
						pcall(function()
							weapon:SetAttribute(attr, store[attr])
						end)
						store[attr] = nil
					end
				end
			end
		end
	end

	local function recordOriginal(obj)
		if not skinOriginals[obj] then
			skinOriginals[obj] = { color = obj.Color, material = obj.Material }
		end
	end

	local function restoreSkinObject(obj)
		local data = skinOriginals[obj]
		if not data then
			return
		end
		skinOriginals[obj] = nil
		if obj.Parent then
			pcall(function()
				obj.Color = data.color
				obj.Material = data.material
			end)
		end
	end

	local function restoreAllSkins()
		local list = {}
		for obj in pairs(skinOriginals) do
			table.insert(list, obj)
		end
		for _, obj in ipairs(list) do
			restoreSkinObject(obj)
		end
	end

	local function presetAt(list, idx)
		local p = list[idx]
		if p and (p.color ~= nil or p.material ~= nil) then
			return p
		end
		return nil
	end

	local function applySkinToModel(model, preset)
		if not model then
			return
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				recordOriginal(d)
				if preset then
					if preset.color then
						d.Color = preset.color
					end
					if preset.material then
						d.Material = preset.material
					end
				end
			end
		end
	end

	local function applyAllSkins()
		restoreAllSkins()
		if not cfg.skin.enabled then
			return
		end
		local wPreset = presetAt(WEAPON_SKINS, cfg.skin.weaponSkin)
		local cPreset = presetAt(CHARACTER_SKINS, cfg.skin.characterSkin)
		local char = player.Character
		if char and cPreset then
			applySkinToModel(char, cPreset)
		end
		if wPreset then
			if char then
				for _, t in ipairs(char:GetChildren()) do
					if t:IsA("Tool") then
						applySkinToModel(t, wPreset)
					end
				end
			end
			local pack = player:FindFirstChildOfClass("Backpack")
			if pack then
				for _, t in ipairs(pack:GetChildren()) do
					if t:IsA("Tool") then
						applySkinToModel(t, wPreset)
					end
				end
			end
		end
	end

	local hooksInstalled = false
	local rawMt, oldIndex, oldNamecall

	local function installHooks()
		if hooksInstalled then
			return
		end
		if type(hookmetamethod) ~= "function" or type(getrawmetatable) ~= "function" then
			return
		end
		local wrap = type(newcclosure) == "function" and newcclosure or function(f)
			return f
		end
		local caller = type(checkcaller) == "function" and checkcaller or function()
			return false
		end
		local ok = pcall(function()
			rawMt = getrawmetatable(game)
			if type(setreadonly) == "function" then
				setreadonly(rawMt, false)
			end
			oldIndex = rawMt.__index
			rawMt.__index = wrap(function(self, key)
				if silentTarget and self == mouse and not caller() then
					if key == "Hit" then
						return CFrame.new(silentTarget.Position)
					elseif key == "Target" then
						return silentTarget
					elseif key == "UnitRay" then
						local origin = workspace.CurrentCamera.CFrame.Position
						return Ray.new(origin, (silentTarget.Position - origin).Unit)
					elseif key == "X" or key == "Y" then
						local camera = workspace.CurrentCamera
						if camera then
							local screenPos, onScreen = camera:WorldToViewportPoint(silentTarget.Position)
							if onScreen and screenPos.Z > 0 then
								if key == "X" then
									return screenPos.X
								end
								return screenPos.Y
							end
						end
					end
				end
				return oldIndex(self, key)
			end)
			oldNamecall = rawMt.__namecall
			rawMt.__namecall = wrap(function(self, ...)
				if self == workspace and not caller() and type(getnamecallmethod) == "function" then
					local method = getnamecallmethod()
					if method == "Raycast" then
						local args = table.pack(...)
						if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
							local origin = args[1]
							local dir = args[2]
							if silentTarget then
								local d = silentTarget.Position - origin
								if d.Magnitude > 0 then
									args[2] = d.Unit * dir.Magnitude
									return oldNamecall(self, table.unpack(args, 1, args.n))
								end
							elseif cfg.aim.noSpread and dir.Magnitude > 0 then
								local camera = workspace.CurrentCamera
								if camera then
									local look = camera.CFrame.LookVector
									if dir.Unit:Dot(look) > 0.9 and (origin - camera.CFrame.Position).Magnitude < 12 then
										args[2] = look * dir.Magnitude
										return oldNamecall(self, table.unpack(args, 1, args.n))
									end
								end
							end
						end
					elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
						local args = table.pack(...)
						if typeof(args[1]) == "Ray" then
							local ray = args[1]
							if silentTarget then
								local d = silentTarget.Position - ray.Origin
								if d.Magnitude > 0 then
									args[1] = Ray.new(ray.Origin, d.Unit * ray.Direction.Magnitude)
									return oldNamecall(self, table.unpack(args, 1, args.n))
								end
							elseif cfg.aim.noSpread and ray.Direction.Magnitude > 0 then
								local camera = workspace.CurrentCamera
								if camera then
									local look = camera.CFrame.LookVector
									if ray.Direction.Unit:Dot(look) > 0.9 and (ray.Origin - camera.CFrame.Position).Magnitude < 12 then
										args[1] = Ray.new(ray.Origin, look * ray.Direction.Magnitude)
										return oldNamecall(self, table.unpack(args, 1, args.n))
									end
								end
							end
						end
					end
				end
				return oldNamecall(self, ...)
			end)
			if type(setreadonly) == "function" then
				setreadonly(rawMt, true)
			end
		end)
		if ok then
			hooksInstalled = true
		end
	end

	local function uninstallHooks()
		if not hooksInstalled or not rawMt then
			return
		end
		pcall(function()
			if type(setreadonly) == "function" then
				setreadonly(rawMt, false)
			end
			rawMt.__index = oldIndex
			rawMt.__namecall = oldNamecall
			if type(setreadonly) == "function" then
				setreadonly(rawMt, true)
			end
		end)
		hooksInstalled = false
	end

	installHooks()

	local settingsRoot = Instance.new("Frame")
	settingsRoot.Name = "DefusalSettings"
	settingsRoot.Parent = container
	settingsRoot.Size = UDim2.new(1, 0, 1, 0)
	settingsRoot.BackgroundTransparency = 1
	settingsRoot.ZIndex = 7

	local tabBar = Instance.new("Frame")
	tabBar.Parent = settingsRoot
	tabBar.Size = UDim2.new(1, -24, 0, 40)
	tabBar.Position = UDim2.fromOffset(12, 0)
	tabBar.BackgroundTransparency = 1
	tabBar.ZIndex = 8

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Parent = tabBar
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 5)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	local function makeScroll(parent)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Parent = parent
		scroll.Size = UDim2.new(1, 0, 1, 0)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.CanvasSize = UDim2.new()
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageColor3 = COLORS.accent
		scroll.ZIndex = 8
		local layout = Instance.new("UIListLayout")
		layout.Parent = scroll
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		return scroll
	end

	local function makeSection()
		local scroll = makeScroll(settingsRoot)
		scroll.Position = UDim2.fromOffset(12, 46)
		scroll.Size = UDim2.new(1, -24, 1, -58)
		scroll.Visible = false
		return scroll
	end

	local espPage = Instance.new("Frame")
	espPage.Name = "ESPSection"
	espPage.Parent = settingsRoot
	espPage.Position = UDim2.fromOffset(12, 46)
	espPage.Size = UDim2.new(1, -24, 1, -58)
	espPage.BackgroundTransparency = 1
	espPage.Visible = false
	espPage.ZIndex = 8

	local preview = Instance.new("Frame")
	preview.Name = "Preview"
	preview.Parent = espPage
	preview.Size = UDim2.new(0, 150, 1, 0)
	preview.Position = UDim2.fromOffset(0, 0)
	preview.BackgroundColor3 = COLORS.sidebar
	preview.BorderSizePixel = 0
	preview.ClipsDescendants = true
	preview.ZIndex = 8
	addCorner(preview, UDim.new(0, 12))
	addStroke(preview, COLORS.stroke, 1, 0.4)
	addGradient(preview, Color3.fromRGB(30, 33, 56), Color3.fromRGB(15, 16, 26), 90)

	local previewCham = Instance.new("Frame")
	previewCham.Name = "Cham"
	previewCham.Parent = preview
	previewCham.AnchorPoint = Vector2.new(0.5, 0.5)
	previewCham.Position = UDim2.new(0.5, 0, 0.5, 0)
	previewCham.Size = UDim2.new(1, -24, 0, 220)
	previewCham.BackgroundColor3 = cfg.esp.chamsColor
	previewCham.BackgroundTransparency = 0.25
	previewCham.BorderSizePixel = 0
	previewCham.Visible = false
	previewCham.ZIndex = 2
	addCorner(previewCham, UDim.new(0, 8))

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "CharacterView"
	viewport.Parent = preview
	viewport.Size = UDim2.new(1, 0, 1, 0)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(190, 190, 200)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(-0.4, -1, -0.6)
	viewport.ZIndex = 3

	local previewCam = Instance.new("Camera")
	previewCam.Parent = viewport
	viewport.CurrentCamera = previewCam

	local previewModel = nil

	local function refreshPreview()
		if previewModel then
			previewModel:Destroy()
			previewModel = nil
		end
		local char = player.Character
		local model = nil
		if char then
			local ok, cloned = pcall(function()
				return char:Clone()
			end)
			if ok then
				model = cloned
			end
		end
		if not model then
			local ok, appearance = pcall(function()
				return Players:GetCharacterAppearanceAsync(player.UserId)
			end)
			if ok then
				model = appearance
			end
		end
		if not model then
			return
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
			elseif d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		model.Parent = viewport
		previewModel = model
		pcall(function()
			model:PivotTo(CFrame.new(0, 0, 0))
		end)
		previewCam.CFrame = CFrame.lookAt(Vector3.new(1.5, 0.7, -6), Vector3.new(0, 0.1, 0))
	end

	task.spawn(refreshPreview)

	local previewBox = Instance.new("Frame")
	previewBox.Name = "Box"
	previewBox.Parent = preview
	previewBox.AnchorPoint = Vector2.new(0.5, 0.5)
	previewBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	previewBox.Size = UDim2.new(1, -24, 0, 220)
	previewBox.BackgroundTransparency = 1
	previewBox.BorderSizePixel = 0
	previewBox.ZIndex = 4
	addCorner(previewBox, UDim.new(0, 6))

	local previewBoxStroke = Instance.new("UIStroke")
	previewBoxStroke.Color = cfg.esp.color
	previewBoxStroke.Thickness = 2
	previewBoxStroke.Parent = previewBox

	local previewName = Instance.new("TextLabel")
	previewName.Parent = previewBox
	previewName.AnchorPoint = Vector2.new(0.5, 0)
	previewName.Position = UDim2.new(0.5, 0, 0, -22)
	previewName.Size = UDim2.new(1, 0, 0, 18)
	previewName.BackgroundTransparency = 1
	previewName.Font = Enum.Font.GothamBold
	previewName.TextSize = 12
	previewName.TextColor3 = Color3.fromRGB(255, 255, 255)
	previewName.TextStrokeTransparency = 0.2
	previewName.TextTruncate = Enum.TextTruncate.AtEnd
	previewName.Text = player.DisplayName
	previewName.ZIndex = 5

	local previewBarBg = Instance.new("Frame")
	previewBarBg.Parent = previewBox
	previewBarBg.AnchorPoint = Vector2.new(0.5, 0)
	previewBarBg.Position = UDim2.new(0.5, 0, 1, 6)
	previewBarBg.Size = UDim2.fromOffset(110, 6)
	previewBarBg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	previewBarBg.BorderSizePixel = 0
	previewBarBg.ZIndex = 5
	addCorner(previewBarBg, UDim.new(1, 0))

	local previewBarFill = Instance.new("Frame")
	previewBarFill.Parent = previewBarBg
	previewBarFill.Size = UDim2.new(0.8, 0, 1, 0)
	previewBarFill.BackgroundColor3 = Color3.fromRGB(80, 220, 120)
	previewBarFill.BorderSizePixel = 0
	previewBarFill.ZIndex = 6
	addCorner(previewBarFill, UDim.new(1, 0))

	local previewTracer = Instance.new("Frame")
	previewTracer.Parent = preview
	previewTracer.AnchorPoint = Vector2.new(0.5, 0.5)
	previewTracer.Position = UDim2.new(0.5, 0, 0.5, 30)
	previewTracer.Size = UDim2.fromOffset(264, 2)
	previewTracer.Rotation = -90
	previewTracer.BackgroundColor3 = cfg.esp.tracerColor
	previewTracer.BorderSizePixel = 0
	previewTracer.Visible = false
	previewTracer.ZIndex = 6

	local function updatePreview()
		previewCham.Visible = cfg.esp.chams
		previewCham.BackgroundColor3 = cfg.esp.chamsColor
		previewCham.BackgroundTransparency = 1 - math.clamp(cfg.esp.chamsOpacity, 0, 100) / 100
		previewBoxStroke.Color = cfg.esp.color
		previewName.Visible = cfg.esp.showName
		previewName.Text = player.DisplayName .. (cfg.esp.showDistance and "  [25]" or "")
		previewBarBg.Visible = cfg.esp.showHealth
		previewTracer.Visible = cfg.esp.showTracers
		previewTracer.BackgroundColor3 = cfg.esp.tracerColor
		previewTracer.Size = UDim2.fromOffset(264, cfg.esp.tracerThickness)
	end

	local espScroll = makeScroll(espPage)
	espScroll.Position = UDim2.fromOffset(158, 0)
	espScroll.Size = UDim2.new(1, -158, 1, 0)

	local sections = {
		aim = makeSection(),
		silent = makeSection(),
		esp = espPage,
		pers = makeSection(),
		skin = makeSection(),
		config = makeSection(),
	}
	local tabButtons = {}

	local function selectTab(name)
		for key, section in pairs(sections) do
			section.Visible = key == name
		end
		for key, btn in pairs(tabButtons) do
			btn.BackgroundColor3 = key == name and COLORS.accent or COLORS.panel
			btn.TextColor3 = key == name and COLORS.text or COLORS.muted
		end
	end

	local function makeTab(name, text)
		local btn = Instance.new("TextButton")
		btn.Parent = tabBar
		btn.Size = UDim2.fromOffset(66, 30)
		btn.BackgroundColor3 = COLORS.panel
		btn.BorderSizePixel = 0
		btn.Text = text
		btn.TextColor3 = COLORS.text
		btn.TextSize = 12
		btn.Font = Enum.Font.GothamMedium
		btn.AutoButtonColor = false
		btn.TextColor3 = COLORS.muted
		btn.ZIndex = 9
		addCorner(btn, UDim.new(0, 9))
		addStroke(btn, COLORS.strokeSoft, 1, 0.35)
		btn.MouseEnter:Connect(function()
			if btn.BackgroundColor3 ~= COLORS.accent then
				TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.hover, TextColor3 = COLORS.text }):Play()
			end
		end)
		btn.MouseLeave:Connect(function()
			if btn.BackgroundColor3 ~= COLORS.accent then
				TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel, TextColor3 = COLORS.muted }):Play()
			end
		end)
		btn.MouseButton1Click:Connect(function()
			selectTab(name)
		end)
		tabButtons[name] = btn
		return btn
	end

	makeTab("aim", "Aim")
	makeTab("silent", "Silent")
	makeTab("esp", "ESP")
	makeTab("pers", "Игрок")
	makeTab("skin", "Скины")
	makeTab("config", "Конфиг")

	local PART_OPTIONS = {
		{ label = "Голова", value = "Head" },
		{ label = "Торс", value = "Torso" },
		{ label = "Ноги", value = "Legs" },
	}

	local PRIORITY_OPTIONS = {
		{ label = "По FOV", value = "fov" },
		{ label = "По дистанции", value = "distance" },
		{ label = "По здоровью", value = "health" },
	}

	ui.aimEnabled = reg(createToggle(sections.aim, "Включить аимбот", cfg.aim.enabled, function(v)
		cfg.aim.enabled = v
	end))
	ui.aimKey = reg(createKeybind(sections.aim, "Клавиша аима", cfg.aim.key, function(v)
		cfg.aim.key = v
	end))
	ui.aimFov = reg(createSlider(sections.aim, "Радиус FOV", 20, 500, cfg.aim.fov, function(v)
		cfg.aim.fov = v
	end))
	ui.aimSmooth = reg(createSlider(sections.aim, "Плавность", 1, 20, cfg.aim.smooth, function(v)
		cfg.aim.smooth = v
	end))
	ui.aimDistance = reg(createSlider(sections.aim, "Дистанция", 50, 1000, cfg.aim.distance, function(v)
		cfg.aim.distance = v
	end))
	ui.aimTeam = reg(createToggle(sections.aim, "Team check", cfg.aim.teamCheck, function(v)
		cfg.aim.teamCheck = v
	end))
	ui.aimWall = reg(createToggle(sections.aim, "Wall check", cfg.aim.wallCheck, function(v)
		cfg.aim.wallCheck = v
	end))
	ui.aimPart = reg(createCycle(sections.aim, "Хитбокс", PART_OPTIONS, 1, function(v)
		cfg.aim.part = v
	end))
	ui.aimPriority = reg(createCycle(sections.aim, "Приоритет цели", PRIORITY_OPTIONS, 1, function(v)
		cfg.aim.priority = v
	end))
	ui.aimShowFov = reg(createToggle(sections.aim, "Показывать FOV", cfg.aim.showFov, function(v)
		cfg.aim.showFov = v
	end))
	ui.aimFovColor = reg(createCycle(sections.aim, "Цвет FOV", COLOR_OPTIONS, 1, function(v)
		cfg.aim.fovColor = v
	end))
	ui.aimFovThickness = reg(createSlider(sections.aim, "Толщина FOV", 1, 8, cfg.aim.fovThickness, function(v)
		cfg.aim.fovThickness = v
	end))
	ui.aimFovTransparency = reg(createSlider(sections.aim, "Прозрачность FOV", 0, 100, cfg.aim.fovTransparency, function(v)
		cfg.aim.fovTransparency = v
	end))
	ui.aimNoRecoil = reg(createToggle(sections.aim, "Без отдачи", cfg.aim.noRecoil, function(v)
		cfg.aim.noRecoil = v
	end))
	ui.aimNoSpread = reg(createToggle(sections.aim, "Без разброса", cfg.aim.noSpread, function(v)
		cfg.aim.noSpread = v
	end))

	ui.silentEnabled = reg(createToggle(sections.silent, "Включить Silent Aim", cfg.silent.enabled, function(v)
		cfg.silent.enabled = v
	end))
	ui.silentKey = reg(createKeybind(sections.silent, "Клавиша Silent", cfg.silent.key, function(v)
		cfg.silent.key = v
	end))
	ui.silentFov = reg(createSlider(sections.silent, "Радиус FOV", 20, 500, cfg.silent.fov, function(v)
		cfg.silent.fov = v
	end))
	ui.silentDistance = reg(createSlider(sections.silent, "Дистанция", 50, 1000, cfg.silent.distance, function(v)
		cfg.silent.distance = v
	end))
	ui.silentTeam = reg(createToggle(sections.silent, "Team check", cfg.silent.teamCheck, function(v)
		cfg.silent.teamCheck = v
	end))
	ui.silentWall = reg(createToggle(sections.silent, "Wall check", cfg.silent.wallCheck, function(v)
		cfg.silent.wallCheck = v
	end))
	ui.silentPart = reg(createCycle(sections.silent, "Хитбокс", PART_OPTIONS, 1, function(v)
		cfg.silent.part = v
	end))
	ui.silentPriority = reg(createCycle(sections.silent, "Приоритет цели", PRIORITY_OPTIONS, 1, function(v)
		cfg.silent.priority = v
	end))
	ui.silentShowFov = reg(createToggle(sections.silent, "Показывать FOV", cfg.silent.showFov, function(v)
		cfg.silent.showFov = v
	end))
	ui.silentFovColor = reg(createCycle(sections.silent, "Цвет FOV", COLOR_OPTIONS, 7, function(v)
		cfg.silent.fovColor = v
	end))
	ui.silentFovThickness = reg(createSlider(sections.silent, "Толщина FOV", 1, 8, cfg.silent.fovThickness, function(v)
		cfg.silent.fovThickness = v
	end))
	ui.silentFovTransparency = reg(createSlider(sections.silent, "Прозрачность FOV", 0, 100, cfg.silent.fovTransparency, function(v)
		cfg.silent.fovTransparency = v
	end))

	ui.espEnabled = reg(createToggle(espScroll, "Включить ESP", cfg.esp.enabled, function(v)
		cfg.esp.enabled = v
		if not v then
			clearESP()
		end
	end))
	ui.espTeam = reg(createToggle(espScroll, "Team check", cfg.esp.teamCheck, function(v)
		cfg.esp.teamCheck = v
	end))
	ui.espName = reg(createToggle(espScroll, "Имя", cfg.esp.showName, function(v)
		cfg.esp.showName = v
	end))
	ui.espShowDistance = reg(createToggle(espScroll, "Дистанция", cfg.esp.showDistance, function(v)
		cfg.esp.showDistance = v
	end))
	ui.espHealth = reg(createToggle(espScroll, "Здоровье", cfg.esp.showHealth, function(v)
		cfg.esp.showHealth = v
	end))
	ui.espDistance = reg(createSlider(espScroll, "Макс. дистанция", 50, 2000, cfg.esp.distance, function(v)
		cfg.esp.distance = v
	end))
	ui.espColor = reg(createCycle(espScroll, "Цвет", COLOR_OPTIONS, 2, function(v)
		cfg.esp.color = v
	end))
	ui.espTracers = reg(createToggle(espScroll, "Tracers", cfg.esp.showTracers, function(v)
		cfg.esp.showTracers = v
	end))
	ui.espTracerColor = reg(createCycle(espScroll, "Цвет линий", COLOR_OPTIONS, 1, function(v)
		cfg.esp.tracerColor = v
	end))
	ui.espTracerThickness = reg(createSlider(espScroll, "Толщина линий", 1, 6, cfg.esp.tracerThickness, function(v)
		cfg.esp.tracerThickness = v
	end))
	ui.espChams = reg(createToggle(espScroll, "Chams", cfg.esp.chams, function(v)
		cfg.esp.chams = v
	end))
	ui.espChamsColor = reg(createCycle(espScroll, "Цвет Chams", COLOR_OPTIONS, 2, function(v)
		cfg.esp.chamsColor = v
	end))
	ui.espChamsOpacity = reg(createSlider(espScroll, "Плотность Chams", 0, 100, cfg.esp.chamsOpacity, function(v)
		cfg.esp.chamsOpacity = v
	end))

	ui.persSpeed = reg(createSlider(sections.pers, "Скорость ходьбы", 16, 200, cfg.player.speed, function(v)
		cfg.player.speed = v
		applySpeed()
	end))
	ui.persJump = reg(createSlider(sections.pers, "Сила прыжка", 50, 300, cfg.player.jump, function(v)
		cfg.player.jump = v
		applyJump()
	end))
	ui.persInfJump = reg(createToggle(sections.pers, "Бесконечный прыжок", cfg.player.infJump, function(v)
		cfg.player.infJump = v
	end))
	ui.persFly = reg(createToggle(sections.pers, "Полёт", cfg.player.fly, function(v)
		cfg.player.fly = v
		if v then
			startFly()
		else
			stopFly()
		end
	end))
	ui.persFlySpeed = reg(createSlider(sections.pers, "Скорость полёта", 20, 200, cfg.player.flySpeed, function(v)
		cfg.player.flySpeed = v
	end))

	local function optionsFrom(list)
		local out = {}
		for i, item in ipairs(list) do
			table.insert(out, { label = item.label, value = i })
		end
		return out
	end

	local WEAPON_OPTIONS = optionsFrom(WEAPON_SKINS)
	local CHARACTER_OPTIONS = optionsFrom(CHARACTER_SKINS)

	ui.skinEnabled = reg(createToggle(sections.skin, "Включить скинченджер", cfg.skin.enabled, function(v)
		cfg.skin.enabled = v
		applyAllSkins()
	end))
	ui.skinWeapon = reg(createCycle(sections.skin, "Скин оружия", WEAPON_OPTIONS, cfg.skin.weaponSkin, function(v)
		cfg.skin.weaponSkin = v
		applyAllSkins()
	end))
	ui.skinCharacter = reg(createCycle(sections.skin, "Скин персонажа", CHARACTER_OPTIONS, cfg.skin.characterSkin, function(v)
		cfg.skin.characterSkin = v
		applyAllSkins()
	end))

	local configNameBox = reg(createTextBox(sections.config, "Название конфига", "default"))

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Parent = sections.config
	statusLabel.Size = UDim2.new(1, 0, 0, 20)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = ""
	statusLabel.TextColor3 = COLORS.muted
	statusLabel.TextSize = 13
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left

	local listLabel = Instance.new("TextLabel")
	listLabel.Parent = sections.config
	listLabel.Size = UDim2.new(1, 0, 0, 36)
	listLabel.BackgroundTransparency = 1
	listLabel.Text = "Сохранённые конфиги: —"
	listLabel.TextColor3 = COLORS.muted
	listLabel.TextSize = 12
	listLabel.Font = Enum.Font.GothamMedium
	listLabel.TextXAlignment = Enum.TextXAlignment.Left
	listLabel.TextWrapped = true

	local function refreshUI()
		ui.aimEnabled.Set(cfg.aim.enabled)
		ui.aimKey.Set(cfg.aim.key)
		ui.aimFov.Set(cfg.aim.fov)
		ui.aimSmooth.Set(cfg.aim.smooth)
		ui.aimDistance.Set(cfg.aim.distance)
		ui.aimTeam.Set(cfg.aim.teamCheck)
		ui.aimWall.Set(cfg.aim.wallCheck)
		ui.aimPart.SetByValue(cfg.aim.part)
		ui.aimPriority.SetByValue(cfg.aim.priority)
		ui.aimShowFov.Set(cfg.aim.showFov)
		ui.aimFovColor.SetByValue(cfg.aim.fovColor)
		ui.aimFovThickness.Set(cfg.aim.fovThickness)
		ui.aimFovTransparency.Set(cfg.aim.fovTransparency)
		ui.aimNoRecoil.Set(cfg.aim.noRecoil)
		ui.aimNoSpread.Set(cfg.aim.noSpread)
		ui.silentEnabled.Set(cfg.silent.enabled)
		ui.silentKey.Set(cfg.silent.key)
		ui.silentFov.Set(cfg.silent.fov)
		ui.silentDistance.Set(cfg.silent.distance)
		ui.silentTeam.Set(cfg.silent.teamCheck)
		ui.silentWall.Set(cfg.silent.wallCheck)
		ui.silentPart.SetByValue(cfg.silent.part)
		ui.silentPriority.SetByValue(cfg.silent.priority)
		ui.silentShowFov.Set(cfg.silent.showFov)
		ui.silentFovColor.SetByValue(cfg.silent.fovColor)
		ui.silentFovThickness.Set(cfg.silent.fovThickness)
		ui.silentFovTransparency.Set(cfg.silent.fovTransparency)
		ui.espEnabled.Set(cfg.esp.enabled)
		ui.espTeam.Set(cfg.esp.teamCheck)
		ui.espName.Set(cfg.esp.showName)
		ui.espShowDistance.Set(cfg.esp.showDistance)
		ui.espHealth.Set(cfg.esp.showHealth)
		ui.espDistance.Set(cfg.esp.distance)
		ui.espColor.SetByValue(cfg.esp.color)
		ui.espTracers.Set(cfg.esp.showTracers)
		ui.espTracerColor.SetByValue(cfg.esp.tracerColor)
		ui.espTracerThickness.Set(cfg.esp.tracerThickness)
		ui.espChams.Set(cfg.esp.chams)
		ui.espChamsColor.SetByValue(cfg.esp.chamsColor)
		ui.espChamsOpacity.Set(cfg.esp.chamsOpacity)
		ui.persSpeed.Set(cfg.player.speed)
		ui.persJump.Set(cfg.player.jump)
		ui.persInfJump.Set(cfg.player.infJump)
		ui.persFly.Set(cfg.player.fly)
		ui.persFlySpeed.Set(cfg.player.flySpeed)
		ui.skinEnabled.Set(cfg.skin.enabled)
		ui.skinWeapon.SetByValue(cfg.skin.weaponSkin)
		ui.skinCharacter.SetByValue(cfg.skin.characterSkin)
	end

	local canSaveFs = type(writefile) == "function" and type(readfile) == "function"
	local CONFIG_FILE = "lithiumus_configs.json"
	local configs = {}

	local function loadConfigStore()
		configs = {}
		if not canSaveFs then
			return
		end
		local okRead, raw = pcall(function()
			if type(isfile) == "function" and not isfile(CONFIG_FILE) then
				return nil
			end
			return readfile(CONFIG_FILE)
		end)
		if not okRead or type(raw) ~= "string" then
			return
		end
		local okDecode, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if okDecode and type(data) == "table" then
			configs = data
		end
	end

	local function persistConfigs()
		if not canSaveFs then
			return
		end
		local okEncode, raw = pcall(function()
			return HttpService:JSONEncode(configs)
		end)
		if okEncode and type(raw) == "string" then
			pcall(writefile, CONFIG_FILE, raw)
		end
	end

	local function plainCopy(v)
		local t = typeof(v)
		if t == "Color3" then
			return { __color = { math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5) } }
		elseif t == "table" then
			local out = {}
			for k, vv in pairs(v) do
				out[k] = plainCopy(vv)
			end
			return out
		end
		return v
	end

	local function deepCopy(v)
		if type(v) == "table" then
			local out = {}
			for k, vv in pairs(v) do
				out[k] = deepCopy(vv)
			end
			return out
		end
		return v
	end

	local function decodeColor(v, fallback)
		if typeof(v) == "Color3" then
			return v
		end
		if type(v) == "table" and type(v.__color) == "table" then
			local c = v.__color
			return Color3.fromRGB(
				math.clamp(math.floor(tonumber(c[1]) or 0), 0, 255),
				math.clamp(math.floor(tonumber(c[2]) or 0), 0, 255),
				math.clamp(math.floor(tonumber(c[3]) or 0), 0, 255)
			)
		end
		return fallback
	end

	local function mergeCfg(target, source, fallback)
		for k, defVal in pairs(fallback) do
			local srcVal = type(source) == "table" and source[k] or nil
			if type(defVal) == "table" then
				if type(srcVal) == "table" and type(target[k]) == "table" then
					mergeCfg(target[k], srcVal, defVal)
				else
					target[k] = deepCopy(defVal)
				end
			elseif typeof(defVal) == "Color3" then
				target[k] = decodeColor(srcVal, defVal)
			elseif srcVal ~= nil and type(srcVal) == type(defVal) then
				target[k] = srcVal
			else
				target[k] = defVal
			end
		end
	end

	local function applyCfgData(data)
		mergeCfg(cfg, data, makeDefaultCfg())
		refreshUI()
		applyCharacter()
		if cfg.player.fly then
			if not flyConn then
				startFly()
			end
		else
			stopFly()
		end
		if not cfg.esp.enabled then
			clearESP()
		end
		applyAllSkins()
	end

	local function getConfigName()
		local name = configNameBox.Value() or ""
		name = name:match("^%s*(.-)%s*$")
		if name == "" then
			name = "default"
		end
		return name
	end

	local function updateConfigList()
		local names = {}
		for name in pairs(configs) do
			table.insert(names, tostring(name))
		end
		table.sort(names)
		if #names == 0 then
			listLabel.Text = "Сохранённые конфиги: —"
		else
			listLabel.Text = "Сохранённые конфиги: " .. table.concat(names, ", ")
		end
	end

	local function saveConfig()
		local name = getConfigName()
		configs[name] = plainCopy(cfg)
		persistConfigs()
		updateConfigList()
		statusLabel.Text = "Сохранено: " .. name
	end

	local function loadConfig()
		local name = getConfigName()
		local data = configs[name]
		if type(data) ~= "table" then
			statusLabel.Text = "Конфиг не найден: " .. name
			return
		end
		applyCfgData(data)
		statusLabel.Text = "Загружено: " .. name
	end

	local function deleteConfig()
		local name = getConfigName()
		if configs[name] == nil then
			statusLabel.Text = "Конфиг не найден: " .. name
			return
		end
		configs[name] = nil
		persistConfigs()
		updateConfigList()
		statusLabel.Text = "Удалён: " .. name
	end

	local function resetConfig()
		applyCfgData(makeDefaultCfg())
		statusLabel.Text = "Настройки сброшены"
	end

	createButton(sections.config, "Сохранить конфиг", saveConfig)
	createButton(sections.config, "Загрузить конфиг", loadConfig)
	createButton(sections.config, "Удалить конфиг", deleteConfig)
	createButton(sections.config, "Сбросить настройки", resetConfig)

	loadConfigStore()
	updateConfigList()

	local function updateCircle(circle, stroke, opts, active)
		local show = active and opts.showFov
		circle.Visible = show
		if show then
			circle.Size = UDim2.fromOffset(opts.fov * 2, opts.fov * 2)
			stroke.Color = opts.fovColor
			stroke.Thickness = opts.fovThickness
			stroke.Transparency = math.clamp(opts.fovTransparency, 0, 100) / 100
		end
	end

	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		aimApplied = false
		if camera then
			updateCircle(aimCircle, aimStroke, cfg.aim, cfg.aim.enabled)
			updateCircle(silentCircle, silentStroke, cfg.silent, cfg.silent.enabled)
			if cfg.aim.enabled then
				aimTouchButton.Visible = isMobile
				if touchAimActive or isBindPressed(cfg.aim.key) then
					local target = findTarget(camera, cfg.aim)
					if target then
						local targetCF = CFrame.lookAt(camera.CFrame.Position, target.Position)
						local alpha = math.clamp(cfg.aim.smooth * dt, 0, 1)
						camera.CFrame = camera.CFrame:Lerp(targetCF, alpha)
						aimApplied = true
					end
				end
			else
				aimTouchButton.Visible = false
			end
			if cfg.silent.enabled and isSilentActive() then
				silentTarget = findTarget(camera, cfg.silent)
			else
				silentTarget = nil
			end
		else
			silentTarget = nil
		end
		weaponModTimer += dt
		if weaponModTimer >= 0.2 then
			weaponModTimer = 0
			applyWeaponMods()
		end
		if cfg.esp.enabled then
			updateESP()
		end
		updatePreview()
		skinTimer += dt
		if skinTimer >= 1 then
			skinTimer = 0
			if cfg.skin.enabled or next(skinOriginals) ~= nil then
				applyAllSkins()
			end
		end
	end))

	table.insert(conns, player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum and controller.active then
			hum.WalkSpeed = cfg.player.speed
			hum.UseJumpPower = true
			hum.JumpPower = cfg.player.jump
			task.delay(0.3, refreshPreview)
		end
	end))

	table.insert(conns, UserInputService.JumpRequest:Connect(function()
		if cfg.player.infJump then
			local hum = getHumanoid()
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
	end))

	local recoilGuard = createRecoilGuard("LithiumusRecoilDefusal", cfg, function()
		return aimApplied
	end)

	controller.stop = function()
		if not controller.active then
			return
		end
		controller.active = false
		for _, conn in ipairs(conns) do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(conns)
		for _, control in ipairs(controls) do
			if control.Destroy then
				control.Destroy()
			end
		end
		table.clear(controls)
		stopFly()
		clearESP()
		restoreAllSkins()
		restoreWeaponMods()
		if recoilGuard then
			recoilGuard.Destroy()
		end
		silentTarget = nil
		uninstallHooks()
		touchAimActive = false
		aimInput = nil
		aimCircle:Destroy()
		silentCircle:Destroy()
		aimTouchButton:Destroy()
		local hum = getHumanoid()
		if hum then
			hum.PlatformStand = false
		end
		if previewModel then
			previewModel:Destroy()
		end
		if settingsRoot then
			settingsRoot:Destroy()
		end
	end

	selectTab("aim")
	applyCharacter()
	return controller
end
]====],
	BloxStrike = [====[
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local mouse = player:GetMouse()

return function(ctx)
	local container = ctx.container
	local screenGui = ctx.screenGui
	local isMobile = ctx.isMobile
	local COLORS = ctx.colors
	local COLOR_OPTIONS = ctx.colorOptions
	local WEAPON_SKINS = ctx.weaponSkins
	local CHARACTER_SKINS = ctx.characterSkins
	local createToggle = ctx.ui.createToggle
	local createSlider = ctx.ui.createSlider
	local createCycle = ctx.ui.createCycle
	local createKeybind = ctx.ui.createKeybind
	local createButton = ctx.ui.createButton
	local createTextBox = ctx.ui.createTextBox
	local addCorner = ctx.ui.addCorner
	local addStroke = ctx.ui.addStroke
	local addGradient = ctx.ui.addGradient
	local createRecoilGuard = ctx.ui.createRecoilGuard

	local cfg = {
		aim = {
			enabled = false, key = "MouseButton2", fov = 140, smooth = 8, distance = 500,
			teamCheck = true, wallCheck = false, part = "Head", priority = "fov", noRecoil = false, noSpread = false,
			showFov = true, fovColor = Color3.fromRGB(255, 255, 255), fovThickness = 2, fovTransparency = 50,
		},
		silent = {
			enabled = false, key = "MouseButton1", fov = 140, distance = 500,
			teamCheck = true, wallCheck = true, part = "Head", priority = "fov",
			showFov = true, fovColor = Color3.fromRGB(255, 150, 60), fovThickness = 2, fovTransparency = 50,
		},
		trigger = { enabled = false, key = "MouseButton2", delay = 40, fov = 10 },
		esp = {
			enabled = false, teamCheck = true, showName = true, showDistance = true, showHealth = true,
			distance = 1000, color = Color3.fromRGB(255, 80, 80),
			showTracers = false, tracerColor = Color3.fromRGB(255, 255, 255), tracerThickness = 2,
			chams = false, chamsColor = Color3.fromRGB(255, 80, 80), chamsOpacity = 75,
		},
		skin = { enabled = false, weaponSkin = 1, characterSkin = 1 },
	}

	local controller = { active = true }
	local conns = {}
	local controls = {}
	local ui = {}
	local espTracked = {}
	local skinOriginals = {}
	local silentTarget = nil
	local touchAimActive = false
	local aimInput = nil
	local skinTimer = 0
	local aimApplied = false
	local triggerCooldown = 0
	local gameHookList = {}
	local gameCastFn = nil
	local gamePerfFn = nil
	local callCast = nil
	local callPerf = nil
	local gameFnScanTimer = 0

	local VIM = nil
	pcall(function()
		VIM = game:GetService("VirtualInputManager")
	end)

	local function reg(control)
		table.insert(controls, control)
		return control
	end

	local function makeFovCircle(name)
		local circle = Instance.new("Frame")
		circle.Name = name
		circle.Parent = screenGui
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.new(0.5, 0, 0.5, 0)
		circle.BackgroundTransparency = 1
		circle.BorderSizePixel = 0
		circle.Visible = false
		circle.Active = false
		circle.ZIndex = 20
		addCorner(circle, UDim.new(1, 0))
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Transparency = 0.5
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Parent = circle
		return circle, stroke
	end

	local aimCircle, aimStroke = makeFovCircle("BSAimFov")
	local silentCircle, silentStroke = makeFovCircle("BSSilentFov")

	local aimTouchButton = Instance.new("TextButton")
	aimTouchButton.Name = "BSAimTouch"
	aimTouchButton.Parent = screenGui
	aimTouchButton.AnchorPoint = Vector2.new(1, 0.5)
	aimTouchButton.Position = UDim2.new(1, -12, 0.5, 0)
	aimTouchButton.Size = UDim2.fromOffset(68, 68)
	aimTouchButton.BackgroundColor3 = COLORS.accent
	aimTouchButton.BackgroundTransparency = 0.3
	aimTouchButton.Text = "АИМ"
	aimTouchButton.TextColor3 = COLORS.text
	aimTouchButton.TextSize = 15
	aimTouchButton.Font = Enum.Font.GothamBold
	aimTouchButton.AutoButtonColor = false
	aimTouchButton.Visible = false
	aimTouchButton.ZIndex = 20
	addCorner(aimTouchButton, UDim.new(1, 0))

	table.insert(conns, aimTouchButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			aimInput = input
			touchAimActive = true
			aimTouchButton.BackgroundTransparency = 0.05
		end
	end))

	table.insert(conns, aimTouchButton.InputEnded:Connect(function(input)
		if input == aimInput then
			aimInput = nil
			touchAimActive = false
			aimTouchButton.BackgroundTransparency = 0.3
		end
	end))

	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input == aimInput then
			aimInput = nil
			touchAimActive = false
			aimTouchButton.BackgroundTransparency = 0.3
		end
	end))

	local function isBindPressed(bind)
		if bind:sub(1, 11) == "MouseButton" then
			local mb = Enum.UserInputType[bind]
			return mb ~= nil and UserInputService:IsMouseButtonPressed(mb)
		end
		local key = Enum.KeyCode[bind]
		return key ~= nil and UserInputService:IsKeyDown(key)
	end

	local function isSilentActive()
		if isMobile then
			return true
		end
		return isBindPressed(cfg.silent.key)
	end

	local function isVisible(camera, part, char)
		local origin = camera.CFrame.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = { char }
		if player.Character then
			table.insert(filter, player.Character)
		end
		params.FilterDescendantsInstances = filter
		local result = workspace:Raycast(origin, part.Position - origin, params)
		return result == nil
	end

	local function resolveHitboxPart(char, hitbox)
		if hitbox == "Head" then
			return char:FindFirstChild("Head")
		end
		if hitbox == "Torso" or hitbox == "UpperTorso" or hitbox == "HumanoidRootPart" then
			return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
		end
		if hitbox == "Legs" then
			return char:FindFirstChild("LeftUpperLeg")
				or char:FindFirstChild("LeftLowerLeg")
				or char:FindFirstChild("Left Leg")
				or char:FindFirstChild("RightUpperLeg")
				or char:FindFirstChild("RightLowerLeg")
				or char:FindFirstChild("Right Leg")
		end
		return char:FindFirstChild(hitbox or "Head") or char:FindFirstChild("Head")
	end

	local function findTarget(camera, opts)
		local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
		local bestPart, bestScore = nil, math.huge
		local priority = opts.priority or "fov"
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					local sameTeam = plr.Team ~= nil and plr.Team == player.Team
					if not (opts.teamCheck and sameTeam) then
						local part = resolveHitboxPart(char, opts.part)
						if part then
							local dist = (part.Position - camera.CFrame.Position).Magnitude
							if dist <= opts.distance then
								local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
								if onScreen and screenPos.Z > 0 then
									local dx = screenPos.X - center.X
									local dy = screenPos.Y - center.Y
									local d = math.sqrt(dx * dx + dy * dy)
									if d <= opts.fov and (not opts.wallCheck or isVisible(camera, part, char)) then
										local score
										if priority == "health" then
											score = hum.Health * 1000 + d
										elseif priority == "distance" then
											score = dist
										else
											score = d
										end
										if score < bestScore then
											bestPart = part
											bestScore = score
										end
									end
								end
							end
						end
					end
				end
			end
		end
		return bestPart
	end

	local function destroyESP(plr)
		local data = espTracked[plr]
		if data then
			if data.highlight then
				data.highlight:Destroy()
			end
			if data.billboard then
				data.billboard:Destroy()
			end
			if data.tracer then
				data.tracer:Destroy()
			end
			if data.box then
				data.box:Destroy()
			end
			espTracked[plr] = nil
		end
	end

	local function clearESP()
		local list = {}
		for plr in pairs(espTracked) do
			table.insert(list, plr)
		end
		for _, plr in ipairs(list) do
			destroyESP(plr)
		end
	end

	local function buildESP(plr)
		local char = plr.Character
		local head = char and char:FindFirstChild("Head")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not head or not hum then
			return
		end

		local highlight = Instance.new("Highlight")
		highlight.Name = "BSESP"
		highlight.FillColor = cfg.esp.color
		highlight.FillTransparency = 0.65
		highlight.OutlineColor = cfg.esp.color
		highlight.OutlineSize = 2
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = false
		highlight.Parent = char

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "BSESPTag"
		billboard.Adornee = head
		billboard.Size = UDim2.fromOffset(160, 40)
		billboard.StudsOffset = Vector3.new(0, 2.2, 0)
		billboard.AlwaysOnTop = true
		billboard.LightInfluence = 0
		billboard.MaxDistance = 1000
		billboard.Enabled = false
		billboard.Parent = head

		local nameLabel = Instance.new("TextLabel")
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0, 18)
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 13
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.TextStrokeTransparency = 0.2
		nameLabel.Text = plr.Name
		nameLabel.Parent = billboard

		local barBg = Instance.new("Frame")
		barBg.Size = UDim2.fromOffset(120, 6)
		barBg.AnchorPoint = Vector2.new(0.5, 0)
		barBg.Position = UDim2.new(0.5, 0, 0, 22)
		barBg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
		barBg.BorderSizePixel = 0
		barBg.Parent = billboard
		addCorner(barBg, UDim.new(1, 0))

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.new(1, 0, 1, 0)
		barFill.BackgroundColor3 = Color3.fromRGB(80, 220, 120)
		barFill.BorderSizePixel = 0
		barFill.Parent = barBg
		addCorner(barFill, UDim.new(1, 0))

		local tracer = Instance.new("Frame")
		tracer.Name = "BSTracer"
		tracer.Parent = screenGui
		tracer.AnchorPoint = Vector2.new(0.5, 0.5)
		tracer.BackgroundColor3 = cfg.esp.tracerColor
		tracer.BorderSizePixel = 0
		tracer.Visible = false
		tracer.ZIndex = 4

		local box = Instance.new("Frame")
		box.Name = "BSBox"
		box.Parent = screenGui
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.Visible = false
		box.ZIndex = 5

		local boxStroke = Instance.new("UIStroke")
		boxStroke.Color = cfg.esp.color
		boxStroke.Thickness = 1.6
		boxStroke.Transparency = 0
		boxStroke.Parent = box

		espTracked[plr] = {
			char = char,
			hum = hum,
			head = head,
			highlight = highlight,
			billboard = billboard,
			nameLabel = nameLabel,
			barBg = barBg,
			barFill = barFill,
			tracer = tracer,
			box = box,
			boxStroke = boxStroke,
		}
	end

	local function updateESP()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local camPos = camera.CFrame.Position
		local viewport = camera.ViewportSize
		local origin = Vector2.new(viewport.X / 2, viewport.Y)
		for _, plr in ipairs(Players:GetPlayers()) do
			local blocked = plr == player or (cfg.esp.teamCheck and plr.Team ~= nil and plr.Team == player.Team)
			if blocked then
				destroyESP(plr)
			else
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local data = espTracked[plr]
				if data and (data.char ~= char or not data.char.Parent) then
					destroyESP(plr)
					data = nil
				end
				if char and hum and hum.Health > 0 then
					if not data then
						buildESP(plr)
						data = espTracked[plr]
					end
					if data then
						local dist = (data.head.Position - camPos).Magnitude
						local visible = dist <= cfg.esp.distance
						data.highlight.Enabled = visible
						data.billboard.Enabled = visible
						if visible then
							data.highlight.OutlineColor = cfg.esp.color
							if cfg.esp.chams then
								data.highlight.FillColor = cfg.esp.chamsColor
								data.highlight.FillTransparency = 1 - math.clamp(cfg.esp.chamsOpacity, 0, 100) / 100
							else
								data.highlight.FillColor = cfg.esp.color
								data.highlight.FillTransparency = 0.65
							end
							data.billboard.MaxDistance = cfg.esp.distance
							local parts = {}
							if cfg.esp.showName then
								table.insert(parts, plr.Name)
							end
							if cfg.esp.showDistance then
								table.insert(parts, "[" .. math.floor(dist) .. "]")
							end
							data.nameLabel.Text = table.concat(parts, " ")
							data.nameLabel.Visible = #parts > 0
							data.barBg.Visible = cfg.esp.showHealth
							local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
							data.barFill.Size = UDim2.new(ratio, 0, 1, 0)
							data.barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(80, 220, 120), ratio)
							if cfg.esp.showTracers then
								local screenPos, onScreen = camera:WorldToViewportPoint(data.head.Position)
								if onScreen and screenPos.Z > 0 then
									local target = Vector2.new(screenPos.X, screenPos.Y)
									local delta = target - origin
									local length = delta.Magnitude
									data.tracer.Visible = length > 1
									data.tracer.Position = UDim2.fromOffset((origin.X + target.X) / 2, (origin.Y + target.Y) / 2)
									data.tracer.Size = UDim2.fromOffset(length, cfg.esp.tracerThickness)
									data.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
									data.tracer.BackgroundColor3 = cfg.esp.tracerColor
								else
									data.tracer.Visible = false
								end
							else
								data.tracer.Visible = false
							end
							local headSize = data.head.Size
							local headHalf = (typeof(headSize) == "Vector3" and headSize.Y or 1.2) * 0.5 + 0.5
							local topPos = data.head.Position + Vector3.new(0, headHalf, 0)
							local bottomPos = data.head.Position - Vector3.new(0, 2.3, 0)
							local okBox, modelCF, modelSize = pcall(function()
								local cf, size = data.char:GetBoundingBox()
								return cf, size
							end)
							if okBox and modelCF and modelSize then
								topPos = modelCF.Position + Vector3.new(0, modelSize.Y / 2, 0)
								bottomPos = modelCF.Position - Vector3.new(0, modelSize.Y / 2, 0)
							end
							local topScreen, topOn = camera:WorldToViewportPoint(topPos)
							local botScreen, botOn = camera:WorldToViewportPoint(bottomPos)
							if topOn and botOn and topScreen.Z > 0 and botScreen.Z > 0 then
								local boxHeight = math.abs(botScreen.Y - topScreen.Y)
								if boxHeight > 4 then
									local boxWidth = math.max(boxHeight * 0.5, 6)
									local centerX = (topScreen.X + botScreen.X) / 2
									local topY = math.min(topScreen.Y, botScreen.Y)
									data.box.Visible = true
									data.box.Position = UDim2.fromOffset(centerX - boxWidth / 2, topY)
									data.box.Size = UDim2.fromOffset(boxWidth, boxHeight)
									data.boxStroke.Color = cfg.esp.color
								else
									data.box.Visible = false
								end
							else
								data.box.Visible = false
							end
						else
							data.tracer.Visible = false
							data.box.Visible = false
						end
					end
				else
					destroyESP(plr)
				end
			end
		end
	end

	local function recordOriginal(obj)
		if not skinOriginals[obj] then
			skinOriginals[obj] = { color = obj.Color, material = obj.Material }
		end
	end

	local function restoreSkinObject(obj)
		local data = skinOriginals[obj]
		if not data then
			return
		end
		skinOriginals[obj] = nil
		if obj.Parent then
			pcall(function()
				obj.Color = data.color
				obj.Material = data.material
			end)
		end
	end

	local function restoreAllSkins()
		local list = {}
		for obj in pairs(skinOriginals) do
			table.insert(list, obj)
		end
		for _, obj in ipairs(list) do
			restoreSkinObject(obj)
		end
	end

	local function presetAt(list, idx)
		local p = list[idx]
		if p and (p.color ~= nil or p.material ~= nil) then
			return p
		end
		return nil
	end

	local function applySkinToModel(model, preset)
		if not model then
			return
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				recordOriginal(d)
				if preset then
					if preset.color then
						d.Color = preset.color
					end
					if preset.material then
						d.Material = preset.material
					end
				end
			end
		end
	end

	local function applyAllSkins()
		restoreAllSkins()
		if not cfg.skin.enabled then
			return
		end
		local wPreset = presetAt(WEAPON_SKINS, cfg.skin.weaponSkin)
		local cPreset = presetAt(CHARACTER_SKINS, cfg.skin.characterSkin)
		local char = player.Character
		if char and cPreset then
			applySkinToModel(char, cPreset)
		end
		if wPreset then
			if char then
				for _, t in ipairs(char:GetChildren()) do
					if t:IsA("Tool") then
						applySkinToModel(t, wPreset)
					end
				end
			end
			local pack = player:FindFirstChildOfClass("Backpack")
			if pack then
				for _, t in ipairs(pack:GetChildren()) do
					if t:IsA("Tool") then
						applySkinToModel(t, wPreset)
					end
				end
			end
		end
	end

	local hooksInstalled = false
	local rawMt, oldIndex, oldNamecall

	local function installHooks()
		if hooksInstalled then
			return
		end
		if type(hookmetamethod) ~= "function" or type(getrawmetatable) ~= "function" then
			return
		end
		local wrap = type(newcclosure) == "function" and newcclosure or function(f)
			return f
		end
		local caller = type(checkcaller) == "function" and checkcaller or function()
			return false
		end
		local ok = pcall(function()
			rawMt = getrawmetatable(game)
			if type(setreadonly) == "function" then
				setreadonly(rawMt, false)
			end
			oldIndex = rawMt.__index
			rawMt.__index = wrap(function(self, key)
				if silentTarget and self == mouse and not caller() then
					if key == "Hit" then
						return CFrame.new(silentTarget.Position)
					elseif key == "Target" then
						return silentTarget
					elseif key == "UnitRay" then
						local origin = workspace.CurrentCamera.CFrame.Position
						return Ray.new(origin, (silentTarget.Position - origin).Unit)
					elseif key == "X" or key == "Y" then
						local camera = workspace.CurrentCamera
						if camera then
							local screenPos, onScreen = camera:WorldToViewportPoint(silentTarget.Position)
							if onScreen and screenPos.Z > 0 then
								if key == "X" then
									return screenPos.X
								end
								return screenPos.Y
							end
						end
					end
				end
				return oldIndex(self, key)
			end)
			oldNamecall = rawMt.__namecall
			rawMt.__namecall = wrap(function(self, ...)
				if self == workspace and not caller() and type(getnamecallmethod) == "function" then
					local method = getnamecallmethod()
					if method == "Raycast" then
						local args = table.pack(...)
						if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
							local origin = args[1]
							local dir = args[2]
							if silentTarget then
								local d = silentTarget.Position - origin
								if d.Magnitude > 0 then
									args[2] = d.Unit * dir.Magnitude
									return oldNamecall(self, table.unpack(args, 1, args.n))
								end
							elseif cfg.aim.noSpread and dir.Magnitude > 0 then
								local camera = workspace.CurrentCamera
								if camera then
									local look = camera.CFrame.LookVector
									if dir.Unit:Dot(look) > 0.9 and (origin - camera.CFrame.Position).Magnitude < 12 then
										args[2] = look * dir.Magnitude
										return oldNamecall(self, table.unpack(args, 1, args.n))
									end
								end
							end
						end
					elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
						local args = table.pack(...)
						if typeof(args[1]) == "Ray" then
							local ray = args[1]
							if silentTarget then
								local d = silentTarget.Position - ray.Origin
								if d.Magnitude > 0 then
									args[1] = Ray.new(ray.Origin, d.Unit * ray.Direction.Magnitude)
									return oldNamecall(self, table.unpack(args, 1, args.n))
								end
							elseif cfg.aim.noSpread and ray.Direction.Magnitude > 0 then
								local camera = workspace.CurrentCamera
								if camera then
									local look = camera.CFrame.LookVector
									if ray.Direction.Unit:Dot(look) > 0.9 and (ray.Origin - camera.CFrame.Position).Magnitude < 12 then
										args[1] = Ray.new(ray.Origin, look * ray.Direction.Magnitude)
										return oldNamecall(self, table.unpack(args, 1, args.n))
									end
								end
							end
						end
					end
				end
				return oldNamecall(self, ...)
			end)
			if type(setreadonly) == "function" then
				setreadonly(rawMt, true)
			end
		end)
		if ok then
			hooksInstalled = true
		end
	end

	local function uninstallHooks()
		if not hooksInstalled or not rawMt then
			return
		end
		pcall(function()
			if type(setreadonly) == "function" then
				setreadonly(rawMt, false)
			end
			rawMt.__index = oldIndex
			rawMt.__namecall = oldNamecall
			if type(setreadonly) == "function" then
				setreadonly(rawMt, true)
			end
		end)
		hooksInstalled = false
	end

	installHooks()

	local function isExemptCaller()
		return type(checkcaller) == "function" and checkcaller()
	end

	local function redirectShotDir(origin, dir)
		if typeof(dir) ~= "Vector3" or dir.Magnitude <= 0 then
			return dir
		end
		if silentTarget and silentTarget.Parent then
			local d = silentTarget.Position - origin
			if d.Magnitude > 0 then
				return d.Unit * dir.Magnitude
			end
		end
		if cfg.aim.noSpread then
			local camera = workspace.CurrentCamera
			if camera then
				local look = camera.CFrame.LookVector
				if dir.Unit:Dot(look) > 0.85 then
					return look * dir.Magnitude
				end
			end
		end
		return dir
	end

	local function onCastThroughDistance(...)
		local args = table.pack(...)
		if not isExemptCaller() then
			local a1, a2, a3 = args[1], args[2], args[3]
			if typeof(a1) == "Vector3" and typeof(a2) == "Vector3" then
				args[2] = redirectShotDir(a1, a2)
			elseif typeof(a2) == "Vector3" and typeof(a3) == "Vector3" then
				args[3] = redirectShotDir(a2, a3)
			end
		end
		if callCast then
			return callCast(table.unpack(args, 1, args.n))
		end
		return nil
	end

	local function onPerformRaycast(...)
		local args = table.pack(...)
		if not isExemptCaller() then
			local idx = nil
			if type(args[2]) == "number" then
				idx = 2
			elseif type(args[3]) == "number" then
				idx = 3
			end
			if idx and (silentTarget ~= nil or cfg.aim.noSpread) then
				args[idx] = 0
			end
		end
		if callPerf then
			return callPerf(table.unpack(args, 1, args.n))
		end
		return nil
	end

	local function installGameHooks()
		if type(hookfunction) ~= "function" or type(newcclosure) ~= "function" or type(getgc) ~= "function" then
			return
		end
		if not gameCastFn or not gamePerfFn then
			local okGc, objects = pcall(getgc, true)
			if not okGc or type(objects) ~= "table" then
				return
			end
			for i = 1, #objects do
				local obj = objects[i]
				local t = type(obj)
				if t == "table" then
					if not gameCastFn then
						local c = rawget(obj, "castThroughDistance")
						if type(c) == "function" then
							gameCastFn = c
						end
					end
					if not gamePerfFn then
						local p = rawget(obj, "_performRaycast")
						if type(p) == "function" then
							gamePerfFn = p
						end
					end
				elseif t == "function" and (not gameCastFn or not gamePerfFn) and type(debug) == "table" and type(debug.getinfo) == "function" then
					local okInfo, info = pcall(debug.getinfo, obj, "n")
					if okInfo and info and info.name then
						if info.name == "castThroughDistance" and not gameCastFn then
							gameCastFn = obj
						elseif info.name == "_performRaycast" and not gamePerfFn then
							gamePerfFn = obj
						end
					end
				end
				if gameCastFn and gamePerfFn then
					break
				end
			end
		end
		if gameCastFn and not callCast then
			local ok, replaced = pcall(hookfunction, gameCastFn, newcclosure(onCastThroughDistance))
			if ok and type(replaced) == "function" then
				callCast = replaced
				table.insert(gameHookList, { orig = gameCastFn, hook = replaced })
			else
				gameCastFn = nil
			end
		end
		if gamePerfFn and not callPerf then
			local ok, replaced = pcall(hookfunction, gamePerfFn, newcclosure(onPerformRaycast))
			if ok and type(replaced) == "function" then
				callPerf = replaced
				table.insert(gameHookList, { orig = gamePerfFn, hook = replaced })
			else
				gamePerfFn = nil
			end
		end
	end

	local function uninstallGameHooks()
		for _, item in ipairs(gameHookList) do
			pcall(function()
				hookfunction(item.hook, item.orig)
			end)
		end
		table.clear(gameHookList)
		gameCastFn = nil
		gamePerfFn = nil
	end

	installGameHooks()

	local settingsRoot = Instance.new("Frame")
	settingsRoot.Name = "BlockStrikeSettings"
	settingsRoot.Parent = container
	settingsRoot.Size = UDim2.new(1, 0, 1, 0)
	settingsRoot.BackgroundTransparency = 1
	settingsRoot.ZIndex = 7

	local tabBar = Instance.new("Frame")
	tabBar.Parent = settingsRoot
	tabBar.Size = UDim2.new(1, -24, 0, 40)
	tabBar.Position = UDim2.fromOffset(12, 0)
	tabBar.BackgroundTransparency = 1
	tabBar.ZIndex = 8

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Parent = tabBar
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 5)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	local function makeScroll(parent)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Parent = parent
		scroll.Size = UDim2.new(1, 0, 1, 0)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.CanvasSize = UDim2.new()
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageColor3 = COLORS.accent
		scroll.ZIndex = 8
		local layout = Instance.new("UIListLayout")
		layout.Parent = scroll
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		return scroll
	end

	local function makeSection()
		local scroll = makeScroll(settingsRoot)
		scroll.Position = UDim2.fromOffset(12, 46)
		scroll.Size = UDim2.new(1, -24, 1, -58)
		scroll.Visible = false
		return scroll
	end

	local espPage = Instance.new("Frame")
	espPage.Name = "BSEspSection"
	espPage.Parent = settingsRoot
	espPage.Position = UDim2.fromOffset(12, 46)
	espPage.Size = UDim2.new(1, -24, 1, -58)
	espPage.BackgroundTransparency = 1
	espPage.Visible = false
	espPage.ZIndex = 8

	local espScroll = makeScroll(espPage)
	espScroll.Position = UDim2.fromOffset(0, 0)
	espScroll.Size = UDim2.new(1, -158, 1, 0)

	local preview = Instance.new("Frame")
	preview.Name = "Preview"
	preview.Parent = espPage
	preview.Position = UDim2.new(1, -150, 0, 0)
	preview.Size = UDim2.new(0, 150, 1, 0)
	preview.BackgroundColor3 = COLORS.sidebar
	preview.BorderSizePixel = 0
	preview.ClipsDescendants = true
	preview.ZIndex = 8
	addCorner(preview, UDim.new(0, 12))
	addStroke(preview, COLORS.stroke, 1, 0.4)
	addGradient(preview, Color3.fromRGB(30, 33, 56), Color3.fromRGB(15, 16, 26), 90)

	local previewCham = Instance.new("Frame")
	previewCham.Name = "Cham"
	previewCham.Parent = preview
	previewCham.AnchorPoint = Vector2.new(0.5, 0.5)
	previewCham.Position = UDim2.new(0.5, 0, 0.5, 0)
	previewCham.Size = UDim2.new(1, -24, 0, 220)
	previewCham.BackgroundColor3 = cfg.esp.chamsColor
	previewCham.BackgroundTransparency = 0.25
	previewCham.BorderSizePixel = 0
	previewCham.Visible = false
	previewCham.ZIndex = 2
	addCorner(previewCham, UDim.new(0, 8))

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "CharacterView"
	viewport.Parent = preview
	viewport.Size = UDim2.new(1, 0, 1, 0)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(190, 190, 200)
	viewport.LightColor = Color3.fromRGB(255, 255, 255)
	viewport.LightDirection = Vector3.new(-0.4, -1, -0.6)
	viewport.ZIndex = 3

	local previewCam = Instance.new("Camera")
	previewCam.Parent = viewport
	viewport.CurrentCamera = previewCam

	local previewModel = nil

	local function refreshPreview()
		if previewModel then
			previewModel:Destroy()
			previewModel = nil
		end
		local char = player.Character
		local model = nil
		if char then
			local ok, cloned = pcall(function()
				return char:Clone()
			end)
			if ok then
				model = cloned
			end
		end
		if not model then
			local ok, appearance = pcall(function()
				return Players:GetCharacterAppearanceAsync(player.UserId)
			end)
			if ok then
				model = appearance
			end
		end
		if not model then
			return
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
			elseif d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		model.Parent = viewport
		previewModel = model
		pcall(function()
			model:PivotTo(CFrame.new(0, 0, 0))
		end)
		previewCam.CFrame = CFrame.lookAt(Vector3.new(1.5, 0.7, -6), Vector3.new(0, 0.1, 0))
	end

	task.spawn(refreshPreview)

	local previewBox = Instance.new("Frame")
	previewBox.Name = "Box"
	previewBox.Parent = preview
	previewBox.AnchorPoint = Vector2.new(0.5, 0.5)
	previewBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	previewBox.Size = UDim2.new(1, -24, 0, 220)
	previewBox.BackgroundTransparency = 1
	previewBox.BorderSizePixel = 0
	previewBox.ZIndex = 4
	addCorner(previewBox, UDim.new(0, 6))

	local previewBoxStroke = Instance.new("UIStroke")
	previewBoxStroke.Color = cfg.esp.color
	previewBoxStroke.Thickness = 2
	previewBoxStroke.Parent = previewBox

	local previewName = Instance.new("TextLabel")
	previewName.Parent = previewBox
	previewName.AnchorPoint = Vector2.new(0.5, 0)
	previewName.Position = UDim2.new(0.5, 0, 0, -22)
	previewName.Size = UDim2.new(1, 0, 0, 18)
	previewName.BackgroundTransparency = 1
	previewName.Font = Enum.Font.GothamBold
	previewName.TextSize = 12
	previewName.TextColor3 = Color3.fromRGB(255, 255, 255)
	previewName.TextStrokeTransparency = 0.2
	previewName.TextTruncate = Enum.TextTruncate.AtEnd
	previewName.Text = player.DisplayName
	previewName.ZIndex = 5

	local previewBarBg = Instance.new("Frame")
	previewBarBg.Parent = previewBox
	previewBarBg.AnchorPoint = Vector2.new(0.5, 0)
	previewBarBg.Position = UDim2.new(0.5, 0, 1, 6)
	previewBarBg.Size = UDim2.fromOffset(110, 6)
	previewBarBg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	previewBarBg.BorderSizePixel = 0
	previewBarBg.ZIndex = 5
	addCorner(previewBarBg, UDim.new(1, 0))

	local previewBarFill = Instance.new("Frame")
	previewBarFill.Parent = previewBarBg
	previewBarFill.Size = UDim2.new(0.8, 0, 1, 0)
	previewBarFill.BackgroundColor3 = Color3.fromRGB(80, 220, 120)
	previewBarFill.BorderSizePixel = 0
	previewBarFill.ZIndex = 6
	addCorner(previewBarFill, UDim.new(1, 0))

	local previewTracer = Instance.new("Frame")
	previewTracer.Parent = preview
	previewTracer.AnchorPoint = Vector2.new(0.5, 0.5)
	previewTracer.Position = UDim2.new(0.5, 0, 0.5, 30)
	previewTracer.Size = UDim2.fromOffset(264, 2)
	previewTracer.Rotation = -90
	previewTracer.BackgroundColor3 = cfg.esp.tracerColor
	previewTracer.BorderSizePixel = 0
	previewTracer.Visible = false
	previewTracer.ZIndex = 6

	local function updatePreview()
		previewCham.Visible = cfg.esp.chams
		previewCham.BackgroundColor3 = cfg.esp.chamsColor
		previewCham.BackgroundTransparency = 1 - math.clamp(cfg.esp.chamsOpacity, 0, 100) / 100
		previewBoxStroke.Color = cfg.esp.color
		previewName.Visible = cfg.esp.showName
		previewName.Text = player.DisplayName .. (cfg.esp.showDistance and "  [25]" or "")
		previewBarBg.Visible = cfg.esp.showHealth
		previewTracer.Visible = cfg.esp.showTracers
		previewTracer.BackgroundColor3 = cfg.esp.tracerColor
		previewTracer.Size = UDim2.fromOffset(264, cfg.esp.tracerThickness)
	end

	local sections = {
		aim = makeSection(),
		silent = makeSection(),
		trigger = makeSection(),
		esp = espPage,
		skin = makeSection(),
		config = makeSection(),
	}
	local tabButtons = {}

	local function selectTab(name)
		for key, section in pairs(sections) do
			section.Visible = key == name
		end
		for key, btn in pairs(tabButtons) do
			btn.BackgroundColor3 = key == name and COLORS.accent or COLORS.panel
			btn.TextColor3 = key == name and COLORS.text or COLORS.muted
		end
	end

	local function makeTab(name, text)
		local btn = Instance.new("TextButton")
		btn.Parent = tabBar
		btn.Size = UDim2.fromOffset(66, 30)
		btn.BackgroundColor3 = COLORS.panel
		btn.BorderSizePixel = 0
		btn.Text = text
		btn.TextColor3 = COLORS.muted
		btn.TextSize = 12
		btn.Font = Enum.Font.GothamMedium
		btn.AutoButtonColor = false
		btn.ZIndex = 9
		addCorner(btn, UDim.new(0, 9))
		addStroke(btn, COLORS.strokeSoft, 1, 0.35)
		btn.MouseEnter:Connect(function()
			if btn.BackgroundColor3 ~= COLORS.accent then
				TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.hover, TextColor3 = COLORS.text }):Play()
			end
		end)
		btn.MouseLeave:Connect(function()
			if btn.BackgroundColor3 ~= COLORS.accent then
				TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.panel, TextColor3 = COLORS.muted }):Play()
			end
		end)
		btn.MouseButton1Click:Connect(function()
			selectTab(name)
		end)
		tabButtons[name] = btn
		return btn
	end

	makeTab("aim", "Aim")
	makeTab("silent", "Silent")
	makeTab("trigger", "Trigger")
	makeTab("esp", "ESP")
	makeTab("skin", "Скины")
	makeTab("config", "Конфиг")

	local PART_OPTIONS = {
		{ label = "Голова", value = "Head" },
		{ label = "Торс", value = "Torso" },
		{ label = "Ноги", value = "Legs" },
	}

	local PRIORITY_OPTIONS = {
		{ label = "По FOV", value = "fov" },
		{ label = "По дистанции", value = "distance" },
		{ label = "По здоровью", value = "health" },
	}

	ui.aimEnabled = reg(createToggle(sections.aim, "Включить аимбот", cfg.aim.enabled, function(v)
		cfg.aim.enabled = v
	end))
	ui.aimKey = reg(createKeybind(sections.aim, "Клавиша аима", cfg.aim.key, function(v)
		cfg.aim.key = v
	end))
	ui.aimFov = reg(createSlider(sections.aim, "Радиус FOV", 20, 500, cfg.aim.fov, function(v)
		cfg.aim.fov = v
	end))
	ui.aimSmooth = reg(createSlider(sections.aim, "Плавность", 1, 20, cfg.aim.smooth, function(v)
		cfg.aim.smooth = v
	end))
	ui.aimDistance = reg(createSlider(sections.aim, "Дистанция", 50, 1000, cfg.aim.distance, function(v)
		cfg.aim.distance = v
	end))
	ui.aimTeam = reg(createToggle(sections.aim, "Team check", cfg.aim.teamCheck, function(v)
		cfg.aim.teamCheck = v
	end))
	ui.aimWall = reg(createToggle(sections.aim, "Wall check", cfg.aim.wallCheck, function(v)
		cfg.aim.wallCheck = v
	end))
	ui.aimPart = reg(createCycle(sections.aim, "Хитбокс", PART_OPTIONS, 1, function(v)
		cfg.aim.part = v
	end))
	ui.aimPriority = reg(createCycle(sections.aim, "Приоритет цели", PRIORITY_OPTIONS, 1, function(v)
		cfg.aim.priority = v
	end))
	ui.aimShowFov = reg(createToggle(sections.aim, "Показывать FOV", cfg.aim.showFov, function(v)
		cfg.aim.showFov = v
	end))
	ui.aimFovColor = reg(createCycle(sections.aim, "Цвет FOV", COLOR_OPTIONS, 1, function(v)
		cfg.aim.fovColor = v
	end))
	ui.aimFovThickness = reg(createSlider(sections.aim, "Толщина FOV", 1, 8, cfg.aim.fovThickness, function(v)
		cfg.aim.fovThickness = v
	end))
	ui.aimFovTransparency = reg(createSlider(sections.aim, "Прозрачность FOV", 0, 100, cfg.aim.fovTransparency, function(v)
		cfg.aim.fovTransparency = v
	end))
	ui.aimNoRecoil = reg(createToggle(sections.aim, "Без отдачи", cfg.aim.noRecoil, function(v)
		cfg.aim.noRecoil = v
	end))
	ui.aimNoSpread = reg(createToggle(sections.aim, "Без разброса", cfg.aim.noSpread, function(v)
		cfg.aim.noSpread = v
	end))

	ui.silentEnabled = reg(createToggle(sections.silent, "Включить Silent Aim", cfg.silent.enabled, function(v)
		cfg.silent.enabled = v
	end))
	ui.silentKey = reg(createKeybind(sections.silent, "Клавиша Silent", cfg.silent.key, function(v)
		cfg.silent.key = v
	end))
	ui.silentFov = reg(createSlider(sections.silent, "Радиус FOV", 20, 500, cfg.silent.fov, function(v)
		cfg.silent.fov = v
	end))
	ui.silentDistance = reg(createSlider(sections.silent, "Дистанция", 50, 1000, cfg.silent.distance, function(v)
		cfg.silent.distance = v
	end))
	ui.silentTeam = reg(createToggle(sections.silent, "Team check", cfg.silent.teamCheck, function(v)
		cfg.silent.teamCheck = v
	end))
	ui.silentWall = reg(createToggle(sections.silent, "Wall check", cfg.silent.wallCheck, function(v)
		cfg.silent.wallCheck = v
	end))
	ui.silentPart = reg(createCycle(sections.silent, "Хитбокс", PART_OPTIONS, 1, function(v)
		cfg.silent.part = v
	end))
	ui.silentPriority = reg(createCycle(sections.silent, "Приоритет цели", PRIORITY_OPTIONS, 1, function(v)
		cfg.silent.priority = v
	end))
	ui.silentShowFov = reg(createToggle(sections.silent, "Показывать FOV", cfg.silent.showFov, function(v)
		cfg.silent.showFov = v
	end))
	ui.silentFovColor = reg(createCycle(sections.silent, "Цвет FOV", COLOR_OPTIONS, 7, function(v)
		cfg.silent.fovColor = v
	end))
	ui.silentFovThickness = reg(createSlider(sections.silent, "Толщина FOV", 1, 8, cfg.silent.fovThickness, function(v)
		cfg.silent.fovThickness = v
	end))
	ui.silentFovTransparency = reg(createSlider(sections.silent, "Прозрачность FOV", 0, 100, cfg.silent.fovTransparency, function(v)
		cfg.silent.fovTransparency = v
	end))

	ui.triggerEnabled = reg(createToggle(sections.trigger, "Включить Trigger bot", cfg.trigger.enabled, function(v)
		cfg.trigger.enabled = v
	end))
	ui.triggerKey = reg(createKeybind(sections.trigger, "Клавиша триггера", cfg.trigger.key, function(v)
		cfg.trigger.key = v
	end))
	ui.triggerDelay = reg(createSlider(sections.trigger, "Задержка (мс)", 10, 300, cfg.trigger.delay, function(v)
		cfg.trigger.delay = v
	end))
	ui.triggerFov = reg(createSlider(sections.trigger, "FOV триггера", 2, 60, cfg.trigger.fov, function(v)
		cfg.trigger.fov = v
	end))

	ui.espEnabled = reg(createToggle(espScroll, "Включить ESP", cfg.esp.enabled, function(v)
		cfg.esp.enabled = v
		if not v then
			clearESP()
		end
	end))
	ui.espTeam = reg(createToggle(espScroll, "Team check", cfg.esp.teamCheck, function(v)
		cfg.esp.teamCheck = v
	end))
	ui.espName = reg(createToggle(espScroll, "Имя", cfg.esp.showName, function(v)
		cfg.esp.showName = v
	end))
	ui.espShowDistance = reg(createToggle(espScroll, "Дистанция", cfg.esp.showDistance, function(v)
		cfg.esp.showDistance = v
	end))
	ui.espHealth = reg(createToggle(espScroll, "Здоровье", cfg.esp.showHealth, function(v)
		cfg.esp.showHealth = v
	end))
	ui.espDistance = reg(createSlider(espScroll, "Макс. дистанция", 50, 2000, cfg.esp.distance, function(v)
		cfg.esp.distance = v
	end))
	ui.espColor = reg(createCycle(espScroll, "Цвет", COLOR_OPTIONS, 2, function(v)
		cfg.esp.color = v
	end))
	ui.espTracers = reg(createToggle(espScroll, "Tracers", cfg.esp.showTracers, function(v)
		cfg.esp.showTracers = v
	end))
	ui.espTracerColor = reg(createCycle(espScroll, "Цвет линий", COLOR_OPTIONS, 1, function(v)
		cfg.esp.tracerColor = v
	end))
	ui.espTracerThickness = reg(createSlider(espScroll, "Толщина линий", 1, 6, cfg.esp.tracerThickness, function(v)
		cfg.esp.tracerThickness = v
	end))
	ui.espChams = reg(createToggle(espScroll, "Chams", cfg.esp.chams, function(v)
		cfg.esp.chams = v
	end))
	ui.espChamsColor = reg(createCycle(espScroll, "Цвет Chams", COLOR_OPTIONS, 2, function(v)
		cfg.esp.chamsColor = v
	end))
	ui.espChamsOpacity = reg(createSlider(espScroll, "Плотность Chams", 0, 100, cfg.esp.chamsOpacity, function(v)
		cfg.esp.chamsOpacity = v
	end))

	local function optionsFrom(list)
		local out = {}
		for i, item in ipairs(list) do
			table.insert(out, { label = item.label, value = i })
		end
		return out
	end

	local WEAPON_OPTIONS = optionsFrom(WEAPON_SKINS)
	local CHARACTER_OPTIONS = optionsFrom(CHARACTER_SKINS)

	ui.skinEnabled = reg(createToggle(sections.skin, "Включить скинченджер", cfg.skin.enabled, function(v)
		cfg.skin.enabled = v
		applyAllSkins()
	end))
	ui.skinWeapon = reg(createCycle(sections.skin, "Скин оружия", WEAPON_OPTIONS, cfg.skin.weaponSkin, function(v)
		cfg.skin.weaponSkin = v
		applyAllSkins()
	end))
	ui.skinCharacter = reg(createCycle(sections.skin, "Скин персонажа", CHARACTER_OPTIONS, cfg.skin.characterSkin, function(v)
		cfg.skin.characterSkin = v
		applyAllSkins()
	end))

	local configNameBox = reg(createTextBox(sections.config, "Название конфига", "default"))

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Parent = sections.config
	statusLabel.Size = UDim2.new(1, 0, 0, 20)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = ""
	statusLabel.TextColor3 = COLORS.muted
	statusLabel.TextSize = 13
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left

	local listLabel = Instance.new("TextLabel")
	listLabel.Parent = sections.config
	listLabel.Size = UDim2.new(1, 0, 0, 36)
	listLabel.BackgroundTransparency = 1
	listLabel.Text = "Сохранённые конфиги: —"
	listLabel.TextColor3 = COLORS.muted
	listLabel.TextSize = 12
	listLabel.Font = Enum.Font.GothamMedium
	listLabel.TextXAlignment = Enum.TextXAlignment.Left
	listLabel.TextWrapped = true

	local function refreshUI()
		ui.aimEnabled.Set(cfg.aim.enabled)
		ui.aimKey.Set(cfg.aim.key)
		ui.aimFov.Set(cfg.aim.fov)
		ui.aimSmooth.Set(cfg.aim.smooth)
		ui.aimDistance.Set(cfg.aim.distance)
		ui.aimTeam.Set(cfg.aim.teamCheck)
		ui.aimWall.Set(cfg.aim.wallCheck)
		ui.aimPart.SetByValue(cfg.aim.part)
		ui.aimPriority.SetByValue(cfg.aim.priority)
		ui.aimShowFov.Set(cfg.aim.showFov)
		ui.aimFovColor.SetByValue(cfg.aim.fovColor)
		ui.aimFovThickness.Set(cfg.aim.fovThickness)
		ui.aimFovTransparency.Set(cfg.aim.fovTransparency)
		ui.aimNoRecoil.Set(cfg.aim.noRecoil)
		ui.aimNoSpread.Set(cfg.aim.noSpread)
		ui.silentEnabled.Set(cfg.silent.enabled)
		ui.silentKey.Set(cfg.silent.key)
		ui.silentFov.Set(cfg.silent.fov)
		ui.silentDistance.Set(cfg.silent.distance)
		ui.silentTeam.Set(cfg.silent.teamCheck)
		ui.silentWall.Set(cfg.silent.wallCheck)
		ui.silentPart.SetByValue(cfg.silent.part)
		ui.silentPriority.SetByValue(cfg.silent.priority)
		ui.silentShowFov.Set(cfg.silent.showFov)
		ui.silentFovColor.SetByValue(cfg.silent.fovColor)
		ui.silentFovThickness.Set(cfg.silent.fovThickness)
		ui.silentFovTransparency.Set(cfg.silent.fovTransparency)
		ui.triggerEnabled.Set(cfg.trigger.enabled)
		ui.triggerKey.Set(cfg.trigger.key)
		ui.triggerDelay.Set(cfg.trigger.delay)
		ui.triggerFov.Set(cfg.trigger.fov)
		ui.espEnabled.Set(cfg.esp.enabled)
		ui.espTeam.Set(cfg.esp.teamCheck)
		ui.espName.Set(cfg.esp.showName)
		ui.espShowDistance.Set(cfg.esp.showDistance)
		ui.espHealth.Set(cfg.esp.showHealth)
		ui.espDistance.Set(cfg.esp.distance)
		ui.espColor.SetByValue(cfg.esp.color)
		ui.espTracers.Set(cfg.esp.showTracers)
		ui.espTracerColor.SetByValue(cfg.esp.tracerColor)
		ui.espTracerThickness.Set(cfg.esp.tracerThickness)
		ui.espChams.Set(cfg.esp.chams)
		ui.espChamsColor.SetByValue(cfg.esp.chamsColor)
		ui.espChamsOpacity.Set(cfg.esp.chamsOpacity)
		ui.skinEnabled.Set(cfg.skin.enabled)
		ui.skinWeapon.SetByValue(cfg.skin.weaponSkin)
		ui.skinCharacter.SetByValue(cfg.skin.characterSkin)
	end

	local canSaveFs = type(writefile) == "function" and type(readfile) == "function"
	local CONFIG_FILE = "lithiumus_bloxstrike_configs.json"
	local configs = {}

	local function loadConfigStore()
		configs = {}
		if not canSaveFs then
			return
		end
		local okRead, raw = pcall(function()
			if type(isfile) == "function" and not isfile(CONFIG_FILE) then
				return nil
			end
			return readfile(CONFIG_FILE)
		end)
		if not okRead or type(raw) ~= "string" then
			return
		end
		local okDecode, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if okDecode and type(data) == "table" then
			configs = data
		end
	end

	local function persistConfigs()
		if not canSaveFs then
			return
		end
		local okEncode, raw = pcall(function()
			return HttpService:JSONEncode(configs)
		end)
		if okEncode and type(raw) == "string" then
			pcall(writefile, CONFIG_FILE, raw)
		end
	end

	local function plainCopy(v)
		local t = typeof(v)
		if t == "Color3" then
			return { __color = { math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5) } }
		elseif t == "table" then
			local out = {}
			for k, vv in pairs(v) do
				out[k] = plainCopy(vv)
			end
			return out
		end
		return v
	end

	local function deepCopy(v)
		if type(v) == "table" then
			local out = {}
			for k, vv in pairs(v) do
				out[k] = deepCopy(vv)
			end
			return out
		end
		return v
	end

	local function decodeColor(v, fallback)
		if typeof(v) == "Color3" then
			return v
		end
		if type(v) == "table" and type(v.__color) == "table" then
			local c = v.__color
			return Color3.fromRGB(
				math.clamp(math.floor(tonumber(c[1]) or 0), 0, 255),
				math.clamp(math.floor(tonumber(c[2]) or 0), 0, 255),
				math.clamp(math.floor(tonumber(c[3]) or 0), 0, 255)
			)
		end
		return fallback
	end

	local function mergeCfg(target, source, fallback)
		for k, defVal in pairs(fallback) do
			local srcVal = type(source) == "table" and source[k] or nil
			if type(defVal) == "table" then
				if type(srcVal) == "table" and type(target[k]) == "table" then
					mergeCfg(target[k], srcVal, defVal)
				else
					target[k] = deepCopy(defVal)
				end
			elseif typeof(defVal) == "Color3" then
				target[k] = decodeColor(srcVal, defVal)
			elseif srcVal ~= nil and type(srcVal) == type(defVal) then
				target[k] = srcVal
			else
				target[k] = defVal
			end
		end
	end

	local function defaultCfg()
		return {
			aim = {
				enabled = false, key = "MouseButton2", fov = 140, smooth = 8, distance = 500,
				teamCheck = true, wallCheck = false, part = "Head", priority = "fov", noRecoil = false, noSpread = false,
				showFov = true, fovColor = Color3.fromRGB(255, 255, 255), fovThickness = 2, fovTransparency = 50,
			},
			silent = {
				enabled = false, key = "MouseButton1", fov = 140, distance = 500,
				teamCheck = true, wallCheck = true, part = "Head", priority = "fov",
				showFov = true, fovColor = Color3.fromRGB(255, 150, 60), fovThickness = 2, fovTransparency = 50,
			},
			trigger = { enabled = false, key = "MouseButton2", delay = 40, fov = 10 },
			esp = {
				enabled = false, teamCheck = true, showName = true, showDistance = true, showHealth = true,
				distance = 1000, color = Color3.fromRGB(255, 80, 80),
				showTracers = false, tracerColor = Color3.fromRGB(255, 255, 255), tracerThickness = 2,
				chams = false, chamsColor = Color3.fromRGB(255, 80, 80), chamsOpacity = 75,
			},
			skin = { enabled = false, weaponSkin = 1, characterSkin = 1 },
		}
	end

	local function applyCfgData(data)
		mergeCfg(cfg, data, defaultCfg())
		refreshUI()
		if not cfg.esp.enabled then
			clearESP()
		end
		applyAllSkins()
	end

	local function getConfigName()
		local name = configNameBox.Value() or ""
		name = name:match("^%s*(.-)%s*$")
		if name == "" then
			name = "default"
		end
		return name
	end

	local function updateConfigList()
		local names = {}
		for name in pairs(configs) do
			table.insert(names, tostring(name))
		end
		table.sort(names)
		if #names == 0 then
			listLabel.Text = "Сохранённые конфиги: —"
		else
			listLabel.Text = "Сохранённые конфиги: " .. table.concat(names, ", ")
		end
	end

	local function saveConfig()
		local name = getConfigName()
		configs[name] = plainCopy(cfg)
		persistConfigs()
		updateConfigList()
		statusLabel.Text = "Сохранено: " .. name
	end

	local function loadConfig()
		local name = getConfigName()
		local data = configs[name]
		if type(data) ~= "table" then
			statusLabel.Text = "Конфиг не найден: " .. name
			return
		end
		applyCfgData(data)
		statusLabel.Text = "Загружено: " .. name
	end

	local function deleteConfig()
		local name = getConfigName()
		if configs[name] == nil then
			statusLabel.Text = "Конфиг не найден: " .. name
			return
		end
		configs[name] = nil
		persistConfigs()
		updateConfigList()
		statusLabel.Text = "Удалён: " .. name
	end

	local function resetConfig()
		applyCfgData(defaultCfg())
		statusLabel.Text = "Настройки сброшены"
	end

	createButton(sections.config, "Сохранить конфиг", saveConfig)
	createButton(sections.config, "Загрузить конфиг", loadConfig)
	createButton(sections.config, "Удалить конфиг", deleteConfig)
	createButton(sections.config, "Сбросить настройки", resetConfig)

	loadConfigStore()
	updateConfigList()

	local function updateCircle(circle, stroke, opts, active)
		local show = active and opts.showFov
		circle.Visible = show
		if show then
			circle.Size = UDim2.fromOffset(opts.fov * 2, opts.fov * 2)
			stroke.Color = opts.fovColor
			stroke.Thickness = opts.fovThickness
			stroke.Transparency = math.clamp(opts.fovTransparency, 0, 100) / 100
		end
	end

	table.insert(conns, RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		aimApplied = false
		if camera then
			updateCircle(aimCircle, aimStroke, cfg.aim, cfg.aim.enabled)
			updateCircle(silentCircle, silentStroke, cfg.silent, cfg.silent.enabled)
			if cfg.aim.enabled then
				aimTouchButton.Visible = isMobile
				if touchAimActive or isBindPressed(cfg.aim.key) then
					local target = findTarget(camera, cfg.aim)
					if target then
						local targetCF = CFrame.lookAt(camera.CFrame.Position, target.Position)
						local alpha = math.clamp(cfg.aim.smooth * dt, 0, 1)
						camera.CFrame = camera.CFrame:Lerp(targetCF, alpha)
						aimApplied = true
					end
				end
			else
				aimTouchButton.Visible = false
			end
			if cfg.silent.enabled and isSilentActive() then
				silentTarget = findTarget(camera, cfg.silent)
			else
				silentTarget = nil
			end
			triggerCooldown -= dt
			if cfg.trigger.enabled and triggerCooldown <= 0 and isBindPressed(cfg.trigger.key) then
				local trigOpts = {
					fov = cfg.trigger.fov,
					distance = cfg.aim.distance,
					teamCheck = cfg.aim.teamCheck,
					wallCheck = cfg.aim.wallCheck,
					part = cfg.aim.part,
					priority = cfg.aim.priority,
				}
				local t = findTarget(camera, trigOpts)
				if t and VIM then
					triggerCooldown = math.max(cfg.trigger.delay, 10) / 1000
					pcall(function()
						VIM:SendMouseButtonEvent(0, 0, 0, true, game, 1)
					end)
					task.delay(0.03, function()
						if VIM then
							pcall(function()
								VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1)
							end)
						end
					end)
				end
			end
		else
			silentTarget = nil
		end
		gameFnScanTimer += dt
		if gameFnScanTimer >= 2 then
			gameFnScanTimer = 0
			if not callCast or not callPerf then
				installGameHooks()
			end
		end
		if cfg.esp.enabled then
			updateESP()
		end
		updatePreview()
		skinTimer += dt
		if skinTimer >= 1 then
			skinTimer = 0
			if cfg.skin.enabled or next(skinOriginals) ~= nil then
				applyAllSkins()
			end
		end
	end))

	table.insert(conns, player.CharacterAdded:Connect(function(char)
		char:WaitForChild("Humanoid", 5)
		if controller.active then
			task.delay(0.3, refreshPreview)
		end
	end))

	local recoilGuard = createRecoilGuard("LithiumusRecoilBloxStrike", cfg, function()
		return aimApplied
	end)

	controller.stop = function()
		if not controller.active then
			return
		end
		controller.active = false
		for _, conn in ipairs(conns) do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(conns)
		for _, control in ipairs(controls) do
			if control.Destroy then
				control.Destroy()
			end
		end
		table.clear(controls)
		clearESP()
		restoreAllSkins()
		if recoilGuard then
			recoilGuard.Destroy()
		end
		silentTarget = nil
		uninstallHooks()
		uninstallGameHooks()
		touchAimActive = false
		aimInput = nil
		aimCircle:Destroy()
		silentCircle:Destroy()
		aimTouchButton:Destroy()
		if previewModel then
			previewModel:Destroy()
		end
		if settingsRoot then
			settingsRoot:Destroy()
		end
	end

	selectTab("aim")
	return controller
end
]====],
}

local function readGameSource(name)
	if type(getgenv) == "function" then
		local env = getgenv()
		local sources = env and env.LITHIUMUS_SOURCES
		if type(sources) == "table" and type(sources[name]) == "string" and #sources[name] > 100 then
			return stripBom(sources[name]), "getgenv"
		end
	end
	local embedded = EMBEDDED_SOURCES[name]
	if type(embedded) == "string" and #embedded > 100 then
		return embedded, "embedded"
	end
	local files = GAME_FILES[name]
	if files and type(readfile) == "function" then
		for _, path in ipairs(files) do
			local data = readGameFile(path)
			if data then
				return data, path
			end
		end
	end
	local url = GAME_URLS[name]
	if type(url) == "string" and url ~= "" and type(game.HttpGet) == "function" then
		local ok, data = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(data) == "string" and #data > 100 then
			data = stripBom(data)
			if type(writefile) == "function" and files and files[1] then
				pcall(writefile, files[1], data)
			end
			return data, url
		end
	end
	return nil, nil
end

local function makeGameCtx()
	return {
		container = content,
		screenGui = screenGui,
		isMobile = isMobile,
		colors = COLORS,
		colorOptions = COLOR_OPTIONS,
		weaponSkins = WEAPON_SKINS,
		characterSkins = CHARACTER_SKINS,
		ui = {
			addCorner = addCorner,
			addStroke = addStroke,
			addGradient = addGradient,
			createToggle = createToggle,
			createSlider = createSlider,
			createCycle = createCycle,
			createKeybind = createKeybind,
			createButton = createButton,
			createTextBox = createTextBox,
			createRecoilGuard = createRecoilGuard,
		},
	}
end

local function showLaunchError(text)
	launchErrorLabel.Text = text
	launchErrorLabel.Visible = true
	if type(warn) == "function" then
		warn("[lithiumus] " .. tostring(text))
	end
end

local function clearLaunchError()
	launchErrorLabel.Visible = false
	launchErrorLabel.Text = ""
end

local function launchGame(name)
	if type(loadstring) ~= "function" then
		return nil, "executor не поддерживает loadstring"
	end
	local source = readGameSource(name)
	if not source then
		local files = GAME_FILES[name]
		local hint = files and files[1] or ("lithiumus-" .. string.lower(tostring(name)) .. ".lua")
		return nil, "Скрипт для " .. tostring(name) .. " не найден. Положите " .. hint .. " в workspace исполнителя или задайте URL в LITHIUMUS_GAME_URLS."
	end
	local chunk, compileErr = loadstring(source, "=lithiumus-" .. string.lower(tostring(name)))
	if not chunk then
		return nil, "Ошибка компиляции " .. tostring(name) .. ": " .. tostring(compileErr)
	end
	local okChunk, startFn = pcall(chunk)
	if not okChunk then
		return nil, "Ошибка скрипта " .. tostring(name) .. ": " .. tostring(startFn)
	end
	if type(startFn) ~= "function" then
		return nil, "Скрипт " .. tostring(name) .. " не вернул функцию запуска"
	end
	local okStart, controller = pcall(startFn, makeGameCtx())
	if not okStart then
		return nil, "Ошибка модуля " .. tostring(name) .. ": " .. tostring(controller)
	end
	if type(controller) ~= "table" or type(controller.stop) ~= "function" then
		return nil, "Скрипт " .. tostring(name) .. " не вернул контроллер"
	end
	return controller
end

local modeIntro = {
	Defusal = {
		title = "Defusal",
		desc = "Aim, Silent Aim, ESP, скинченджер и конфиги для игры Defusal. Нажмите «Запустить» слева — хаб сам проверит, что вы в Defusal.",
		features = "• Aim — wall check, хитбоксы, FOV-кружок\n• Silent Aim — Mouse.Hit / Mouse.X,Y / Raycast, обнуление разброса и отдачи оружия (атрибуты ReplicatedStorage.Weapons)\n• ESP — 2D-бокс, tracers, chams, превью персонажа\n• Скины оружия и персонажа\n• Конфиги: сохранить / загрузить",
	},
	BloxStrike = {
		title = "BloxStrike",
		desc = "Aim, Silent Aim, Trigger bot, ESP с превью модели, скинченджер и конфиги для BloxStrike. Нажмите «Запустить» слева — хаб сам проверит, что вы в BloxStrike.",
		features = "• Aim — wall check, хитбоксы, приоритет, FOV-кружок\n• Silent Aim — хуки castThroughDistance и _performRaycast (обнуление spread), Mouse.Hit / Raycast\n• Trigger bot — авто-выстрел по цели\n• ESP — 2D-бокс, tracers, chams, модель справа\n• Скины оружия и персонажа\n• Конфиги: сохранить / загрузить",
	},
}

local function updateIntroForMode(name)
	local info = modeIntro[name] or modeIntro.Defusal
	introTitle.Text = info.title
	introDesc.Text = info.desc
	if introFeatures then
		introFeatures.Text = info.features
	end
end

local function paintModeTabs()
	defusalTab.BackgroundColor3 = selectedMode == "Defusal" and COLORS.accent or COLORS.panel
	blockstrikeTab.BackgroundColor3 = selectedMode == "BloxStrike" and COLORS.accent or COLORS.panel
end

local function selectMode(name)
	if activeMode and activeMode ~= name then
		local old = controllers[activeMode]
		if old and old.active then
			old.stop()
		end
		controllers[activeMode] = nil
		activeMode = nil
	end
	selectedMode = name
	paintModeTabs()
	launchButton.Visible = true
	clearLaunchError()
	local c = controllers[name]
	if c and c.active then
		launchButton.Text = "Остановить"
	else
		launchButton.Text = "Запустить"
		updateIntroForMode(name)
		showIntro()
	end
end

defusalTab.MouseButton1Click:Connect(function()
	selectMode("Defusal")
end)

blockstrikeTab.MouseButton1Click:Connect(function()
	selectMode("BloxStrike")
end)

launchButton.MouseButton1Click:Connect(function()
	local name = selectedMode
	if not name then
		return
	end
	local c = controllers[name]
	if c and c.active then
		c.stop()
		controllers[name] = nil
		if activeMode == name then
			activeMode = nil
		end
		launchButton.Text = "Запустить"
		updateIntroForMode(name)
		showIntro()
		return
	end
	if activeMode and activeMode ~= name then
		local old = controllers[activeMode]
		if old and old.active then
			old.stop()
		end
		controllers[activeMode] = nil
		activeMode = nil
	end
	if not isCorrectPlace(name) then
		launchButton.Text = "Запустить"
		updateIntroForMode(name)
		showIntro()
		showLaunchError("Скрипт " .. tostring(name) .. " не запущен: вы не в игре " .. tostring(name) .. " (PlaceId " .. tostring(game and game.PlaceId) .. ").")
		return
	end
	local launched, launchErr = launchGame(name)
	if not launched then
		launchButton.Text = "Запустить"
		updateIntroForMode(name)
		showIntro()
		showLaunchError(launchErr)
		return
	end
	c = launched
	controllers[name] = c
	activeMode = name
	launchButton.Text = "Остановить"
	clearLaunchError()
	hideIntro()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setOpen(not isOpen)
	end
end)

local dragging = false
local dragStart
local startPos

header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not dragging then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

paintModeTabs()
launchButton.Visible = true
updateIntroForMode("Defusal")
showIntro()
setOpen(false)

local introScreen = Instance.new("ScreenGui")
introScreen.Name = "lithiumusIntro"
introScreen.ResetOnSpawn = false
introScreen.IgnoreGuiInset = true
introScreen.DisplayOrder = 100
introScreen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
introScreen.Parent = screenGui.Parent

local introGroup = Instance.new("CanvasGroup")
introGroup.Name = "Intro"
introGroup.Parent = introScreen
introGroup.Size = UDim2.new(1, 0, 1, 0)
introGroup.BackgroundColor3 = COLORS.bg
introGroup.BackgroundTransparency = 0
introGroup.BorderSizePixel = 0
introGroup.GroupTransparency = 0
addGradient(introGroup, Color3.fromRGB(24, 26, 48), Color3.fromRGB(8, 9, 16), 90)

local introGlow = Instance.new("Frame")
introGlow.Parent = introGroup
introGlow.AnchorPoint = Vector2.new(0.5, 0.5)
introGlow.Position = UDim2.new(0.5, 0, 0.44, 0)
introGlow.Size = UDim2.fromOffset(560, 560)
introGlow.BackgroundColor3 = COLORS.accent
introGlow.BackgroundTransparency = 0.9
introGlow.BorderSizePixel = 0
introGlow.ZIndex = 2
addCorner(introGlow, UDim.new(1, 0))

local introCenter = Instance.new("Frame")
introCenter.Parent = introGroup
introCenter.AnchorPoint = Vector2.new(0.5, 0.5)
introCenter.Position = UDim2.new(0.5, 0, 0.5, 0)
introCenter.Size = UDim2.fromOffset(420, 230)
introCenter.BackgroundTransparency = 1
introCenter.ZIndex = 3

local introScale = Instance.new("UIScale")
introScale.Parent = introCenter
introScale.Scale = 0.8

local introLogo = Instance.new("TextLabel")
introLogo.Parent = introCenter
introLogo.AnchorPoint = Vector2.new(0.5, 0.5)
introLogo.Position = UDim2.new(0.5, 0, 0, 30)
introLogo.Size = UDim2.new(1, 0, 0, 62)
introLogo.BackgroundTransparency = 1
introLogo.Text = "lithiumus"
introLogo.TextColor3 = COLORS.text
introLogo.TextSize = 52
introLogo.Font = Enum.Font.GothamBlack
introLogo.TextTransparency = 1
introLogo.ZIndex = 4
addGradient(introLogo, COLORS.accent, COLORS.accent2, 0)

local introLine = Instance.new("Frame")
introLine.Parent = introCenter
introLine.AnchorPoint = Vector2.new(0.5, 0.5)
introLine.Position = UDim2.new(0.5, 0, 0, 78)
introLine.Size = UDim2.fromOffset(0, 3)
introLine.BackgroundColor3 = COLORS.accent
introLine.BorderSizePixel = 0
introLine.ZIndex = 4
addCorner(introLine, UDim.new(1, 0))
addGradient(introLine, COLORS.accent, COLORS.accent2, 0)

local introTag = Instance.new("TextLabel")
introTag.Parent = introCenter
introTag.AnchorPoint = Vector2.new(0.5, 0.5)
introTag.Position = UDim2.new(0.5, 0, 0, 100)
introTag.Size = UDim2.new(1, 0, 0, 18)
introTag.BackgroundTransparency = 1
introTag.Text = "DEFUSAL  •  AIM  •  SILENT  •  ESP"
introTag.TextColor3 = COLORS.muted
introTag.TextSize = 12
introTag.Font = Enum.Font.GothamBold
introTag.TextTransparency = 1
introTag.ZIndex = 4

local introBarBg = Instance.new("Frame")
introBarBg.Parent = introCenter
introBarBg.AnchorPoint = Vector2.new(0.5, 0.5)
introBarBg.Position = UDim2.new(0.5, 0, 0, 150)
introBarBg.Size = UDim2.fromOffset(260, 4)
introBarBg.BackgroundColor3 = COLORS.stroke
introBarBg.BackgroundTransparency = 1
introBarBg.BorderSizePixel = 0
introBarBg.ZIndex = 4
addCorner(introBarBg, UDim.new(1, 0))

local introBarFill = Instance.new("Frame")
introBarFill.Parent = introBarBg
introBarFill.Size = UDim2.new(0, 0, 1, 0)
introBarFill.BackgroundColor3 = COLORS.accent
introBarFill.BackgroundTransparency = 1
introBarFill.BorderSizePixel = 0
introBarFill.ZIndex = 5
addCorner(introBarFill, UDim.new(1, 0))
addGradient(introBarFill, COLORS.accent, COLORS.accent2, 0)

local introHint = Instance.new("TextLabel")
introHint.Parent = introGroup
introHint.AnchorPoint = Vector2.new(0.5, 1)
introHint.Position = UDim2.new(0.5, 0, 1, -26)
introHint.Size = UDim2.fromOffset(300, 18)
introHint.BackgroundTransparency = 1
introHint.Text = "нажмите, чтобы пропустить"
introHint.TextColor3 = COLORS.muted
introHint.TextSize = 11
introHint.Font = Enum.Font.GothamMedium
introHint.TextTransparency = 1
introHint.ZIndex = 4

local introSkip = Instance.new("TextButton")
introSkip.Parent = introGroup
introSkip.Size = UDim2.new(1, 0, 1, 0)
introSkip.BackgroundTransparency = 1
introSkip.Text = ""
introSkip.AutoButtonColor = false
introSkip.ZIndex = 10

local introFinished = false
local introInputConn = nil

local function finishIntro()
	if introFinished then
		return
	end
	introFinished = true
	if introInputConn then
		introInputConn:Disconnect()
		introInputConn = nil
	end
	setOpen(true)
	local fade = TweenService:Create(introGroup, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
	fade:Play()
	fade.Completed:Connect(function()
		introScreen:Destroy()
	end)
end

introSkip.MouseButton1Click:Connect(finishIntro)

introInputConn = UserInputService.InputBegan:Connect(function(input)
	if introFinished then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Keyboard then
		finishIntro()
	end
end)

task.spawn(function()
	task.wait(0.15)
	TweenService:Create(introScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(introLogo, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
	TweenService:Create(introLine, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(190, 3) }):Play()
	task.wait(0.2)
	TweenService:Create(introTag, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	TweenService:Create(introBarBg, TweenInfo.new(0.25), { BackgroundTransparency = 0.3 }):Play()
	TweenService:Create(introBarFill, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(introBarFill, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Size = UDim2.new(1, 0, 1, 0) }):Play()
	TweenService:Create(introHint, TweenInfo.new(0.35), { TextTransparency = 0.4 }):Play()
	task.wait(1.45)
	finishIntro()
end)
