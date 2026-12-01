-- Dresses a player's character up as one of the crew from Shared/Crew.
-- Everything is made from colored parts, so no outside assets are needed.

local CrewOutfits = {}

local TORSO = { UpperTorso = true, LowerTorso = true, Torso = true }
local ARMS = {
	LeftUpperArm = true, LeftLowerArm = true, RightUpperArm = true, RightLowerArm = true,
	["Left Arm"] = true, ["Right Arm"] = true,
}
local HANDS = { LeftHand = true, RightHand = true }
local LEGS = {
	LeftUpperLeg = true, LeftLowerLeg = true, RightUpperLeg = true, RightLowerLeg = true,
	["Left Leg"] = true, ["Right Leg"] = true,
}
local FEET = { LeftFoot = true, RightFoot = true }

local function weldTo(head: BasePart, part: BasePart, offset: CFrame)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = head.Parent
end

local function addHat(head: BasePart, kind: string, color: Color3)
	local s = head.Size
	if kind == "cap" then
		local top = Instance.new("Part")
		top.Name = "CrewCap"
		top.Shape = Enum.PartType.Cylinder
		top.Size = Vector3.new(s.Y * 0.35, s.X * 1.1, s.X * 1.1)
		top.Color = color
		weldTo(head, top, CFrame.new(0, s.Y * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)))
		local brim = Instance.new("Part")
		brim.Name = "CrewCapBrim"
		brim.Size = Vector3.new(s.X * 0.9, s.Y * 0.08, s.Z * 0.6)
		brim.Color = Color3.new(0.1, 0.1, 0.1)
		weldTo(head, brim, CFrame.new(0, s.Y * 0.38, -s.Z * 0.65))
	elseif kind == "beanie" then
		local beanie = Instance.new("Part")
		beanie.Name = "CrewBeanie"
		beanie.Shape = Enum.PartType.Ball
		beanie.Size = Vector3.new(s.X * 1.15, s.X * 1.15, s.X * 1.15)
		beanie.Color = color
		weldTo(head, beanie, CFrame.new(0, s.Y * 0.35, 0))
	elseif kind == "headset" then
		local band = Instance.new("Part")
		band.Name = "CrewHeadsetBand"
		band.Size = Vector3.new(s.X * 1.15, s.Y * 0.12, s.Z * 0.2)
		band.Color = color
		weldTo(head, band, CFrame.new(0, s.Y * 0.55, 0))
		for _, side in { -1, 1 } do
			local cup = Instance.new("Part")
			cup.Name = "CrewHeadsetCup"
			cup.Shape = Enum.PartType.Cylinder
			cup.Size = Vector3.new(s.X * 0.15, s.Y * 0.5, s.Y * 0.5)
			cup.Color = color
			weldTo(head, cup, CFrame.new(side * s.X * 0.55, 0, 0))
		end
	elseif kind == "goggles" then
		local goggles = Instance.new("Part")
		goggles.Name = "CrewGoggles"
		goggles.Size = Vector3.new(s.X * 1.05, s.Y * 0.22, s.Z * 1.05)
		goggles.Material = Enum.Material.Neon
		goggles.Color = color
		weldTo(head, goggles, CFrame.new(0, s.Y * 0.12, 0))
	elseif kind == "helmet" then
		local helmet = Instance.new("Part")
		helmet.Name = "CrewHelmet"
		helmet.Shape = Enum.PartType.Ball
		helmet.Size = Vector3.new(s.X * 1.6, s.X * 1.6, s.X * 1.6)
		helmet.Material = Enum.Material.Glass
		helmet.Transparency = 0.6
		helmet.Color = color
		weldTo(head, helmet, CFrame.new())
	end
end

local function addShirtText(torso: BasePart, face: Enum.NormalId, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "CrewShirtText"
	gui.Face = face
	gui.Parent = torso
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
end

local function addNametag(head: BasePart, crew: any, label: string)
	local tag = Instance.new("BillboardGui")
	tag.Name = "CrewNametag"
	tag.Size = UDim2.fromScale(6, 1.6)
	tag.StudsOffset = Vector3.new(0, head.Size.Y + 1.2, 0)
	tag.MaxDistance = 80
	tag.Parent = head

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(1, 0.62)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = label
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextColor3 = crew.shirt:Lerp(Color3.new(1, 1, 1), 0.35)
	nameLabel.TextStrokeTransparency = 0
	nameLabel.Parent = tag

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Position = UDim2.fromScale(0, 0.62)
	titleLabel.Size = UDim2.fromScale(1, 0.38)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = crew.title
	titleLabel.TextScaled = true
	titleLabel.Font = Enum.Font.GothamMedium
	titleLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
	titleLabel.TextStrokeTransparency = 0.2
	titleLabel.Parent = tag
end

-- Dresses up the character. label is the name to show (like "Fast" or "Fast 2").
function CrewOutfits.apply(character: Model, crew: any, label: string)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head") :: BasePart?
	if not humanoid or not head then
		return
	end

	-- Take off the player's own clothes and accessories so everyone wears the crew uniform.
	-- Hair stays, unless the crew member is bald or wears a hat that covers it.
	local hatCoversHair = crew.hat == "cap" or crew.hat == "beanie" or crew.hat == "helmet"
	for _, thing in character:GetChildren() do
		if thing:IsA("Shirt") or thing:IsA("Pants") or thing:IsA("ShirtGraphic") or thing:IsA("BodyColors") then
			thing:Destroy()
		elseif thing:IsA("Accessory") then
			local isHair = thing.AccessoryType == Enum.AccessoryType.Hair
			if not isHair or crew.bald or hatCoversHair then
				thing:Destroy()
			end
		end
	end

	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			local name = part.Name
			if TORSO[name] or ARMS[name] then
				part.Color = crew.shirt
			elseif LEGS[name] then
				part.Color = crew.pants
			elseif FEET[name] then
				part.Color = Color3.fromRGB(25, 25, 25)
			elseif HANDS[name] or name == "Head" then
				part.Color = crew.skin
			end
			if TORSO[name] and name ~= "LowerTorso" then
				addShirtText(part, Enum.NormalId.Front, string.upper(crew.name))
				if crew.number then
					addShirtText(part, Enum.NormalId.Back, crew.number)
				end
			end
		end
	end

	if crew.hat and crew.hat ~= "none" then
		addHat(head, crew.hat, crew.hatColor or crew.shirt)
	end

	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	addNametag(head, crew, label)
	humanoid.WalkSpeed = crew.speed or 16

	if crew.scale and crew.scale ~= 1 then
		character:ScaleTo(crew.scale)
	end
end

return CrewOutfits
