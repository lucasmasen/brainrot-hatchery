--!strict
-- Friends boost: +10% cash for every Roblox friend playing in the same server (up to +30%). Each player's count
-- is kept in the "FriendsHere" attribute (Plots.incomeMultiplier and the HUD read it) and refreshed whenever
-- someone joins or leaves. The 📨 invite button lives on the client (⚙ panel).
-- Studio-only test hook: set the player attribute "TestFriends" to a number to pretend that many friends are here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Friends = {}

-- (a, b) -> are they friends? Cached per pair, since IsFriendsWithAsync asks Roblox's servers.
local cache: { [string]: boolean } = {}

local function areFriends(a: Player, b: Player): boolean
	local low, high = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local key = `{low}:{high}`
	local known = cache[key]
	if known ~= nil then
		return known
	end
	local ok, result = pcall(function()
		return a:IsFriendsWithAsync(b.UserId)
	end)
	local friends = ok and result == true
	if ok then
		cache[key] = friends
	end
	return friends
end

local function recount(player: Player)
	if not player.Parent then
		return
	end
	local forced = if RunService:IsStudio() then player:GetAttribute("TestFriends") else nil
	if typeof(forced) == "number" then
		player:SetAttribute("FriendsHere", forced)
		return
	end
	local count = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and areFriends(player, other) then
			count += 1
		end
	end
	player:SetAttribute("FriendsHere", count)
end

local function recountAll()
	for _, player in Players:GetPlayers() do
		task.spawn(recount, player)
	end
end

function Friends.init()
	Players.PlayerAdded:Connect(function(player)
		player:GetAttributeChangedSignal("TestFriends"):Connect(function()
			recount(player)
		end)
		recountAll()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(recountAll)
	end)
	for _, player in Players:GetPlayers() do
		player:GetAttributeChangedSignal("TestFriends"):Connect(function()
			recount(player)
		end)
	end
	recountAll()
end

return Friends
