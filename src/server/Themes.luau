--!strict
-- Base themes: repaint your base (walls, trims, floor, sign) with a theme bought once with cash from the
-- 🎨 section of the shop, then switch between owned themes for free. Saved and kept through rebirths; everyone
-- sees them. A base goes back to its own colors when its owner leaves. The Theme remote ("buy"/"use", id) is
-- checked here (known theme, enough cash, owned before use, rate-limited).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local MIN_INTERVAL = 0.5
local PAINTED = { Wall = true, Trim = true, Floor = true, Sign = true }

type Theme = { id: string, name: string, price: number, wall: Color3, trim: Color3, floor: Color3, material: string? }

local Themes = {}

local lastRequest: { [Player]: number } = {}
local applied: { [Plots.PlotState]: string } = {}

local function find(id: string): Theme?
	for _, theme in Config.THEMES do
		if theme.id == id then
			return theme
		end
	end
	return nil
end

-- Paints a base with a theme, or back to its own colors (theme nil). Original looks are kept as attributes.
local function paint(plot: Plots.PlotState, theme: Theme?)
	for _, part in plot.geo.model:GetChildren() do
		if part:IsA("BasePart") and PAINTED[part.Name] then
			if part:GetAttribute("BaseColor") == nil then
				part:SetAttribute("BaseColor", part.Color)
				part:SetAttribute("BaseMaterial", part.Material.Name)
			end
			if theme then
				part.Color = if part.Name == "Trim"
					then theme.trim
					elseif part.Name == "Floor" then theme.floor
					else theme.wall
				if part.Name == "Wall" and theme.material then
					part.Material = (Enum.Material :: any)[theme.material]
				end
			else
				part.Color = part:GetAttribute("BaseColor") :: Color3
				part.Material = (Enum.Material :: any)[part:GetAttribute("BaseMaterial") :: string]
			end
		end
	end
end

local function request(player: Player, action: unknown, id: unknown)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < MIN_INTERVAL or typeof(id) ~= "string" then
		return
	end
	lastRequest[player] = now
	if id == "" and action == "use" then
		Data.setTheme(player, "") -- back to the base's own colors
		return
	end
	local theme = find(id)
	if not theme or not Data.isLoaded(player) then
		return
	end
	if action == "buy" and not Data.ownsTheme(player, theme.id) then
		if not Data.trySpend(player, theme.price) then
			Remotes.notify(player, `The {theme.name} theme costs {Format.cash(theme.price)}`, "bad")
			return
		end
		Data.addTheme(player, theme.id)
		Data.setTheme(player, theme.id)
		Remotes.fx(player, { kind = "banner", text = `🎨 {string.upper(theme.name)} THEME!`, color = theme.trim })
		Remotes.fx(player, { kind = "sound", text = "buy" })
	elseif action == "use" and Data.ownsTheme(player, theme.id) then
		Data.setTheme(player, theme.id)
	end
end

function Themes.init()
	Remotes.theme.OnServerEvent:Connect(request)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
	-- Keep every base painted to match its current owner's theme.
	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local owner = plot.owner
				local wanted = if owner then owner:GetAttribute("Theme") else nil
				local id = if typeof(wanted) == "string" then wanted else ""
				if applied[plot] ~= id then
					applied[plot] = id
					paint(plot, if id ~= "" then find(id) else nil)
				end
			end
			task.wait(1)
		end
	end)
end

return Themes
