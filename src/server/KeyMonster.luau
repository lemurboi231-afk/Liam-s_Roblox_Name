-- The keys: living, golden keys with glowing red eyes that hunt the crew.
-- Each key uses PathfindingService to find its way around walls to you.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local KeyMonster = {}

local GOLD = Color3.fromRGB(212, 170, 40)
local EYE = Color3.fromRGB(255, 20, 20)

local function addPart(model: Model, root: BasePart, props: { [string]: any }, offset: CFrame)
	local part = Instance.new("Part")
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	part.Material = Enum.Material.Metal
	part.Color = GOLD
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(part :: any)[key] = value
	end
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

-- Builds one key model standing at the given position.
local function buildKeyModel(position: Vector3): (Model, Humanoid, BasePart)
	local model = Instance.new("Model")
	model.Name = "Key"

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(position)
	root.Parent = model

	-- The shaft (the long part of the key)
	addPart(model, root, { Name = "Shaft", Size = Vector3.new(0.9, 5, 0.9) }, CFrame.new(0, -0.3, 0))
	-- The teeth at the bottom (the part that goes in a lock)
	addPart(model, root, { Name = "Tooth1", Size = Vector3.new(1.4, 0.6, 0.7) }, CFrame.new(0.9, -2.2, 0))
	addPart(model, root, { Name = "Tooth2", Size = Vector3.new(1, 0.6, 0.7) }, CFrame.new(0.7, -1.2, 0))
	-- The round top of the key: this is its "face"
	addPart(model, root, {
		Name = "KeyHead",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, 4.6, 4.6),
	}, CFrame.new(0, 4.3, 0) * CFrame.Angles(0, math.rad(90), 0))
	-- The hole in a key's head, which looks like a creepy open mouth here
	addPart(model, root, {
		Name = "Mouth",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 1.4, 1.4),
		Color = Color3.fromRGB(10, 5, 5),
	}, CFrame.new(0, 3.4, 0) * CFrame.Angles(0, math.rad(90), 0))
	-- Glowing eyes
	for _, x in { -0.8, 0.8 } do
		local eye = addPart(model, root, {
			Name = "Eye",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.7, 0.7, 0.7),
			Material = Enum.Material.Neon,
			Color = EYE,
		}, CFrame.new(x, 4.9, -0.45))
		if x > 0 then
			local glow = Instance.new("PointLight")
			glow.Color = EYE
			glow.Range = 14
			glow.Brightness = 3
			glow.Parent = eye
		end
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 2
	humanoid.WalkSpeed = Config.KEY_WANDER_SPEED
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false -- keys don't have necks
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid.Parent = model

	model.PrimaryPart = root
	return model, humanoid, root
end

-- Spawns a key and starts its brain.
--   getTargets() must return a list of characters the key is allowed to hunt.
--   onCatch(character) is called when the key catches someone.
-- Returns a function that removes the key.
function KeyMonster.spawn(
	parent: Instance,
	position: Vector3,
	patrolPoints: { Vector3 },
	getTargets: () -> { Model },
	onCatch: (Model) -> ()
): () -> ()
	local model, humanoid, root = buildKeyModel(position)
	model.Parent = parent
	root:SetNetworkOwner(nil) -- the server controls the key, so it moves smoothly for everyone

	local alive = true
	local path = PathfindingService:CreatePath({
		AgentRadius = 2.5,
		AgentHeight = 10,
		AgentCanJump = false,
	})

	local waypoints: { PathWaypoint } = {}
	local waypointIndex = 1
	local lastPathTime = 0
	local lastGoal: Vector3? = nil
	local wanderGoal: Vector3? = nil

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	-- Can the key see this character with nothing in the way?
	local function canSee(character: Model): boolean
		local targetRoot = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not targetRoot then
			return false
		end
		rayParams.FilterDescendantsInstances = { model, character }
		local direction = targetRoot.Position - root.Position
		return workspace:Raycast(root.Position, direction, rayParams) == nil
	end

	local function findTarget(): (Model?, number)
		local best, bestDistance = nil, math.huge
		for _, character in getTargets() do
			local targetRoot = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local targetHumanoid = character:FindFirstChildOfClass("Humanoid")
			if targetRoot and targetHumanoid and targetHumanoid.Health > 0 then
				local distance = (targetRoot.Position - root.Position).Magnitude
				if distance < bestDistance and distance <= Config.KEY_SEE_RANGE then
					best, bestDistance = character, distance
				end
			end
		end
		return best, bestDistance
	end

	local function planPath(goal: Vector3)
		local ok = pcall(function()
			path:ComputeAsync(root.Position, goal)
		end)
		lastPathTime = os.clock()
		lastGoal = goal
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = path:GetWaypoints()
			waypointIndex = 2 -- waypoint 1 is where we already are
		else
			waypoints = {}
		end
	end

	local function followPath()
		local waypoint = waypoints[waypointIndex]
		if not waypoint then
			return false
		end
		local flat = Vector3.new(waypoint.Position.X - root.Position.X, 0, waypoint.Position.Z - root.Position.Z)
		if flat.Magnitude < 3 then
			waypointIndex += 1
			waypoint = waypoints[waypointIndex]
			if not waypoint then
				return false
			end
		end
		humanoid:MoveTo(waypoint.Position)
		return true
	end

	task.spawn(function()
		while alive and model.Parent do
			local target, distance = findTarget()
			if target then
				wanderGoal = nil
				humanoid.WalkSpeed = Config.KEY_CHASE_SPEED
				local targetRoot = target:FindFirstChild("HumanoidRootPart") :: BasePart
				local flat = Vector3.new(targetRoot.Position.X - root.Position.X, 0, targetRoot.Position.Z - root.Position.Z)

				if flat.Magnitude <= Config.KEY_CATCH_RANGE then
					onCatch(target)
				elseif distance < 30 and canSee(target) then
					-- Close and nothing in the way: run straight at them
					waypoints = {}
					humanoid:MoveTo(targetRoot.Position)
				else
					-- Use pathfinding to get around walls. Re-plan often since the player moves.
					local sinceLastPlan = os.clock() - lastPathTime
					if sinceLastPlan > 0.6 or (#waypoints == 0 and sinceLastPlan > 0.25) then
						planPath(targetRoot.Position)
					end
					followPath()
				end
			else
				-- Nobody in sight: wander around the ship
				humanoid.WalkSpeed = Config.KEY_WANDER_SPEED
				local reached = wanderGoal and (Vector3.new(wanderGoal.X, 0, wanderGoal.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude < 4
				if not wanderGoal or reached or #waypoints == 0 or lastGoal ~= wanderGoal then
					if not wanderGoal or reached then
						wanderGoal = patrolPoints[math.random(1, #patrolPoints)]
					end
					planPath(wanderGoal :: Vector3)
				end
				if not followPath() then
					wanderGoal = nil
				end
			end
			task.wait(0.1)
		end
	end)

	return function()
		alive = false
		model:Destroy()
	end
end

return KeyMonster
