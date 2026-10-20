--!strict
-- Builds the whole world from code when the server starts: ground, spawn, the conveyor belt and 8 bases.
-- Nothing needs to be placed by hand in Studio. Each base's local -Z axis faces the conveyor.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(script.Parent.Arena)
local Config = require(ReplicatedStorage.Shared.Config)

export type PlotGeometry = {
	index: number,
	model: Model,
	cframe: CFrame, -- top-center of the floor
	pads: { BasePart }, -- PADS_PER_PLOT normal pads, then BONUS_PADS pass-only pads at the front
	bonusLabels: { TextLabel }, -- the "🔒" labels over the bonus pads
	floorParts: { BasePart }, -- the second floor deck, railing and ladder (hidden until built)
	floorSign: BasePart, -- where the owner buys the second floor
	floorSignLabel: TextLabel,
	collectPad: BasePart,
	collectLabel: TextLabel,
	lockButton: BasePart,
	lockLabel: TextLabel,
	speedStation: BasePart, -- the owner holds E here to buy speed upgrades
	speedLabel: TextLabel,
	gadgetStation: BasePart, -- the owner buys Bubble Blaster / Banana Peel here
	gadgetLabel: TextLabel,
	rebirthStation: BasePart, -- the owner rebirths here (back of the base)
	rebirthLabel: TextLabel,
	laser: BasePart,
	signLabel: TextLabel,
	spawnCFrame: CFrame,
}

export type World = {
	plots: { PlotGeometry },
	beltStart: CFrame, -- top surface of the belt, facing the direction of travel
	beltEnd: CFrame,
}

-- Compact arena: steals are a 5-8 second sprint (see DESIGN.md).
local PLOT_SIZE = 50
local HALF = PLOT_SIZE / 2
local WALL_HEIGHT = 10
local DOOR_WIDTH = 16
local PLOT_COLUMNS = { -84, -28, 28, 84 }
local PLOT_ROW_Z = 50
local BELT_LENGTH = 224
local BELT_WIDTH = 14

local PLOT_COLORS = {
	Color3.fromRGB(255, 99, 132),
	Color3.fromRGB(54, 162, 235),
	Color3.fromRGB(255, 206, 86),
	Color3.fromRGB(75, 192, 120),
	Color3.fromRGB(153, 102, 255),
	Color3.fromRGB(255, 159, 64),
	Color3.fromRGB(0, 200, 200),
	Color3.fromRGB(240, 100, 220),
}

local Map = {}

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function textLabel(parent: Instance, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = parent
	return label
end

local function billboard(adornee: BasePart, height: number, text: string): TextLabel
	-- The label hangs on its own invisible, unrotated anchor above the part. (Stations are cylinders turned
	-- on their side, and a billboard's offset follows the part's rotation, which pushed their labels
	-- sideways into the glass walls instead of up.)
	local anchor = Instance.new("Part")
	anchor.Name = adornee.Name .. "LabelAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new(adornee.Position + Vector3.new(0, height, 0))
	anchor.Parent = adornee.Parent
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(10, 2.5) -- in studs, so it shrinks with distance
	gui.MaxDistance = 120
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = adornee
	return textLabel(gui, text, Color3.new(1, 1, 1))
end

local function clearTemplate()
	-- The Baseplate template ships with a baseplate and a spawn in the middle of where the belt goes.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local existing = workspace:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end
end

local function buildPlot(parent: Instance, index: number): PlotGeometry
	local column = PLOT_COLUMNS[(index - 1) % #PLOT_COLUMNS + 1]
	local side = if index <= #PLOT_COLUMNS then 1 else -1
	local center = Vector3.new(column, 0.4, side * PLOT_ROW_Z)
	local cf = CFrame.lookAt(center, Vector3.new(center.X, center.Y, 0))
	local color = PLOT_COLORS[(index - 1) % #PLOT_COLORS + 1]
	local white = Color3.new(1, 1, 1)

	local model = Instance.new("Model")
	model.Name = "Plot" .. index

	block(model, "Floor", Vector3.new(PLOT_SIZE, 0.4, PLOT_SIZE), cf * CFrame.new(0, -0.2, 0), color:Lerp(white, 0.6))

	-- Glass walls so you can see what's worth stealing, with a door gap facing the conveyor.
	local wallY = WALL_HEIGHT / 2
	local sideWidth = (PLOT_SIZE - DOOR_WIDTH) / 2
	local walls = {
		{ size = Vector3.new(PLOT_SIZE, WALL_HEIGHT, 1), offset = CFrame.new(0, wallY, HALF - 0.5) },
		{ size = Vector3.new(1, WALL_HEIGHT, PLOT_SIZE), offset = CFrame.new(-HALF + 0.5, wallY, 0) },
		{ size = Vector3.new(1, WALL_HEIGHT, PLOT_SIZE), offset = CFrame.new(HALF - 0.5, wallY, 0) },
		{
			size = Vector3.new(sideWidth, WALL_HEIGHT, 1),
			offset = CFrame.new(-(DOOR_WIDTH + sideWidth) / 2, wallY, -HALF + 0.5),
		},
		{
			size = Vector3.new(sideWidth, WALL_HEIGHT, 1),
			offset = CFrame.new((DOOR_WIDTH + sideWidth) / 2, wallY, -HALF + 0.5),
		},
	}
	for _, wall in walls do
		local part = block(model, "Wall", wall.size, cf * wall.offset, color, Enum.Material.Glass)
		part.Transparency = 0.45
		-- Neon trim along the top of every wall.
		local trim = block(
			model,
			"Trim",
			Vector3.new(wall.size.X + 0.3, 0.5, wall.size.Z + 0.3),
			cf * wall.offset * CFrame.new(0, WALL_HEIGHT / 2 + 0.25, 0),
			color,
			Enum.Material.Neon
		)
		trim.CanCollide = false
	end

	local laser = block(
		model,
		"Laser",
		Vector3.new(DOOR_WIDTH, WALL_HEIGHT, 0.6),
		cf * CFrame.new(0, wallY, -HALF + 0.5),
		Color3.fromRGB(255, 40, 40),
		Enum.Material.Neon
	)
	laser.Transparency = 1
	laser.CanCollide = false

	local pads: { BasePart } = {}
	local columns = Config.PADS_PER_PLOT // 2
	for i = 1, Config.PADS_PER_PLOT do
		local col = (i - 1) % columns
		local row = (i - 1) // columns
		local x = (col - (columns - 1) / 2) * 9
		local z = 4 + row * 11
		local pad = block(model, "Pad" .. i, Vector3.new(7, 0.4, 7), cf * CFrame.new(x, 0.2, z), white)
		pad.CanTouch = false
		table.insert(pads, pad)
	end
	-- Bonus pads (game passes) at the front, either side of the spawn point. Passes.luau colors them and
	-- shows or hides their lock label.
	local bonusLabels: { TextLabel } = {}
	for i = 1, Config.BONUS_PADS do
		local x = if i == 1 then -9 else 9
		local pad = block(
			model,
			"Pad" .. (Config.PADS_PER_PLOT + i),
			Vector3.new(7, 0.4, 7),
			cf * CFrame.new(x, 0.2, -6),
			Color3.fromRGB(70, 60, 100)
		)
		pad.CanTouch = false
		table.insert(pads, pad)
		local bonusLabel = billboard(pad, 2.5, "🔒")
		-- A small fixed size: the spawn point is right between these pads, so studs-sized labels looked huge.
		local bonusGui = bonusLabel.Parent :: BillboardGui
		bonusGui.Size = UDim2.fromOffset(130, 28)
		bonusGui.MaxDistance = 60
		table.insert(bonusLabels, bonusLabel)
	end

	-- Second floor (Base expansion): a glass deck over the back half with FLOOR_PADS more pads, reached by a
	-- climbable truss standing just in front of the deck's left corner (with a gap in the railing to step
	-- through at the top). Floors.luau shows it once the owner has built it.
	local floorParts: { BasePart } = {}
	local floorY = Config.FLOOR_HEIGHT
	local deck = block(
		model,
		"FloorDeck",
		Vector3.new(PLOT_SIZE - 2, 0.6, 22),
		cf * CFrame.new(0, floorY, HALF - 12),
		color:Lerp(white, 0.5),
		Enum.Material.Glass
	)
	deck.Transparency = 0.35
	table.insert(floorParts, deck)
	for _, rail in
		{
			-- front railing, leaving a gap over the ladder
			{ size = Vector3.new(PLOT_SIZE - 6, 2, 0.4), offset = CFrame.new(2, floorY + 1.3, HALF - 23) },
			{ size = Vector3.new(0.4, 2, 22), offset = CFrame.new(-HALF + 1.2, floorY + 1.3, HALF - 12) },
			{ size = Vector3.new(0.4, 2, 22), offset = CFrame.new(HALF - 1.2, floorY + 1.3, HALF - 12) },
			{ size = Vector3.new(PLOT_SIZE - 2, 2, 0.4), offset = CFrame.new(0, floorY + 1.3, HALF - 1.2) },
		}
	do
		local railing = block(model, "FloorRail", rail.size, cf * rail.offset, color, Enum.Material.Neon)
		railing.Transparency = 0.3
		table.insert(floorParts, railing)
	end
	local truss = Instance.new("TrussPart")
	truss.Name = "FloorLadder"
	truss.Anchored = true
	truss.Size = Vector3.new(2, floorY + 2, 2)
	truss.CFrame = cf * CFrame.new(-HALF + 2.5, (floorY + 2) / 2, HALF - 24.2)
	truss.Color = Color3.fromRGB(255, 194, 51)
	truss.Parent = model
	table.insert(floorParts, truss)
	for i = 1, Config.FLOOR_PADS do
		local col = (i - 1) % 3
		local row = (i - 1) // 3
		local pad = block(
			model,
			"Pad" .. (Config.PADS_PER_PLOT + Config.BONUS_PADS + i),
			Vector3.new(7, 0.4, 7),
			cf * CFrame.new((col - 1) * 13, floorY + 0.5, HALF - 18 + row * 11),
			white
		)
		pad.CanTouch = false
		table.insert(pads, pad)
		table.insert(floorParts, pad)
	end
	local floorSign = block(
		model,
		"FloorSign",
		Vector3.new(2.5, 3, 0.4),
		cf * CFrame.new(-HALF + 2.5, 1.5, HALF - 27),
		Color3.fromRGB(255, 194, 51),
		Enum.Material.Neon
	)
	local floorSignLabel = billboard(floorSign, 3.5, "🏗️ 2nd Floor")

	local collectPad = block(
		model,
		"CollectPad",
		Vector3.new(8, 0.6, 8),
		cf * CFrame.new(-16, 0.3, -15),
		Color3.fromRGB(60, 220, 90),
		Enum.Material.Neon
	)
	local collectLabel = billboard(collectPad, 4, "💰 $0")

	local lockButton = block(
		model,
		"LockButton",
		Vector3.new(6, 0.6, 6),
		cf * CFrame.new(16, 0.3, -15),
		Color3.fromRGB(230, 50, 50),
		Enum.Material.Neon
	)
	local lockLabel = billboard(lockButton, 4, "🔒 Lock base")

	-- Speed upgrade station: a neon pedestal with a spinning lightning gem.
	local station = block(
		model,
		"SpeedStation",
		Vector3.new(1.2, 4, 4),
		cf * CFrame.new(-20, 0.6, -5) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(255, 194, 51),
		Enum.Material.Neon
	)
	station.Shape = Enum.PartType.Cylinder
	local gem = block(
		model,
		"SpeedGem",
		Vector3.new(1.8, 1.8, 1.8),
		cf * CFrame.new(-20, 3.4, -5) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Color3.fromRGB(255, 230, 60),
		Enum.Material.Neon
	)
	gem.CanCollide = false
	gem:SetAttribute("Speed", 2)
	gem:SetAttribute("Bob", 0.5)
	CollectionService:AddTag(gem, Arena.SPINNER_TAG)
	local speedLabel = billboard(station, 5.5, "⚡ Speed")

	-- Gadget pad: a pink pedestal with a spinning gem, mirror of the speed station.
	local gadgetStation = block(
		model,
		"GadgetStation",
		Vector3.new(1.2, 4, 4),
		cf * CFrame.new(20, 0.6, -5) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(255, 61, 139),
		Enum.Material.Neon
	)
	gadgetStation.Shape = Enum.PartType.Cylinder
	local gadgetGem = block(
		model,
		"GadgetGem",
		Vector3.new(1.8, 1.8, 1.8),
		cf * CFrame.new(20, 3.4, -5) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Color3.fromRGB(150, 220, 255),
		Enum.Material.Neon
	)
	gadgetGem.CanCollide = false
	gadgetGem:SetAttribute("Speed", 2)
	gadgetGem:SetAttribute("Bob", 0.5)
	CollectionService:AddTag(gadgetGem, Arena.SPINNER_TAG)
	local gadgetLabel = billboard(gadgetStation, 5.5, "🫧 Gadgets")

	-- Rebirth station: a purple pedestal at the back of the base with a big rainbow star gem.
	local rebirthStation = block(
		model,
		"RebirthStation",
		Vector3.new(1.2, 4.5, 4.5),
		cf * CFrame.new(0, 0.6, 21.5) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(180, 92, 255),
		Enum.Material.Neon
	)
	rebirthStation.Shape = Enum.PartType.Cylinder
	local rebirthGem = block(
		model,
		"RebirthGem",
		Vector3.new(2.4, 2.4, 2.4),
		cf * CFrame.new(0, 4, 21.5) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Color3.fromRGB(255, 120, 230),
		Enum.Material.Neon
	)
	rebirthGem.CanCollide = false
	rebirthGem:SetAttribute("Speed", 1.5)
	rebirthGem:SetAttribute("Bob", 0.6)
	CollectionService:AddTag(rebirthGem, Arena.SPINNER_TAG)
	CollectionService:AddTag(rebirthGem, "RainbowPart")
	local rebirthLabel = billboard(rebirthStation, 7, "⭐ Rebirth")
	local rebirthGui = rebirthLabel.Parent :: BillboardGui
	rebirthGui.Size = UDim2.fromScale(16, 2.5) -- one long line: price and multiplier

	local sign = block(model, "Sign", Vector3.new(24, 5, 1), cf * CFrame.new(0, WALL_HEIGHT + 3, HALF - 0.5), color)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front -- local -Z, toward the conveyor
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.LightInfluence = 0
	surface.Parent = sign
	local signLabel = textLabel(surface, "Empty Base", Color3.new(1, 1, 1))

	model.Parent = parent

	return {
		index = index,
		model = model,
		cframe = cf,
		pads = pads,
		bonusLabels = bonusLabels,
		floorParts = floorParts,
		floorSign = floorSign,
		floorSignLabel = floorSignLabel,
		collectPad = collectPad,
		collectLabel = collectLabel,
		lockButton = lockButton,
		lockLabel = lockLabel,
		speedStation = station,
		speedLabel = speedLabel,
		gadgetStation = gadgetStation,
		gadgetLabel = gadgetLabel,
		rebirthStation = rebirthStation,
		rebirthLabel = rebirthLabel,
		laser = laser,
		signLabel = signLabel,
		spawnCFrame = cf * CFrame.new(0, 4, -8),
	}
end

function Map.build(): World
	clearTemplate()

	local mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace

	Arena.styleLighting()
	Arena.ground(mapFolder, 300, 200, 25)
	Arena.decorate(mapFolder, 300, 200)

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(0, 0.5, 15)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Color = Color3.fromRGB(255, 61, 139)
	spawn.Material = Enum.Material.Neon
	spawn.Parent = mapFolder
	for _, child in spawn:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy() -- drop the default gray spawn texture
		end
	end

	-- Conveyor belt down the middle, running along +X.
	local beltTop = 1
	block(
		mapFolder,
		"Belt",
		Vector3.new(BELT_LENGTH, 1, BELT_WIDTH),
		CFrame.new(0, beltTop - 0.5, 0),
		Color3.fromRGB(55, 25, 95),
		Enum.Material.SmoothPlastic
	)
	for _, z in { -1, 1 } do
		block(
			mapFolder,
			"Rail",
			Vector3.new(BELT_LENGTH, 1.2, 0.6),
			CFrame.new(0, beltTop, z * (BELT_WIDTH / 2 + 0.3)),
			Color3.fromRGB(0, 230, 255),
			Enum.Material.Neon
		)
	end
	for _, x in { -1, 1 } do
		local portal = block(
			mapFolder,
			"Portal",
			Vector3.new(2, 12, BELT_WIDTH + 2),
			CFrame.new(x * (BELT_LENGTH / 2 + 1), 6, 0),
			Color3.fromRGB(170, 60, 255),
			Enum.Material.Neon
		)
		portal.Transparency = 0.3
		portal.CanCollide = false
	end

	local titleAnchor = block(mapFolder, "Title", Vector3.one, CFrame.new(0, 28, 0), Color3.new(1, 1, 1))
	titleAnchor.Transparency = 1
	titleAnchor.CanCollide = false
	local title = Instance.new("BillboardGui")
	title.Size = UDim2.fromScale(70, 14)
	title.LightInfluence = 0
	title.Adornee = titleAnchor
	title.Parent = titleAnchor
	textLabel(title, "🥚 BRAINROT HATCHERY 🥚", Color3.fromRGB(255, 220, 60))

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace

	local plots: { PlotGeometry } = {}
	for index = 1, math.min(Config.PLOT_COUNT, #PLOT_COLUMNS * 2) do
		table.insert(plots, buildPlot(plotsFolder, index))
	end

	local startX = -BELT_LENGTH / 2 + 3
	local endX = BELT_LENGTH / 2 - 3
	local facing = Vector3.new(1, 0, 0)
	return {
		plots = plots,
		beltStart = CFrame.lookAt(Vector3.new(startX, beltTop, 0), Vector3.new(startX, beltTop, 0) + facing),
		beltEnd = CFrame.lookAt(Vector3.new(endX, beltTop, 0), Vector3.new(endX, beltTop, 0) + facing),
	}
end

-- True if a world position is inside a base's walls.
function Map.isInside(geo: PlotGeometry, position: Vector3): boolean
	local localPos = geo.cframe:PointToObjectSpace(position)
	return math.abs(localPos.X) < HALF and math.abs(localPos.Z) < HALF and localPos.Y > -3 and localPos.Y < 25
end

-- Where to put someone who touches a locked laser: just outside the door.
function Map.outsideDoor(geo: PlotGeometry): CFrame
	return geo.cframe * CFrame.new(0, 3, -HALF - 6)
end

return Map
