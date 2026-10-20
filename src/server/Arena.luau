--!strict
-- The look of the world (DESIGN.md pillar 3, "vibrant everything"): punchy lighting, a candy checkerboard
-- ground, and giant floating eggs and neon diamonds around the edges. Decorations are tagged "Spinner";
-- the client (ArenaFx) spins and bobs them, so the server never moves anything every frame.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Arena = {}

Arena.SPINNER_TAG = "Spinner"

local CANDY = { Color3.fromRGB(124, 242, 196), Color3.fromRGB(196, 178, 255) } -- mint, lavender
local GLOWS = {
	Color3.fromRGB(255, 194, 51), -- legendary gold
	Color3.fromRGB(255, 61, 139), -- mythic pink
	Color3.fromRGB(63, 169, 255), -- rare blue
	Color3.fromRGB(180, 92, 255), -- epic purple
	Color3.fromRGB(75, 227, 107), -- uncommon green
}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Replaces the template's effects with our own bright, saturated look.
function Arena.styleLighting()
	for _, child in Lighting:GetChildren() do
		if
			child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("SunRaysEffect")
			or child:IsA("DepthOfFieldEffect")
		then
			child:Destroy()
		end
	end

	Lighting.ClockTime = 14
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(120, 110, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(175, 165, 205)

	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.25
	color.Contrast = 0.08
	color.Brightness = 0.02
	color.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.1
	bloom.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(255, 205, 235)
	atmosphere.Decay = Color3.fromRGB(120, 130, 255)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 0.6
	atmosphere.Parent = Lighting

	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
end

-- A candy checkerboard instead of plain grass. Top surface sits at y = 0.
function Arena.ground(parent: Instance, width: number, depth: number, tile: number)
	local folder = Instance.new("Folder")
	folder.Name = "Ground"
	local columns, rows = math.ceil(width / tile), math.ceil(depth / tile)
	for ix = 0, columns - 1 do
		for iz = 0, rows - 1 do
			local x = -width / 2 + tile / 2 + ix * tile
			local z = -depth / 2 + tile / 2 + iz * tile
			part(folder, "Tile", Vector3.new(tile, 4, tile), CFrame.new(x, -2, z), CANDY[(ix + iz) % 2 + 1])
		end
	end
	-- A huge soft-colored plane underneath so the horizon blends instead of ending at a hard edge.
	local outskirts =
		part(folder, "Outskirts", Vector3.new(2048, 1, 2048), CFrame.new(0, -0.6, 0), Color3.fromRGB(150, 225, 255))
	outskirts.CanQuery = false
	folder.Parent = parent
end

local function spinner(root: BasePart, speed: number, bob: number)
	root:SetAttribute("Speed", speed)
	root:SetAttribute("Bob", bob)
	CollectionService:AddTag(root, Arena.SPINNER_TAG)
end

local function weldAll(model: Model, root: BasePart)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = child
			weld.Parent = child
			child.Anchored = false
		end
	end
end

local function giantEgg(parent: Instance, position: Vector3, shell: Color3, glow: Color3)
	local model = Instance.new("Model")
	model.Name = "GiantEgg"
	local body = part(model, "Body", Vector3.new(10, 13, 10), CFrame.new(position), shell)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	for i = 0, 7 do
		local around = math.rad(i * 45 + (if i % 2 == 0 then 0 else 20))
		local up = math.rad(if i % 2 == 0 then 18 else -22)
		local offset = Vector3.new(
			math.sin(around) * math.cos(up) * 4.7,
			math.sin(up) * 6.1,
			math.cos(around) * math.cos(up) * 4.7
		)
		local spot = part(model, "Spot", Vector3.one * 2.2, CFrame.new(position + offset), glow, Enum.Material.Neon)
		spot.Shape = Enum.PartType.Ball
	end
	local light = Instance.new("PointLight")
	light.Color = glow
	light.Range = 30
	light.Brightness = 1.5
	light.Parent = body
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			child.CanCollide = false
			child.CanQuery = false
			child.CanTouch = false
		end
	end
	weldAll(model, body)
	model.PrimaryPart = body
	model.Parent = parent
	spinner(body, 0.5, 2)
end

local function diamond(parent: Instance, position: Vector3, color: Color3)
	local gem = part(
		parent,
		"Diamond",
		Vector3.new(3.5, 3.5, 3.5),
		CFrame.new(position) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		color,
		Enum.Material.Neon
	)
	gem.CanCollide = false
	gem.CanQuery = false
	gem.CanTouch = false
	spinner(gem, 1.6, 1.2)
end

-- Giant floating eggs at the edges of the arena, with neon diamonds in between.
function Arena.decorate(parent: Instance, width: number, depth: number)
	local folder = Instance.new("Folder")
	folder.Name = "Decor"
	local hx, hz = width / 2 - 12, depth / 2 - 10
	local eggSpots = {
		Vector3.new(-hx, 22, -hz),
		Vector3.new(hx, 22, -hz),
		Vector3.new(-hx, 22, hz),
		Vector3.new(hx, 22, hz),
		Vector3.new(-hx, 26, 0),
		Vector3.new(hx, 26, 0),
		Vector3.new(0, 30, -hz),
		Vector3.new(0, 30, hz),
	}
	for i, position in eggSpots do
		local glow = GLOWS[(i - 1) % #GLOWS + 1]
		giantEgg(folder, position, glow:Lerp(Color3.new(1, 1, 1), 0.55), glow)
	end
	for i = 0, 9 do
		local angle = i / 10 * math.pi * 2
		local position = Vector3.new(math.cos(angle) * (hx - 20), 34 + (i % 2) * 4, math.sin(angle) * (hz - 10))
		diamond(folder, position, GLOWS[i % #GLOWS + 1])
	end
	folder.Parent = parent
end

return Arena
