--!strict
-- Seasons, and the Halloween event. The server checks the date (Config.SEASONS, UTC) every minute and sets the
-- workspace attribute "Season" ("halloween" or nil): seasonal eggs only ride the belt while it's on (Eggs.roll)
-- and the 📖 Index shows the Halloween page. While Halloween is on, the arena gets cute-spooky decorations:
-- glowing jack-o'-lanterns on every base sign, floating bats over the belt, a warm orange tint, and a
-- welcome notice. Silly, not scary.
-- Studio-only test hook: set the workspace attribute "ForceSeason" to "halloween" (or "none") to override the date.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)

local ORANGE = Color3.fromRGB(255, 140, 30)
local PURPLE = Color3.fromRGB(150, 70, 220)

local Halloween = {}

local decor: Folder? = nil
local savedTint: Color3? = nil

-- Which season the date falls in (or nil).
local function seasonByDate(): string?
	local now = os.date("!*t")
	local today = now.month * 100 + now.day
	for name, window in Config.SEASONS do
		local from = window.fromMonth * 100 + window.fromDay
		local to = window.toMonth * 100 + window.toDay
		local inside = if from <= to then today >= from and today <= to else today >= from or today <= to
		if inside then
			return name
		end
	end
	return nil
end

local function part(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Parent = parent
	return p
end

local function jackOLantern(parent: Instance, position: Vector3, size: number)
	local model = Instance.new("Model")
	model.Name = "JackOLantern"
	local body = part(model, Vector3.one * size, CFrame.new(position), ORANGE, Enum.PartType.Ball)
	body.Material = Enum.Material.SmoothPlastic
	part(
		model,
		Vector3.new(0.3, 0.6, 0.3) * size,
		CFrame.new(position + Vector3.new(0, size * 0.55, 0)),
		Color3.fromRGB(70, 140, 50)
	)
	-- A happy face that glows (faces every direction so it reads from anywhere).
	for angle = 0, 270, 90 do
		local facing = CFrame.new(position) * CFrame.Angles(0, math.rad(angle), 0)
		for _, x in { -0.18, 0.18 } do
			local eye = part(
				model,
				Vector3.new(0.16, 0.16, 0.05) * size,
				facing * CFrame.new(x * size, 0.12 * size, -0.48 * size),
				Color3.fromRGB(255, 230, 80)
			)
			eye.Material = Enum.Material.Neon
		end
		local smile = part(
			model,
			Vector3.new(0.5, 0.1, 0.05) * size,
			facing * CFrame.new(0, -0.15 * size, -0.48 * size),
			Color3.fromRGB(255, 230, 80)
		)
		smile.Material = Enum.Material.Neon
	end
	local light = Instance.new("PointLight")
	light.Color = ORANGE
	light.Range = size * 3
	light.Brightness = 1.5
	light.Parent = body
	model.Parent = parent
end

local function bat(parent: Instance, position: Vector3)
	local model = Instance.new("Model")
	model.Name = "Bat"
	local body =
		part(model, Vector3.new(1.2, 1.2, 1.2), CFrame.new(position), Color3.fromRGB(40, 30, 60), Enum.PartType.Ball)
	for _, side in { -1, 1 } do
		part(
			model,
			Vector3.new(2.4, 0.2, 1.2),
			CFrame.new(position + Vector3.new(1.5 * side, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(15 * side)),
			PURPLE
		)
	end
	for _, x in { -0.25, 0.25 } do
		local eye = part(
			model,
			Vector3.new(0.2, 0.2, 0.1),
			CFrame.new(position + Vector3.new(x, 0.15, -0.6)),
			Color3.fromRGB(255, 230, 80)
		)
		eye.Material = Enum.Material.Neon
	end
	-- Let ArenaFx spin and bob it like the other floating decorations.
	model.PrimaryPart = body
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= body then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = child
			weld.Parent = child
			child.Anchored = false
		end
	end
	body:SetAttribute("Speed", 1.2)
	body:SetAttribute("Bob", 1.5)
	CollectionService:AddTag(body, "Spinner")
	model.Parent = parent
end

local function decorate()
	if decor then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "HalloweenDecor"
	local plots = workspace:FindFirstChild("Plots")
	-- A jack-o'-lantern on each base sign, and a few big ones around the arena.
	if plots then
		for _, item in plots:GetDescendants() do
			if item:IsA("BasePart") and item.Name == "Sign" then
				jackOLantern(folder, item.Position + Vector3.new(0, item.Size.Y / 2 + 1.4, 0), 2.6)
			end
		end
	end
	for _, spot in
		{ Vector3.new(-60, 3, -15), Vector3.new(60, 3, -15), Vector3.new(-60, 3, 15), Vector3.new(60, 3, 15) }
	do
		jackOLantern(folder, spot, 5)
	end
	-- Bats over the belt.
	for i = 0, 7 do
		bat(folder, Vector3.new(-100 + i * 28, 20 + (i % 3) * 3, (i % 2) * 10 - 5))
	end
	folder.Parent = workspace
	decor = folder

	local tint = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if tint then
		savedTint = tint.TintColor
		tint.TintColor = Color3.fromRGB(255, 236, 220) -- a warm Halloween glow
	end
end

local function undecorate()
	if decor then
		decor:Destroy()
		decor = nil
	end
	local tint = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if tint and savedTint then
		tint.TintColor = savedTint
	end
end

local function update()
	local forced = if RunService:IsStudio() then workspace:GetAttribute("ForceSeason") else nil
	local season: string? = if forced == "none"
		then nil
		elseif typeof(forced) == "string" then forced
		else seasonByDate()
	if workspace:GetAttribute("Season") ~= season then
		workspace:SetAttribute("Season", season)
	end
	if season == "halloween" then
		decorate()
	else
		undecorate()
	end
end

function Halloween.playerReady(player: Player)
	if workspace:GetAttribute("Season") == "halloween" then
		Remotes.notify(player, "🎃 Halloween event! Pumpkin Eggs are on the belt until Nov 3!", "rare")
	end
end

function Halloween.init()
	update()
	workspace:GetAttributeChangedSignal("ForceSeason"):Connect(update)
	task.spawn(function()
		while true do
			task.wait(60)
			update()
		end
	end)
end

return Halloween
