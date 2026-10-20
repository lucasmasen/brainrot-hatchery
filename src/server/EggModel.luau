--!strict
-- Builds an egg out of parts: an oval shell (a sphere mesh stretched tall), spots in the egg's colors,
-- a little stand, and a name tag with price, odds and a hatch timer. Shares Root/welding with BrainrotModel,
-- so eggs can be placed, carried and stolen exactly like brainrots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)

local EggModel = {}

local FLOOR_Y = -0.5
local WHITE = Color3.new(1, 1, 1)

-- Spot positions on the shell, as (around, up) angles in degrees.
local SPOTS =
	{ { 0, 20 }, { 50, -15 }, { -55, -10 }, { 130, 25 }, { -140, 10 }, { 180, -25 }, { 90, 50 }, { -90, -40 } }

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

-- Returns the egg (as a BrainrotModel.Built, so it can be placed like anything else) and its timer label.
function EggModel.build(egg: Eggs.EggDef): (BrainrotModel.Built, TextLabel)
	local s = egg.scale
	local width, height = 2.4 * s, 3.2 * s

	local model = Instance.new("Model")
	model.Name = egg.name
	model:SetAttribute("EggId", egg.id)

	local root = newPart(model, "Root", Vector3.one, CFrame.identity, WHITE)
	root.Transparency = 1

	local stand = newPart(
		model,
		"Stand",
		Vector3.new(0.4, 2.2 * s, 2.2 * s),
		CFrame.new(0, FLOOR_Y + 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(45, 45, 60)
	)
	stand.Shape = Enum.PartType.Cylinder

	local centerY = FLOOR_Y + 0.4 + height / 2 - 0.15 * s
	local body = newPart(model, "Body", Vector3.new(width, height, width), CFrame.new(0, centerY, 0), egg.shellColor)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	if egg.id == "golden" then
		body.Material = Enum.Material.Foil
		body.Reflectance = 0.2
	elseif egg.id == "crystal" then
		body.Material = Enum.Material.Glass
		body.Transparency = 0.15
	end

	for _, angles in SPOTS do
		local around, up = math.rad(angles[1]), math.rad(angles[2])
		local offset = Vector3.new(
			math.sin(around) * math.cos(up) * width / 2,
			math.sin(up) * height / 2,
			-math.cos(around) * math.cos(up) * width / 2
		) * 0.93
		local spot = newPart(
			model,
			"Spot",
			Vector3.one * 0.55 * s,
			CFrame.new(Vector3.new(0, centerY, 0) + offset),
			egg.spotColor
		)
		spot.Shape = Enum.PartType.Ball
		if egg.glow then
			spot.Material = Enum.Material.Neon
		end
	end

	if egg.glow then
		local light = Instance.new("PointLight")
		light.Color = egg.spotColor
		light.Range = 10 * s
		light.Brightness = 2
		light.Parent = body
	end
	if egg.special then
		-- A spinning-looking halo of beads and sparkles: these are the fancy ones.
		for i = 0, 11 do
			local angle = i / 12 * math.pi * 2
			local bead = newPart(
				model,
				"Halo",
				Vector3.one * 0.45 * s,
				CFrame.new(math.cos(angle) * width * 0.75, centerY + height * 0.15, math.sin(angle) * width * 0.75),
				egg.spotColor
			)
			bead.Shape = Enum.PartType.Ball
			bead.Material = Enum.Material.Neon
		end
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = egg.spotColor
		sparkles.Parent = body
	end
	if egg.id == "galaxy" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = egg.spotColor
		sparkles.Parent = body
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromScale(8, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, centerY + height / 2 + 2.2, 0)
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
	infoLabel(content, 1, 0.3, WHITE, "🥚 " .. egg.name)
	infoLabel(
		content,
		2,
		0.2,
		Color3.fromRGB(220, 230, 255),
		if egg.guarantee
			then `✨ GUARANTEED {(Catalog.get(egg.guarantee) or { name = "?" }).name}`
			else Eggs.oddsText(egg)
	)
	local priceLabel = infoLabel(content, 3, 0.26, Color3.fromRGB(255, 230, 60), Format.cash(egg.price))
	priceLabel.Visible = false
	local timerLabel =
		infoLabel(content, 4, 0.26, Color3.fromRGB(90, 230, 255), "🐣 Hatching " .. Format.duration(egg.incubate))
	timerLabel.Visible = false
	gui.Parent = root

	BrainrotModel.weldToRoot(model, root)

	return { model = model, root = root, body = body, priceLabel = priceLabel }, timerLabel
end

return EggModel
