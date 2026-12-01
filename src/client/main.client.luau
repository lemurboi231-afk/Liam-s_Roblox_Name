-- This script runs on each player's own computer. It draws the screen stuff (the HUD):
-- the status bar at the top, pop-up messages, black box logs, and the scary red
-- glow when a key is close.
-- It shows up in Studio under StarterPlayer > StarterPlayerScripts > Client > main.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local gameState = ReplicatedStorage:WaitForChild("GameState")
local notify = ReplicatedStorage:WaitForChild("Notify") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "JupiterHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function makeLabel(props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.TextStrokeTransparency = 0.4
	for key, value in props do
		(label :: any)[key] = value
	end
	return label
end

-- Red "danger" tint over the screen when a key is close. Sits behind everything else.
local danger = Instance.new("Frame")
danger.Name = "Danger"
danger.Size = UDim2.fromScale(1, 1)
danger.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
danger.BackgroundTransparency = 1
danger.BorderSizePixel = 0
danger.Parent = gui

-- Top status bar
local bar = Instance.new("Frame")
bar.Name = "StatusBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 44)
bar.Size = UDim2.fromOffset(420, 58)
bar.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
bar.BackgroundTransparency = 0.25
bar.Parent = gui
Instance.new("UICorner").Parent = bar

local statusLabel = makeLabel({
	Position = UDim2.fromOffset(12, 4),
	Size = UDim2.new(1, -24, 0, 30),
	Text = "",
	Parent = bar,
})
local infoLabel = makeLabel({
	Position = UDim2.fromOffset(12, 34),
	Size = UDim2.new(1, -24, 0, 18),
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.fromRGB(255, 200, 60),
	Parent = bar,
})

local function formatTime(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function refreshBar()
	local status = gameState:GetAttribute("Status") or ""
	local timeLeft = gameState:GetAttribute("TimeLeft") or 0
	local phase = gameState:GetAttribute("Phase")
	if timeLeft > 0 then
		statusLabel.Text = status .. "  " .. formatTime(timeLeft)
	else
		statusLabel.Text = status
	end
	if phase == "Round" then
		infoLabel.Text = string.format(
			"Generators %d / %d",
			gameState:GetAttribute("Generators") or 0,
			gameState:GetAttribute("GeneratorsNeeded") or 3
		)
	elseif phase == "Lobby" then
		infoLabel.Text = "JUPITER MISSION 2011"
	else
		infoLabel.Text = ""
	end
end
gameState.AttributeChanged:Connect(refreshBar)
refreshBar()

-- Pop-up messages in the middle of the screen
local feed = Instance.new("Frame")
feed.Name = "Feed"
feed.BackgroundTransparency = 1
feed.AnchorPoint = Vector2.new(0.5, 0)
feed.Position = UDim2.new(0.5, 0, 0, 112)
feed.Size = UDim2.fromOffset(620, 200)
feed.Parent = gui
local feedLayout = Instance.new("UIListLayout")
feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
feedLayout.Padding = UDim.new(0, 4)
feedLayout.Parent = feed

local function showMessage(text: string, color: Color3?)
	local label = makeLabel({
		Size = UDim2.fromOffset(620, 28),
		Text = text,
		TextColor3 = color or Color3.new(1, 1, 1),
		Parent = feed,
	})
	task.delay(4, function()
		local fade = TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		label:Destroy()
	end)
end

-- Big full-screen flash (for getting caught, escaping, etc.)
local function bigFlash(text: string, color: Color3, seconds: number)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.ZIndex = 10
	frame.Parent = gui
	makeLabel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.2),
		Text = text,
		Font = Enum.Font.GothamBlack,
		ZIndex = 11,
		Parent = frame,
	})
	task.delay(seconds, function()
		local fade = TweenService:Create(frame, TweenInfo.new(0.8), { BackgroundTransparency = 1 })
		fade:Play()
		for _, child in frame:GetChildren() do
			if child:IsA("TextLabel") then
				TweenService:Create(child, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end
		fade.Completed:Wait()
		frame:Destroy()
	end)
end

-- Black box log reader
local logPanel = Instance.new("Frame")
logPanel.Name = "BlackBox"
logPanel.AnchorPoint = Vector2.new(0.5, 0.5)
logPanel.Position = UDim2.fromScale(0.5, 0.55)
logPanel.Size = UDim2.fromOffset(460, 240)
logPanel.BackgroundColor3 = Color3.fromRGB(20, 14, 8)
logPanel.Visible = false
logPanel.ZIndex = 5
logPanel.Parent = gui
Instance.new("UICorner").Parent = logPanel
local logStroke = Instance.new("UIStroke")
logStroke.Color = Color3.fromRGB(255, 130, 0)
logStroke.Thickness = 2
logStroke.Parent = logPanel

local logTitle = makeLabel({
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -32, 0, 30),
	TextColor3 = Color3.fromRGB(255, 150, 0),
	Font = Enum.Font.Code,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 6,
	Parent = logPanel,
})
local logText = makeLabel({
	Position = UDim2.fromOffset(16, 48),
	Size = UDim2.new(1, -32, 1, -100),
	TextScaled = false,
	TextSize = 18,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Code,
	TextColor3 = Color3.fromRGB(230, 220, 200),
	ZIndex = 6,
	Parent = logPanel,
})
local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(0.5, 1)
closeButton.Position = UDim2.new(0.5, 0, 1, -10)
closeButton.Size = UDim2.fromOffset(120, 32)
closeButton.BackgroundColor3 = Color3.fromRGB(255, 130, 0)
closeButton.Text = "Close"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 18
closeButton.ZIndex = 6
closeButton.Parent = logPanel
Instance.new("UICorner").Parent = closeButton
closeButton.Activated:Connect(function()
	logPanel.Visible = false
end)

local typingId = 0
local function showLog(log: { title: string, text: string })
	logPanel.Visible = true
	logTitle.Text = "> " .. log.title
	-- type the text out letter by letter, like an old recording
	typingId += 1
	local myId = typingId
	for i = 1, #log.text do
		if myId ~= typingId or not logPanel.Visible then
			return
		end
		logText.Text = string.sub(log.text, 1, i)
		task.wait(0.02)
	end
end

notify.OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "message" then
		showMessage(data.text, data.color)
	elseif kind == "role" then
		bigFlash("You are " .. string.upper(data.name) .. "\n" .. data.title, Color3.fromRGB(10, 10, 30), 2.5)
	elseif kind == "log" then
		task.spawn(showLog, data)
	elseif kind == "caught" then
		logPanel.Visible = false
		bigFlash("THE KEYS GOT YOU", Color3.fromRGB(150, 0, 0), 2)
	elseif kind == "escaped" then
		bigFlash("YOU ESCAPED!", Color3.fromRGB(0, 120, 50), 2.5)
	elseif kind == "lost" then
		bigFlash("LOST TO JUPITER", Color3.fromRGB(160, 80, 20), 2.5)
	end
end)

-- Make the screen pulse red when a key is near you
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local map = workspace:FindFirstChild("JupiterMap")
	local keys = map and map:FindFirstChild("Keys")
	local nearest = math.huge
	if root and keys then
		for _, key in keys:GetChildren() do
			local keyRoot = key:FindFirstChild("HumanoidRootPart") :: BasePart?
			if keyRoot then
				nearest = math.min(nearest, (keyRoot.Position - root.Position).Magnitude)
			end
		end
	end
	local closeness = math.clamp(1 - nearest / 35, 0, 1)
	local pulse = 0.75 + 0.25 * math.sin(os.clock() * (4 + closeness * 10))
	danger.BackgroundTransparency = 1 - closeness * 0.4 * pulse
end)
