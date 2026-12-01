-- Runs the game: lobby -> round in the ship -> results -> back to the lobby.
--
-- How a round works:
--   1. Everyone in the lobby is sent to the ship and given a crew role.
--   2. After a short head start, the keys wake up and start hunting.
--   3. The crew must repair 3 generators. That powers the escape pod.
--   4. Anyone who reaches the escape pod escapes. Anyone a key catches is out.
--   5. If time runs out, the ship falls into Jupiter and everyone left is lost.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Crew = require(ReplicatedStorage.Shared.Crew)
local Logs = require(ReplicatedStorage.Shared.Logs)
local KeyMonster = require(script.Parent.KeyMonster)
local CrewOutfits = require(script.Parent.CrewOutfits)

local RoundManager = {}

type Participant = {
	character: Model,
	label: string,
	crewName: string,
	status: "alive" | "caught" | "escaped",
}

-- Shared state the players' screens read from (see src/client)
local gameState = Instance.new("Folder")
gameState.Name = "GameState"
gameState:SetAttribute("Phase", "Lobby")
gameState:SetAttribute("Status", "Loading...")
gameState:SetAttribute("TimeLeft", 0)
gameState:SetAttribute("Generators", 0)
gameState:SetAttribute("GeneratorsNeeded", 3)
gameState.Parent = ReplicatedStorage

-- Lets the server pop up messages on players' screens
local notify = Instance.new("RemoteEvent")
notify.Name = "Notify"
notify.Parent = ReplicatedStorage

local function setStatus(text: string, timeLeft: number?)
	gameState:SetAttribute("Status", text)
	gameState:SetAttribute("TimeLeft", timeLeft or 0)
end

local function announce(text: string, color: Color3?)
	notify:FireAllClients("message", { text = text, color = color })
end

function RoundManager.start(map: any)
	Players.RespawnTime = Config.RESPAWN_TIME

	local participants: { [Player]: Participant } = {}
	local inRound = false
	local podOpen = false
	local generatorsFixed = 0
	local removeKeys: { () -> () } = {}

	local keysFolder = Instance.new("Folder")
	keysFolder.Name = "Keys"
	keysFolder.Parent = workspace:FindFirstChild("JupiterMap") or workspace

	local function setLights(color: Color3)
		for _, light in map.lights do
			light.Color = color
			local lamp = light.Parent :: BasePart
			lamp.Color = color
		end
	end

	local function countStatus(status: string): number
		local count = 0
		for _, info in participants do
			if info.status == status then
				count += 1
			end
		end
		return count
	end

	local function getTargets(): { Model }
		local list = {}
		for _, info in participants do
			if info.status == "alive" and info.character.Parent then
				table.insert(list, info.character)
			end
		end
		return list
	end

	local function onCatch(character: Model)
		local player = Players:GetPlayerFromCharacter(character)
		local info = player and participants[player]
		if not player or not info or info.status ~= "alive" then
			return
		end
		info.status = "caught"
		notify:FireClient(player, "caught", {})
		announce(info.label .. " was caught by the keys!", Color3.fromRGB(255, 80, 80))
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end

	-- Generators
	local function resetGenerators()
		generatorsFixed = 0
		gameState:SetAttribute("Generators", 0)
		gameState:SetAttribute("GeneratorsNeeded", #map.generators)
		for _, gen in map.generators do
			gen.core.Color = Color3.fromRGB(255, 40, 40)
			gen.light.Color = gen.core.Color
			gen.prompt.ObjectText = "Broken Generator"
			gen.prompt.HoldDuration = Config.GENERATOR_HOLD_TIME
			gen.prompt.Enabled = false
			gen.fixed = false
		end
	end

	local function openPod()
		podOpen = true
		map.podDoor.Transparency = 0.85
		map.podDoor.CanCollide = false
		map.podDoor.Color = Color3.fromRGB(40, 255, 90)
		setLights(Color3.fromRGB(200, 230, 255))
		announce("POWER RESTORED! The escape pod is open. RUN to the Pod Bay!", Color3.fromRGB(80, 255, 120))
	end

	local function closePod()
		podOpen = false
		map.podDoor.Transparency = 0
		map.podDoor.CanCollide = true
		map.podDoor.Color = Color3.fromRGB(200, 30, 30)
	end

	for _, gen in map.generators do
		gen.prompt.Triggered:Connect(function(player)
			local info = participants[player]
			if not inRound or gen.fixed or not info or info.status ~= "alive" then
				return
			end
			gen.fixed = true
			gen.prompt.Enabled = false
			gen.prompt.ObjectText = "Generator Online"
			gen.core.Color = Color3.fromRGB(40, 255, 90)
			gen.light.Color = gen.core.Color
			generatorsFixed += 1
			gameState:SetAttribute("Generators", generatorsFixed)
			announce(
				info.label .. " fixed a generator! (" .. generatorsFixed .. "/" .. #map.generators .. ")",
				Color3.fromRGB(120, 220, 255)
			)
			if generatorsFixed >= #map.generators then
				openPod()
			end
		end)
	end

	-- Black box recordings can be listened to any time
	for _, prompt in map.logPrompts do
		prompt.Triggered:Connect(function(player)
			local index = prompt:GetAttribute("LogIndex")
			local log = Logs[index]
			if log then
				notify:FireClient(player, "log", log)
			end
		end)
	end

	-- Escape pod
	map.podZone.Touched:Connect(function(hit)
		if not inRound or not podOpen then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		local info = player and participants[player]
		if not player or not info or info.status ~= "alive" then
			return
		end
		info.status = "escaped"
		character:PivotTo(map.lobbyCFrame + Vector3.new(math.random(-8, 8), 2, math.random(-8, 8)))
		notify:FireClient(player, "escaped", {})
		announce(info.label .. " made it to the escape pod!", Color3.fromRGB(80, 255, 120))
	end)

	-- If someone dies some other way, or leaves, they're out of the round
	Players.PlayerRemoving:Connect(function(player)
		participants[player] = nil
	end)

	local function startRound()
		participants = {}
		resetGenerators()
		closePod()
		setLights(Color3.fromRGB(255, 80, 70))

		-- Shuffle the crew so everyone gets a random role each round
		local roles = table.clone(Crew)
		for i = #roles, 2, -1 do
			local j = math.random(1, i)
			roles[i], roles[j] = roles[j], roles[i]
		end

		local used: { [string]: number } = {}
		local index = 0
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if character and humanoid and humanoid.Health > 0 then
				index += 1
				local crew = roles[((index - 1) % #roles) + 1]
				used[crew.name] = (used[crew.name] or 0) + 1
				local label = crew.name
				if used[crew.name] > 1 then
					label = crew.name .. " " .. used[crew.name]
				end

				CrewOutfits.apply(character, crew, label)
				local spawnSpot = map.crewSpawns[((index - 1) % #map.crewSpawns) + 1]
				local lift = 3 * ((crew.scale or 1) - 1)
				character:PivotTo(spawnSpot + Vector3.new(0, lift, 0))

				local info: Participant = {
					character = character,
					label = label,
					crewName = crew.name,
					status = "alive",
				}
				participants[player] = info
				humanoid.Died:Connect(function()
					if info.status == "alive" then
						info.status = "caught"
					end
				end)
				notify:FireClient(player, "role", { name = label, title = crew.title })
			end
		end
	end

	local function spawnKeys()
		local playerCount = 0
		for _ in participants do
			playerCount += 1
		end
		local count = math.min(Config.KEYS_MAX, Config.KEYS_BASE + math.floor(playerCount / Config.KEYS_PER_PLAYERS))
		for i = 1, count do
			local spot = map.keySpawns[((i - 1) % #map.keySpawns) + 1]
			table.insert(removeKeys, KeyMonster.spawn(keysFolder, spot, map.patrolPoints, getTargets, onCatch))
		end
		announce("The keys are awake...", Color3.fromRGB(255, 200, 40))
	end

	local function clearKeys()
		for _, remove in removeKeys do
			remove()
		end
		removeKeys = {}
	end

	local function showResults()
		local escaped = {}
		for _, info in participants do
			if info.status == "escaped" then
				table.insert(escaped, info)
			end
		end

		local text
		if #escaped == 0 then
			text = "Nobody made it. The black box is all that's left."
		elseif #escaped == 1 then
			text = escaped[1].label .. " is the LONE SURVIVOR!"
			if escaped[1].crewName == "Cheese" then
				text ..= " Of course it was Cheese."
			end
		else
			local names = {}
			for _, info in escaped do
				table.insert(names, info.label)
			end
			text = #escaped .. " crew escaped: " .. table.concat(names, ", ")
		end
		gameState:SetAttribute("Phase", "Results")
		setStatus(text)
		announce(text, Color3.fromRGB(255, 220, 120))
	end

	-- The main loop. It runs forever.
	resetGenerators()
	while true do
		-- LOBBY
		inRound = false
		gameState:SetAttribute("Phase", "Lobby")
		while #Players:GetPlayers() < Config.MIN_PLAYERS do
			setStatus("Waiting for crew...")
			task.wait(1)
		end
		for t = Config.INTERMISSION, 1, -1 do
			setStatus("Mission launches in", t)
			task.wait(1)
		end

		-- ROUND
		startRound()
		if next(participants) == nil then
			continue -- nobody was ready (everyone still respawning), try again
		end
		inRound = true
		gameState:SetAttribute("Phase", "Round")
		announce("WARNING: Ship falling toward Jupiter. Fix 3 generators!", Color3.fromRGB(255, 120, 60))

		for t = Config.GRACE_TIME, 1, -1 do
			setStatus("Keys wake up in", t)
			task.wait(1)
		end
		for _, gen in map.generators do
			gen.prompt.Enabled = true
		end
		spawnKeys()

		local timeLeft = Config.ROUND_TIME
		while timeLeft > 0 and countStatus("alive") > 0 do
			local goal = if podOpen then "Get to the ESCAPE POD!" else "Fix the generators!"
			setStatus(goal, timeLeft)
			task.wait(1)
			timeLeft -= 1
		end

		-- Time's up: whoever is still on board goes down with the ship
		if timeLeft <= 0 then
			announce("The ship fell into Jupiter...", Color3.fromRGB(255, 140, 60))
			for player, info in participants do
				if info.status == "alive" then
					info.status = "caught"
					local humanoid = info.character:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid.Health = 0
					end
					notify:FireClient(player, "lost", {})
				end
			end
		end

		inRound = false
		clearKeys()
		for _, gen in map.generators do
			gen.prompt.Enabled = false
		end

		-- RESULTS
		showResults()
		task.wait(Config.RESULTS_TIME)

		-- Fresh characters for everyone (takes off crew outfits)
		for _, player in Players:GetPlayers() do
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
		closePod()
		setLights(Color3.fromRGB(255, 80, 70))
		task.wait(2)
	end
end

return RoundManager
