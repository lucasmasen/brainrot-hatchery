--!strict
-- Game passes: permanent, guaranteed perks (nothing random):
--   ×2 Cash      double all income
--   VIP          💎 VIP tag, +10% income, 1 bonus pad
--   Bigger Base  both bonus pads
-- Ownership is checked on join (UserOwnsGamePassAsync) and when a purchase finishes, and shown as player
-- attributes ("Pass_<key>" = true, "ExtraPads" = 0..2) that Plots and the shop read. Passes whose id in Config
-- is still 0 aren't set up yet, so they're never checked.
-- Studio-only test hook: set the player attribute "TestPass" to a pass key to grant it for the session.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local GOLD = Color3.fromRGB(255, 194, 51)
local LOCKED = Color3.fromRGB(70, 60, 100)
local OPEN = Color3.new(1, 1, 1)

local Passes = {}

local function owns(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

local function extraPads(player: Player): number
	local extra = 0
	if owns(player, "big_base") then
		extra = 2
	elseif owns(player, "vip") then
		extra = 1
	end
	return math.min(extra, Config.BONUS_PADS)
end

local function applyVipTag(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not owns(player, "vip") or head:FindFirstChild("VipTag") then
		return
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "VipTag"
	tag.Size = UDim2.fromOffset(80, 24)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 90
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(120, 230, 255)
	label.TextStrokeTransparency = 0
	label.Text = "💎 VIP"
	label.Parent = tag
	tag.Parent = head
end

-- Turns a pass on for this session (already owned, just bought, or a Studio test).
local function grant(player: Player, key: string, announce: boolean)
	if owns(player, key) then
		return
	end
	player:SetAttribute("Pass_" .. key, true)
	player:SetAttribute("ExtraPads", extraPads(player))
	applyVipTag(player)
	if announce then
		local pass = Config.GAME_PASSES[key]
		Remotes.fx(
			player,
			{ kind = "banner", text = `🎟️ {string.upper(pass and pass.name or key)} UNLOCKED!`, color = GOLD }
		)
		Remotes.fx(player, { kind = "punch", strength = 6 })
		Remotes.fx(player, { kind = "sound", text = "stole" })
	end
end

local function keyForPass(passId: number): string?
	if passId == 0 then
		return nil
	end
	for key, pass in Config.GAME_PASSES do
		if pass.passId == passId then
			return key
		end
	end
	return nil
end

function Passes.playerReady(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 5)
		applyVipTag(player)
	end)
	for key, pass in Config.GAME_PASSES do
		if pass.passId ~= 0 then
			task.spawn(function()
				local ok, owned = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.passId)
				end)
				if ok and owned and player.Parent then
					grant(player, key, false)
				end
			end)
		end
	end
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("TestPass"):Connect(function()
			local key = player:GetAttribute("TestPass")
			if typeof(key) == "string" and Config.GAME_PASSES[key] then
				player:SetAttribute("TestPass", nil)
				grant(player, key, true)
			end
		end)
	end
end

function Passes.init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = keyForPass(passId)
		if purchased and key then
			grant(player, key, true)
		end
	end)

	-- Keep each base's bonus pads looking locked or open for its owner.
	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local unlocked = Plots.extraPads(plot)
				for i, label in plot.geo.bonusLabels do
					local pad = plot.geo.pads[Config.PADS_PER_PLOT + i]
					local open = i <= unlocked
					pad.Color = if open then OPEN else LOCKED
					label.Text = if open or plot.owner == nil
						then ""
						elseif i == 1 then "🔒 VIP pad"
						else "🔒 Bigger Base pad"
				end
			end
			task.wait(2)
		end
	end)
end

return Passes
