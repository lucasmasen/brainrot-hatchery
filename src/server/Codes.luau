--!strict
-- Codes: players type a code in ⚙ settings for a free reward (Lucas posts them on YouTube/TikTok). Codes live in
-- Config.CODES, aren't case-sensitive, work once per player (saved), and can expire. Every request is checked
-- here (type, length, known, not expired, not already used) and rate-limited. The result goes back to the
-- player as a notice and the "CodeResult" attribute (for the settings panel).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local MAX_LENGTH = 24
local MIN_INTERVAL = 1.5
local GOLD = Color3.fromRGB(255, 194, 51)

local Codes = {}

local lastTry: { [Player]: number } = {}

-- "2026-11-03" -> unix time at the end of that day (UTC).
local function endOfDay(date: string): number?
	local year, month, day = string.match(date, "^(%d+)-(%d+)-(%d+)$")
	if not year then
		return nil
	end
	return os.time({
		year = tonumber(year) :: number,
		month = tonumber(month) :: number,
		day = tonumber(day) :: number,
		hour = 23,
		min = 59,
		sec = 59,
	})
end

local function reply(player: Player, ok: boolean, text: string)
	player:SetAttribute("CodeResult", (if ok then "✅ " else "❌ ") .. text)
	Remotes.notify(player, text, if ok then "good" else "bad")
end

local function redeem(player: Player, raw: unknown)
	local now = os.clock()
	if now - (lastTry[player] or 0) < MIN_INTERVAL then
		return
	end
	lastTry[player] = now
	if typeof(raw) ~= "string" or #raw == 0 or #raw > MAX_LENGTH or not Data.isLoaded(player) then
		return
	end
	local code = string.upper((string.gsub(raw, "%s", "")))
	local reward = Config.CODES[code]
	if not reward then
		reply(player, false, "That code doesn't exist. Check the spelling!")
		return
	end
	local expires = if reward.expires then endOfDay(reward.expires) else nil
	if expires and os.time() > expires then
		reply(player, false, "That code has expired.")
		return
	end
	if not Data.useCode(player, code) then
		reply(player, false, "You already used that code!")
		return
	end

	local got = {}
	if reward.cashSeconds or reward.minCash then
		local income = player:GetAttribute("Income")
		local cash = math.max(
			reward.minCash or 0,
			math.floor((if typeof(income) == "number" then income else 0) * (reward.cashSeconds or 0))
		)
		Data.addCash(player, cash)
		table.insert(got, "+" .. Format.cash(cash))
	end
	local egg = if reward.egg then Eggs.get(reward.egg) else nil
	if egg then
		local plot = Plots.get(player)
		if plot and Plots.freePad(plot) then
			Plots.placeEgg(plot, egg)
			table.insert(got, "a " .. egg.name)
		else
			Data.addCash(player, egg.price)
			table.insert(got, `{Format.cash(egg.price)} (base full, so cash instead of a {egg.name})`)
		end
	end
	if reward.luckyMinutes then
		Data.addLucky(player, reward.luckyMinutes * 60)
		table.insert(got, `{reward.luckyMinutes} min of 🍀 Lucky Boost`)
	end
	reply(player, true, `Code {code}: {table.concat(got, " + ")}!`)
	Remotes.fx(player, { kind = "banner", text = `🎟️ CODE REDEEMED!`, color = GOLD })
	Remotes.fx(player, { kind = "sound", text = "stole" })
end

function Codes.init()
	Remotes.redeemCode.OnServerEvent:Connect(redeem)
	Players.PlayerRemoving:Connect(function(player)
		lastTry[player] = nil
	end)
end

return Codes
