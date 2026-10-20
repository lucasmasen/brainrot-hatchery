--!strict
-- The Robux shop's server side (see MONETIZATION.md). Robux only buys GUARANTEED things:
--   * Special Edition Eggs: always hatch one specific Exotic. Delivered 🛡️ Protected (can't be stolen).
--   * Lucky Boost: for LUCKY_BOOST_MINUTES, eggs hatching in your base roll twice and keep the rarer one.
-- Random eggs are never sold for Robux, and the shop never opens by itself (the player taps 🛒).
--
-- ProcessReceipt rules (Roblox requires these to be safe):
--   * Idempotent: every PurchaseId is saved; a repeat receipt is acknowledged without granting again.
--   * Only return PurchaseGranted after the grant is saved. If saving fails, return NotProcessedYet and
--     Roblox retries later (the PurchaseId is already recorded, so the retry won't double-grant).
--   * If the base is full, the egg waits in a delivery queue and arrives as soon as a pad is free.
-- Studio only: setting a player attribute "TestGrant" to a product key grants it (no Robux involved).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local GOLD = Color3.fromRGB(255, 194, 51)

local Shop = {}

local function keyForProduct(productId: number): string?
	if productId == 0 then
		return nil
	end
	for key, product in Config.PRODUCTS do
		if product.productId == productId then
			return key
		end
	end
	return nil
end

-- Puts one queued Robux egg into the base if there's room. Returns true if it delivered one.
local function deliverOne(player: Player): boolean
	local plot = Plots.get(player)
	if not plot or Plots.freePad(plot) == nil then
		return false
	end
	local eggId = Data.takeDelivery(player)
	if not eggId then
		return false
	end
	local egg = Eggs.get(eggId)
	if egg then
		Plots.placeEgg(plot, egg, nil, nil, true)
		Remotes.notify(player, `🛡️ Your {egg.name} arrived in your base!`, "rare")
	end
	return true
end

-- Grants a product. Never yields before recording, so it's safe to call from ProcessReceipt.
function Shop.grant(player: Player, key: string)
	if key == "lucky_boost" then
		Data.addLucky(player, Config.LUCKY_BOOST_MINUTES * 60)
		Remotes.fx(player, { kind = "banner", text = "🍀 LUCKY BOOST ON!", color = Color3.fromRGB(75, 227, 107) })
		Remotes.notify(
			player,
			`🍀 Lucky Boost: your eggs hatch luckier for {Config.LUCKY_BOOST_MINUTES} minutes!`,
			"rare"
		)
		return
	end
	local egg = Eggs.get(key)
	if egg and egg.guarantee then
		Data.queueDelivery(player, egg.id)
		deliverOne(player)
		Remotes.fx(player, { kind = "banner", text = `✨ {string.upper(egg.name)}!`, color = GOLD })
		Remotes.fx(player, { kind = "punch", strength = 7 })
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local purchaseId = tostring(receipt.PurchaseId)
	local key = keyForProduct(receipt.ProductId)
	if not player or not Data.isLoaded(player) or not key then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox will retry (e.g. when they rejoin)
	end

	if not Data.hasPurchase(player, purchaseId) then
		Data.addPurchase(player, purchaseId)
		Shop.grant(player, key)
	end

	-- Save before telling Roblox it's done.
	if Data.save(player, Plots.snapshot(player)) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.playerReady(player: Player)
	-- Deliver everything that fits (deliverOne returns false once the queue is empty or the base is full).
	local delivering = true
	while delivering do
		delivering = deliverOne(player)
	end
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("TestGrant"):Connect(function()
			local key = player:GetAttribute("TestGrant")
			if typeof(key) == "string" and Config.PRODUCTS[key] then
				player:SetAttribute("TestGrant", nil)
				Shop.grant(player, key)
			end
		end)
	end
end

function Shop.init()
	MarketplaceService.ProcessReceipt = processReceipt

	-- Queued eggs arrive as soon as a pad frees up.
	task.spawn(function()
		while true do
			task.wait(5)
			for _, player in Players:GetPlayers() do
				if Data.isLoaded(player) then
					deliverOne(player)
				end
			end
		end
	end)
end

return Shop
