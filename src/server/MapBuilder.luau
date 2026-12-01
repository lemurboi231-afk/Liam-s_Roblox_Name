-- Builds the whole map out of code: the lobby, the spaceship, and Jupiter.
-- Nothing here needs to be built by hand in Studio.
--
-- Top view of the ship (X goes left/right, Z goes up/down):
--
--   +----------+-----------+-----------+----------+
--   |          |    LAB    |  POD BAY  |          |
--   |  ENGINE  +---[ ]-----+---[#]-----+  BRIDGE  |
--   |   ROOM   [  MAIN CORRIDOR          ]  (window)
--   |          +---[ ]-----+---[ ]-----+          |
--   |          | QUARTERS  [ ]  CARGO  |          |
--   +----------+-----------+-----------+----------+
--
-- [ ] is a doorway, [#] is the locked escape pod door.

local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

local MapBuilder = {}

local WALL_HEIGHT = 14
local WALL_THICK = 1
local LOBBY_POS = Vector3.new(0, 150, 260)

local HULL = Color3.fromRGB(120, 125, 135)
local FLOOR = Color3.fromRGB(70, 72, 80)
local TRIM = Color3.fromRGB(255, 190, 40)

local function makePart(props: { [string]: any }): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.Metal
	-- Shape first (so balls keep their size), Parent last (so the part is finished before it appears)
	if props.Shape then
		part.Shape = props.Shape
	end
	for key, value in props do
		if key ~= "Parent" and key ~= "Shape" then
			(part :: any)[key] = value
		end
	end
	part.Parent = props.Parent
	return part
end

-- A wall along the X direction at a fixed Z, from x1 to x2, with gaps cut out for doors.
-- gaps is a list of {from, to} pairs.
local function wallAlongX(parent: Instance, z: number, x1: number, x2: number, gaps: { { number } }, props: any?)
	local cursor = x1
	local pieces = {}
	table.sort(gaps, function(a, b)
		return a[1] < b[1]
	end)
	for _, gap in gaps do
		table.insert(pieces, { cursor, gap[1] })
		cursor = gap[2]
	end
	table.insert(pieces, { cursor, x2 })
	for _, piece in pieces do
		local length = piece[2] - piece[1]
		if length > 0.05 then
			local wall = makePart({
				Name = "Wall",
				Size = Vector3.new(length, WALL_HEIGHT, WALL_THICK),
				Position = Vector3.new((piece[1] + piece[2]) / 2, WALL_HEIGHT / 2, z),
				Color = HULL,
				Parent = parent,
			})
			if props then
				for key, value in props do
					(wall :: any)[key] = value
				end
			end
		end
	end
end

-- Same as above but along the Z direction at a fixed X.
local function wallAlongZ(parent: Instance, x: number, z1: number, z2: number, gaps: { { number } }, props: any?)
	local cursor = z1
	local pieces = {}
	table.sort(gaps, function(a, b)
		return a[1] < b[1]
	end)
	for _, gap in gaps do
		table.insert(pieces, { cursor, gap[1] })
		cursor = gap[2]
	end
	table.insert(pieces, { cursor, z2 })
	for _, piece in pieces do
		local length = piece[2] - piece[1]
		if length > 0.05 then
			local wall = makePart({
				Name = "Wall",
				Size = Vector3.new(WALL_THICK, WALL_HEIGHT, length),
				Position = Vector3.new(x, WALL_HEIGHT / 2, (piece[1] + piece[2]) / 2),
				Color = HULL,
				Parent = parent,
			})
			if props then
				for key, value in props do
					(wall :: any)[key] = value
				end
			end
		end
	end
end

local function makeSign(parent: Instance, text: string, cframe: CFrame, size: Vector3, color: Color3?)
	local sign = makePart({
		Name = "Sign",
		Size = size,
		CFrame = cframe,
		Color = Color3.fromRGB(20, 20, 25),
		CanCollide = false,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = color or TRIM
	label.Parent = gui
	return sign
end

local function makeLamp(parent: Instance, position: Vector3, lights: { PointLight })
	local lamp = makePart({
		Name = "Lamp",
		Size = Vector3.new(4, 0.4, 4),
		Position = position,
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 80, 70),
		CanCollide = false,
		Parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Range = 26
	light.Brightness = 1.6
	light.Color = Color3.fromRGB(255, 80, 70)
	light.Shadows = true
	light.Parent = lamp
	table.insert(lights, light)
end

local function makeGenerator(parent: Instance, name: string, position: Vector3)
	local model = Instance.new("Model")
	model.Name = name
	local base = makePart({
		Name = "Base",
		Size = Vector3.new(6, 6, 4),
		Position = position + Vector3.new(0, 3, 0),
		Color = Color3.fromRGB(50, 52, 58),
		Parent = model,
	})
	local core = makePart({
		Name = "Core",
		Size = Vector3.new(4, 2, 0.4),
		Position = position + Vector3.new(0, 4, 2.1), -- glowing side faces +Z
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 40, 40),
		CanCollide = false,
		Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Color = core.Color
	light.Range = 12
	light.Parent = core

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Repair"
	prompt.ObjectText = "Broken Generator"
	prompt.HoldDuration = 4
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	model.PrimaryPart = base
	model.Parent = parent
	return { model = model, core = core, light = light, prompt = prompt }
end

local function makeLogTerminal(parent: Instance, index: number, position: Vector3, facing: number)
	local terminal = makePart({
		Name = "BlackBox" .. index,
		Size = Vector3.new(2.5, 3, 1.5),
		CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, math.rad(facing), 0),
		Color = Color3.fromRGB(255, 120, 0), -- black boxes are actually orange!
		Parent = parent,
	})
	local blink = Instance.new("PointLight")
	blink.Color = Color3.fromRGB(255, 140, 0)
	blink.Range = 8
	blink.Parent = terminal

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Listen"
	prompt.ObjectText = "Black Box Recording"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = terminal
	prompt:SetAttribute("LogIndex", index)
	return prompt
end

-- Gets the default Baseplate and SpawnLocation out of the way while the game runs.
-- This only happens during Play, so your saved place is not changed.
local function clearTemplateStuff()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate.Parent = ServerStorage
		print("[Jupiter] Moved the Baseplate out of the way (only while playing).")
	end
	for _, thing in workspace:GetDescendants() do
		if thing:IsA("SpawnLocation") then
			thing.Enabled = false -- players should only spawn in our lobby
		end
	end
end

local function buildSpace(map: Instance)
	Lighting.ClockTime = 0
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(40, 40, 55)
	Lighting.OutdoorAmbient = Color3.fromRGB(60, 60, 80)
	Lighting.GlobalShadows = true

	local jupiter = makePart({
		Name = "Jupiter",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2000, 2000, 2000),
		Position = Vector3.new(1900, 150, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(214, 160, 110),
		CanCollide = false,
		CastShadow = false,
		Parent = map,
	})
	-- The Great Red Spot
	makePart({
		Name = "RedSpot",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(220, 140, 220),
		Position = jupiter.Position + Vector3.new(-960, -150, 220),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(190, 80, 50),
		CanCollide = false,
		CastShadow = false,
		Parent = map,
	})
end

local function buildLobby(map: Instance)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = map

	makePart({
		Name = "Floor",
		Size = Vector3.new(70, 2, 70),
		Position = LOBBY_POS - Vector3.new(0, 1, 0),
		Color = Color3.fromRGB(200, 200, 210),
		Material = Enum.Material.DiamondPlate,
		Parent = lobby,
	})
	-- see-through railings so nobody falls off
	local railings = {
		{ Vector3.new(0, 4, 35), Vector3.new(70, 8, 1) },
		{ Vector3.new(0, 4, -35), Vector3.new(70, 8, 1) },
		{ Vector3.new(35, 4, 0), Vector3.new(1, 8, 70) },
		{ Vector3.new(-35, 4, 0), Vector3.new(1, 8, 70) },
	}
	for _, info in railings do
		makePart({
			Name = "Railing",
			Size = info[2],
			Position = LOBBY_POS + info[1],
			Transparency = 0.6,
			Material = Enum.Material.Glass,
			Color = Color3.fromRGB(150, 200, 255),
			Parent = lobby,
		})
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = LOBBY_POS + Vector3.new(0, 0.5, 0)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = TRIM
	spawn.Material = Enum.Material.Neon
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = lobby

	makeSign(
		lobby,
		"JUPITER MISSION 2011",
		CFrame.new(LOBBY_POS + Vector3.new(0, 12, -34)) * CFrame.Angles(0, math.pi, 0),
		Vector3.new(40, 8, 0.5)
	)
	makeSign(
		lobby,
		"Fix 3 generators. Reach the escape pod. DON'T let the keys catch you.",
		CFrame.new(LOBBY_POS + Vector3.new(0, 5.5, -34)) * CFrame.Angles(0, math.pi, 0),
		Vector3.new(40, 3, 0.5),
		Color3.fromRGB(255, 255, 255)
	)
end

local function buildShip(map: Instance)
	local ship = Instance.new("Folder")
	ship.Name = "Ship"
	ship.Parent = map

	local result = {
		lights = {} :: { PointLight },
		generators = {},
		logPrompts = {},
	}

	-- Floor and ceiling
	makePart({
		Name = "Floor",
		Size = Vector3.new(202, 2, 82),
		Position = Vector3.new(0, -1, 0),
		Color = FLOOR,
		Material = Enum.Material.DiamondPlate,
		Parent = ship,
	})
	makePart({
		Name = "Ceiling",
		Size = Vector3.new(202, 1, 82),
		Position = Vector3.new(0, WALL_HEIGHT + 0.5, 0),
		Color = Color3.fromRGB(45, 47, 52),
		Parent = ship,
	})

	-- Outer hull (the bridge end at x = 100 is a big window looking at Jupiter)
	wallAlongX(ship, -40, -100, 100, {})
	wallAlongX(ship, 40, -100, 100, {})
	wallAlongZ(ship, -100, -40, 40, {})
	wallAlongZ(ship, 100, -40, 40, {}, {
		Name = "Window",
		Material = Enum.Material.Glass,
		Transparency = 0.5,
		Color = Color3.fromRGB(150, 200, 255),
	})

	-- Inner walls
	wallAlongZ(ship, -60, -40, 40, { { -6, 6 }, { 24, 32 } }) -- engine room doors
	wallAlongZ(ship, 60, -40, 40, { { -6, 6 }, { -32, -24 } }) -- bridge doors
	wallAlongX(ship, -8, -60, 60, { { -34, -26 }, { 26, 34 } }) -- lab and pod bay doors
	wallAlongX(ship, 8, -60, 60, { { -34, -26 }, { 26, 34 } }) -- quarters and cargo doors
	wallAlongZ(ship, 0, -40, -8, {}) -- lab | pod bay
	wallAlongZ(ship, 0, 8, 40, { { 20, 28 } }) -- quarters | cargo, with a shortcut door

	-- The locked escape pod door
	local podDoor = makePart({
		Name = "PodDoor",
		Size = Vector3.new(8, WALL_HEIGHT, 1.4),
		Position = Vector3.new(30, WALL_HEIGHT / 2, -8),
		Color = Color3.fromRGB(200, 30, 30),
		Material = Enum.Material.Neon,
		Parent = ship,
	})
	result.podDoor = podDoor

	-- Room signs
	local signs = {
		{ "ENGINE ROOM", Vector3.new(-59.4, 11.5, 0), 90 },
		{ "BRIDGE", Vector3.new(59.4, 11.5, 0), -90 },
		{ "LAB", Vector3.new(-30, 11.5, -7.4), 0 },
		{ "ESCAPE POD", Vector3.new(30, 11.5, -7.4), 0 },
		{ "QUARTERS", Vector3.new(-30, 11.5, 7.4), 180 },
		{ "CARGO", Vector3.new(30, 11.5, 7.4), 180 },
	}
	for _, info in signs do
		-- signs face into the corridor
		makeSign(ship, info[1], CFrame.new(info[2]) * CFrame.Angles(0, math.rad(info[3] + 180), 0), Vector3.new(10, 2, 0.3))
	end

	-- Lights
	local lampSpots = {
		Vector3.new(-80, 0, -20), Vector3.new(-80, 0, 20), -- engine
		Vector3.new(80, 0, -20), Vector3.new(80, 0, 20), -- bridge
		Vector3.new(-30, 0, -24), Vector3.new(30, 0, -24), -- lab, pod bay
		Vector3.new(-30, 0, 24), Vector3.new(30, 0, 24), -- quarters, cargo
		Vector3.new(-40, 0, 0), Vector3.new(0, 0, 0), Vector3.new(40, 0, 0), -- corridor
	}
	for _, spot in lampSpots do
		makeLamp(ship, spot + Vector3.new(0, WALL_HEIGHT - 0.2, 0), result.lights)
	end

	-- Props so rooms aren't empty (and give you things to run around)
	local function crate(position: Vector3, size: Vector3)
		makePart({
			Name = "Crate",
			Size = size,
			Position = position + Vector3.new(0, size.Y / 2, 0),
			Color = Color3.fromRGB(140, 110, 70),
			Material = Enum.Material.WoodPlanks,
			Parent = ship,
		})
	end
	crate(Vector3.new(15, 0, 30), Vector3.new(6, 6, 6))
	crate(Vector3.new(45, 0, 18), Vector3.new(8, 5, 5))
	crate(Vector3.new(50, 0, 30), Vector3.new(5, 8, 5))
	crate(Vector3.new(-70, 0, -10), Vector3.new(4, 4, 8))
	crate(Vector3.new(-48, 0, -30), Vector3.new(6, 3, 10)) -- lab table
	crate(Vector3.new(-12, 0, -18), Vector3.new(6, 3, 10)) -- lab table
	-- bunks in quarters
	for i = 0, 2 do
		crate(Vector3.new(-54 + i * 14, 0, 37), Vector3.new(8, 2, 4))
	end
	-- bridge control desk
	makePart({
		Name = "ControlDesk",
		Size = Vector3.new(4, 3, 30),
		Position = Vector3.new(92, 1.5, 0),
		Color = Color3.fromRGB(40, 40, 50),
		Parent = ship,
	})

	-- Generators to repair
	result.generators = {
		makeGenerator(ship, "Generator A", Vector3.new(-90, 0, -30)),
		makeGenerator(ship, "Generator B", Vector3.new(-30, 0, -36)),
		makeGenerator(ship, "Generator C", Vector3.new(30, 0, 36)),
	}
	-- turn the generator in cargo so its glowing side faces the room
	result.generators[3].model:PivotTo(result.generators[3].model:GetPivot() * CFrame.Angles(0, math.pi, 0))

	-- Escape pod
	local pod = makePart({
		Name = "EscapePod",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(14, 14, 14),
		Position = Vector3.new(30, 5, -30),
		Color = Color3.fromRGB(230, 230, 235),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = ship,
	})
	local podZone = makePart({
		Name = "PodZone",
		Size = Vector3.new(14, 10, 14),
		Position = pod.Position,
		Transparency = 1,
		CanCollide = false,
		Parent = ship,
	})
	result.podZone = podZone

	-- Black box recordings
	local logSpots = {
		{ Vector3.new(-20, 0, 34), 0 },
		{ Vector3.new(-75, 0, 34), 0 },
		{ Vector3.new(-40, 0, -14), 180 },
		{ Vector3.new(88, 0, 30), 90 },
		{ Vector3.new(10, 0, -34), 0 },
		{ Vector3.new(5, 0, 14), 0 },
	}
	for i, spot in logSpots do
		table.insert(result.logPrompts, makeLogTerminal(ship, i, spot[1], spot[2]))
	end

	-- Where players start each round (in the crew quarters)
	result.crewSpawns = {}
	for i = 0, 5 do
		table.insert(result.crewSpawns, CFrame.new(-50 + i * 7, 4, 24))
	end

	-- Where keys come from: the far ends of the ship
	result.keySpawns = {
		Vector3.new(-80, 3, 0),
		Vector3.new(80, 3, 0),
		Vector3.new(-80, 3, 25),
		Vector3.new(80, 3, -25),
		Vector3.new(-30, 3, -25),
		Vector3.new(30, 3, 25),
	}

	-- Spots keys wander between when they don't see anyone
	result.patrolPoints = {
		Vector3.new(-80, 3, -20), Vector3.new(-80, 3, 20),
		Vector3.new(80, 3, -20), Vector3.new(80, 3, 20),
		Vector3.new(-30, 3, -24), Vector3.new(30, 3, -24),
		Vector3.new(-30, 3, 24), Vector3.new(30, 3, 24),
		Vector3.new(-40, 3, 0), Vector3.new(0, 3, 0), Vector3.new(40, 3, 0),
	}

	return result
end

-- Builds everything and returns the important pieces so other scripts can use them.
function MapBuilder.build()
	local old = workspace:FindFirstChild("JupiterMap")
	if old then
		old:Destroy()
	end

	clearTemplateStuff()

	local map = Instance.new("Folder")
	map.Name = "JupiterMap"
	map.Parent = workspace

	buildSpace(map)
	buildLobby(map)
	local ship = buildShip(map)
	ship.lobbyCFrame = CFrame.new(LOBBY_POS + Vector3.new(0, 4, 0))
	return ship
end

return MapBuilder
