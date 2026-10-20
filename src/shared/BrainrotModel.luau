--!strict
-- Builds a goofy brainrot character out of plain parts: a body, googly eyes, arms, legs, sneakers and a
-- topper. Every part is welded to an invisible anchored Root, so moving Root moves the whole character.
-- The model's local -Z is its face.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

export type Built = {
	model: Model,
	root: BasePart,
	body: BasePart,
	priceLabel: TextLabel,
}

type ShapeInfo = {
	partType: Enum.PartType,
	size: Vector3,
	rotation: CFrame,
	width: number,
	height: number,
	eyeZ: number, -- how far forward the face surface is at eye height
	mouthZ: number,
}

local SHAPES: { [Catalog.BodyShape]: ShapeInfo } = {
	Block = {
		partType = Enum.PartType.Block,
		size = Vector3.new(2.6, 2.6, 2.2),
		rotation = CFrame.identity,
		width = 2.6,
		height = 2.6,
		eyeZ = -1.1,
		mouthZ = -1.15,
	},
	Ball = {
		partType = Enum.PartType.Ball,
		size = Vector3.new(2.8, 2.8, 2.8),
		rotation = CFrame.identity,
		width = 2.8,
		height = 2.8,
		eyeZ = -1.27,
		mouthZ = -1.33,
	},
	Tall = {
		partType = Enum.PartType.Block,
		size = Vector3.new(2.1, 3.8, 2),
		rotation = CFrame.identity,
		width = 2.1,
		height = 3.8,
		eyeZ = -1,
		mouthZ = -1.05,
	},
	Wide = {
		partType = Enum.PartType.Block,
		size = Vector3.new(3.8, 2, 2.2),
		rotation = CFrame.identity,
		width = 3.8,
		height = 2,
		eyeZ = -1.1,
		mouthZ = -1.15,
	},
	Cylinder = {
		partType = Enum.PartType.Cylinder,
		size = Vector3.new(3, 2.4, 2.4), -- cylinders run along X, so it's rotated upright below
		rotation = CFrame.Angles(0, 0, math.rad(90)),
		width = 2.4,
		height = 3,
		eyeZ = -1.09,
		mouthZ = -1.22,
	},
}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(20, 20, 20)
local FLOOR_Y = -0.5 -- Root is 1 stud tall and sits on the floor

local BrainrotModel = {}

local function newPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = true
	part.Parent = model
	return part
end

local function ball(model: Model, name: string, diameter: number, position: Vector3, color: Color3): Part
	local part = newPart(model, name, Vector3.one * diameter, CFrame.new(position), color)
	part.Shape = Enum.PartType.Ball
	return part
end

local function infoLabel(parent: Instance, order: number, height: number, color: Color3, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.fromScale(1, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = parent
	return label
end

-- Welds every part to Root so the whole model moves as one piece, and makes Root the PrimaryPart.
function BrainrotModel.weldToRoot(model: Model, root: BasePart)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = child
			weld.Parent = child
			child.Anchored = false
		end
	end
	model.PrimaryPart = root
end

local GOLD = Color3.fromRGB(255, 200, 40)

-- The multiplier and label for a mutation id ("golden" / "rainbow"), or 1 and nil for none.
function BrainrotModel.mutationInfo(mutation: string?): (number, string?)
	for _, info in Config.MUTATIONS do
		if info.id == mutation then
			return info.multiplier, info.label
		end
	end
	return 1, nil
end

function BrainrotModel.build(def: Catalog.BrainrotDef, mutation: string?): Built
	local multiplier, mutationLabel = BrainrotModel.mutationInfo(mutation)
	local rarity = Catalog.rarity(def.rarity)
	local s = rarity.scale
	local shape = SHAPES[def.body]

	local model = Instance.new("Model")
	model.Name = def.name
	model:SetAttribute("BrainrotId", def.id)
	model:SetAttribute("Mutation", mutation)

	local root = newPart(model, "Root", Vector3.one, CFrame.identity, WHITE)
	root.Transparency = 1

	-- Sneakers and legs
	for _, side in { -1, 1 } do
		local x = 0.7 * s * side
		newPart(model, "Sneaker", Vector3.new(0.9, 0.5, 1.3) * s, CFrame.new(x, FLOOR_Y + 0.25 * s, -0.15 * s), WHITE)
		newPart(model, "Leg", Vector3.new(0.5, 1.2, 0.5) * s, CFrame.new(x, FLOOR_Y + 1.1 * s, 0), def.accentColor)
	end

	-- Body
	local height = shape.height * s
	local bodyY = FLOOR_Y + 1.7 * s + height / 2
	local body = newPart(model, "Body", shape.size * s, CFrame.new(0, bodyY, 0) * shape.rotation, def.bodyColor)
	body.Shape = shape.partType

	-- Googly eyes and a mouth
	for _, side in { -1, 1 } do
		local x = 0.5 * s * side
		local y = bodyY + 0.3 * s
		ball(model, "Eye", 0.8 * s, Vector3.new(x, y, (shape.eyeZ + 0.15) * s), WHITE)
		ball(model, "Pupil", 0.35 * s, Vector3.new(x, y, (shape.eyeZ - 0.2) * s), BLACK)
	end
	newPart(model, "Mouth", Vector3.new(0.9, 0.18, 0.1) * s, CFrame.new(0, bodyY - 0.5 * s, shape.mouthZ * s), BLACK)

	-- Arms
	for _, side in { -1, 1 } do
		local x = (shape.width / 2 + 0.25) * s * side
		newPart(
			model,
			"Arm",
			Vector3.new(0.45, 1.5, 0.45) * s,
			CFrame.new(x, bodyY, 0) * CFrame.Angles(0, 0, math.rad(25) * side),
			def.accentColor
		)
	end

	-- Topper
	local bodyTop = bodyY + height / 2
	local topY = bodyTop
	local accentParts: { BasePart } = {}
	if def.top == "Ball" then
		table.insert(accentParts, ball(model, "Topper", 1.2 * s, Vector3.new(0, bodyTop + 0.5 * s, 0), def.accentColor))
		topY = bodyTop + 1.1 * s
	elseif def.top == "Hat" then
		table.insert(
			accentParts,
			newPart(model, "Brim", Vector3.new(2.6, 0.2, 2.6) * s, CFrame.new(0, bodyTop + 0.1 * s, 0), def.accentColor)
		)
		table.insert(
			accentParts,
			newPart(model, "Hat", Vector3.new(1.9, 0.9, 1.9) * s, CFrame.new(0, bodyTop + 0.65 * s, 0), def.accentColor)
		)
		topY = bodyTop + 1.1 * s
	elseif def.top == "Antenna" then
		local stick = newPart(
			model,
			"Antenna",
			Vector3.new(1.6, 0.2, 0.2) * s,
			CFrame.new(0, bodyTop + 0.8 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
			BLACK
		)
		stick.Shape = Enum.PartType.Cylinder
		table.insert(
			accentParts,
			ball(model, "AntennaTip", 0.6 * s, Vector3.new(0, bodyTop + 1.7 * s, 0), def.accentColor)
		)
		topY = bodyTop + 2 * s
	elseif def.top == "Halo" then
		-- A floating ring of glowing beads.
		for i = 0, 9 do
			local angle = i / 10 * math.pi * 2
			local bead = ball(
				model,
				"Halo",
				0.45 * s,
				Vector3.new(math.cos(angle) * 1.2 * s, bodyTop + 1.1 * s, math.sin(angle) * 1.2 * s),
				def.accentColor
			)
			table.insert(accentParts, bead)
		end
		topY = bodyTop + 1.5 * s
	elseif def.top == "Wings" then
		for _, side in { -1, 1 } do
			local wing = newPart(
				model,
				"Wing",
				Vector3.new(0.2, 1.9, 2.6) * s,
				CFrame.new((shape.width / 2 + 0.5) * s * side, bodyY + 0.5 * s, 0.7 * s)
					* CFrame.Angles(0, math.rad(25) * side, math.rad(-20) * side),
				def.accentColor
			)
			table.insert(accentParts, wing)
		end
	elseif def.top == "Crystals" then
		local spikes = { { 0, 0, 0 }, { -0.6, -15, 25 }, { 0.6, 15, -25 } }
		for _, spike in spikes do
			local crystal = newPart(
				model,
				"Crystal",
				Vector3.new(0.55, 1.7, 0.55) * s,
				CFrame.new(spike[1] * s, bodyTop + 0.7 * s, 0)
					* CFrame.Angles(math.rad(spike[2]), math.rad(45), math.rad(spike[3])),
				def.accentColor
			)
			table.insert(accentParts, crystal)
		end
		topY = bodyTop + 1.6 * s
	elseif def.top == "Lollipop" then
		-- A candy stick with a big round swirl facing forward.
		local stick = newPart(
			model,
			"LollipopStick",
			Vector3.new(1.4, 0.18, 0.18) * s,
			CFrame.new(0, bodyTop + 0.7 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
			WHITE
		)
		stick.Shape = Enum.PartType.Cylinder
		local candy = newPart(
			model,
			"Lollipop",
			Vector3.new(0.3, 1.6, 1.6) * s,
			CFrame.new(0, bodyTop + 1.6 * s, 0) * CFrame.Angles(0, math.rad(90), 0),
			def.accentColor
		)
		candy.Shape = Enum.PartType.Cylinder
		table.insert(accentParts, candy)
		table.insert(
			accentParts,
			ball(model, "LollipopSwirl", 0.7 * s, Vector3.new(0, bodyTop + 1.6 * s, -0.12 * s), WHITE)
		)
		topY = bodyTop + 2.4 * s
	elseif def.top == "Bolt" then
		-- A zig-zag lightning bolt.
		local segments = { { 0, 0.45, 25 }, { 0.3, 1.1, -35 }, { 0, 1.75, 25 } }
		for _, segment in segments do
			local bolt = newPart(
				model,
				"Bolt",
				Vector3.new(0.35, 0.85, 0.35) * s,
				CFrame.new(segment[1] * s, bodyTop + segment[2] * s, 0) * CFrame.Angles(0, 0, math.rad(segment[3])),
				def.accentColor
			)
			table.insert(accentParts, bolt)
		end
		topY = bodyTop + 2.2 * s
	elseif def.top == "Orbit" then
		-- Little moons circling the body.
		for i = 0, 5 do
			local angle = i / 6 * math.pi * 2
			local radius = (shape.width / 2 + 0.9) * s
			local moon = ball(
				model,
				"Moon",
				0.55 * s,
				Vector3.new(
					math.cos(angle) * radius,
					bodyY + (if i % 2 == 0 then 0.5 else -0.4) * s,
					math.sin(angle) * radius
				),
				def.accentColor
			)
			table.insert(accentParts, moon)
		end
	end

	if rarity.glow then
		for _, part in accentParts do
			part.Material = Enum.Material.Neon
		end
	end
	-- Real lights only for Legendary and up: Epics glow with neon alone, which keeps a full server under
	-- ~60 lights (phones slow down with lots of lights).
	if rarity.glow and def.rarity ~= "Epic" then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 10 * s
		light.Brightness = 2
		light.Parent = body
	end
	if def.rarity == "Mythic" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rarity.color
		sparkles.Parent = body
	end

	-- Name tag
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromScale(8, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, topY + 2, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Adornee = root
	-- The tag is sized in studs (shrinks with distance), but capped on screen so close-up tags
	-- never cover the HUD.
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.AnchorPoint = Vector2.new(0.5, 1)
	content.Position = UDim2.fromScale(0.5, 1)
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(230, 104)
	cap.Parent = content
	content.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = content
	infoLabel(
		content,
		1,
		0.3,
		if mutationLabel then GOLD else WHITE,
		if mutationLabel then `{mutationLabel} {def.name}` else def.name
	)
	local rarityLabel = infoLabel(content, 2, 0.22, rarity.color, def.rarity)
	if rarity.rainbow then
		CollectionService:AddTag(rarityLabel, "RainbowText") -- the client cycles its color
		local trail = Instance.new("ParticleEmitter")
		trail.Color = ColorSequence.new(def.accentColor, rarity.color)
		trail.LightEmission = 1
		trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		trail.Speed = NumberRange.new(1, 3)
		trail.SpreadAngle = Vector2.new(180, 180)
		trail.Lifetime = NumberRange.new(1, 1.6)
		trail.Rate = 8
		trail.Parent = body
		-- A glowing outline makes exotics unmistakable from across the map.
		local glow = Instance.new("Highlight")
		glow.OutlineColor = def.accentColor
		glow.FillColor = def.accentColor
		glow.FillTransparency = 0.8
		glow.OutlineTransparency = 0
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
	end
	infoLabel(content, 3, 0.22, Color3.fromRGB(90, 255, 120), Format.cash(def.income * multiplier) .. "/s")
	local priceLabel = infoLabel(content, 4, 0.26, Color3.fromRGB(255, 230, 60), Format.cash(def.price))
	priceLabel.Visible = false
	gui.Parent = root

	-- Mutations: Golden turns the whole character shiny gold; Rainbow parts cycle colors on the client.
	if mutation then
		for _, child in model:GetChildren() do
			if
				child:IsA("BasePart")
				and child ~= root
				and child.Name ~= "Eye"
				and child.Name ~= "Pupil"
				and child.Name ~= "Mouth"
			then
				if mutation == "golden" then
					child.Color = GOLD
					child.Material = Enum.Material.Foil
					child.Reflectance = 0.15
				elseif mutation == "rainbow" then
					CollectionService:AddTag(child, "RainbowPart")
					child.Material = Enum.Material.Neon
				end
			end
		end
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = if mutation == "golden" then GOLD else Color3.fromRGB(255, 120, 255)
		sparkles.Parent = body
	end

	BrainrotModel.weldToRoot(model, root)

	return { model = model, root = root, body = body, priceLabel = priceLabel }
end

-- The CFrame of the top surface of a pad, facing the same way as the pad.
function BrainrotModel.padTop(pad: BasePart): CFrame
	return pad.CFrame * CFrame.new(0, pad.Size.Y / 2, 0)
end

-- Stands the character on a surface (anchored), facing that surface's -Z.
function BrainrotModel.placeOn(built: Built, surface: CFrame)
	built.root.Anchored = true
	built.model:PivotTo(surface * CFrame.new(0, 0.5, 0))
end

return BrainrotModel
