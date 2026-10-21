--!strict
-- All-time leaderboards across every server (OrderedDataStores): top 10 by 🏆 trophies and top 10 by ⭐
-- rebirths, on two big boards at the north and south ends of the arena (off-center, clear of the giant eggs). Each player's scores are written every
-- couple of minutes and when they leave (only when they changed); the boards refresh every couple of minutes.
-- In unpublished Studio, DataStores don't work, so the boards say so.
-- Studio-only test hook: set the workspace attribute "TestGlobalBoards" = true to switch to an in-memory store
-- filled with sample players (plus the real ones), so the boards can be checked.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)

local REFRESH_SECONDS = 120
local ROWS = 10
local GOLD = Color3.fromRGB(255, 194, 51)
local MEDALS = { "🥇", "🥈", "🥉" }

type Store = {
	SetAsync: (self: any, key: string, value: number) -> any,
	GetSortedAsync: (self: any, ascending: boolean, pageSize: number) -> any,
}
type Board = {
	stat: string,
	store: Store?,
	rows: { { rank: TextLabel, name: TextLabel, value: TextLabel } },
	status: TextLabel,
}

local GlobalBoards = {}

local boards: { Board } = {}
local written: { [string]: number } = {} -- "stat:userId" -> last value written
local names: { [number]: string } = {}

local function openStore(name: string): Store?
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(name)
	end)
	return if ok then store :: any else nil
end

local function valueOf(player: Player, stat: string): number
	return if stat == "Trophies" then Data.trophies(player) else Data.rebirths(player)
end

local function nameOf(userId: number): string
	local known = names[userId]
	if known then
		return known
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and typeof(name) == "string" then name else `Player {userId}`
	names[userId] = result
	return result
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = ""
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = parent
	return text
end

local function buildBoard(parent: Instance, position: Vector3, facing: Vector3, title: string, stat: string): Board
	local board = Instance.new("Part")
	board.Name = "GlobalBoard_" .. stat
	board.Anchored = true
	board.Size = Vector3.new(30, 20, 1)
	board.CFrame = CFrame.lookAt(position, position + facing)
	board.Color = Color3.fromRGB(28, 20, 50)
	board.Parent = parent
	local trim = Instance.new("Part")
	trim.Anchored = true
	trim.CanCollide = false
	trim.Size = Vector3.new(31, 21, 0.6)
	trim.CFrame = board.CFrame * CFrame.new(0, 0, 0.4)
	trim.Color = GOLD
	trim.Material = Enum.Material.Neon
	trim.Parent = parent

	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 25
	surface.LightInfluence = 0
	surface.Parent = board
	label(
		surface,
		{ Position = UDim2.fromScale(0, 0.02), Size = UDim2.fromScale(1, 0.12), Text = title, TextColor3 = GOLD }
	)
	local status = label(surface, {
		Position = UDim2.fromScale(0, 0.14),
		Size = UDim2.fromScale(1, 0.05),
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(200, 195, 225),
	})
	local list = Instance.new("Frame")
	list.Position = UDim2.fromScale(0.04, 0.21)
	list.Size = UDim2.fromScale(0.92, 0.77)
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.008, 0)
	layout.Parent = list
	list.Parent = surface
	local rows = {}
	for i = 1, ROWS do
		local frame = Instance.new("Frame")
		frame.LayoutOrder = i
		frame.Size = UDim2.fromScale(1, 0.092)
		frame.BackgroundColor3 = if i <= 3 then Color3.fromRGB(70, 52, 110) else Color3.fromRGB(45, 34, 80)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = frame
		frame.Parent = list
		table.insert(rows, {
			rank = label(frame, { Size = UDim2.fromScale(0.12, 1), Text = MEDALS[i] or `{i}.` }),
			name = label(
				frame,
				{
					Position = UDim2.fromScale(0.13, 0.08),
					Size = UDim2.fromScale(0.6, 0.84),
					TextXAlignment = Enum.TextXAlignment.Left,
				}
			),
			value = label(frame, {
				Position = UDim2.fromScale(0.72, 0.08),
				Size = UDim2.fromScale(0.26, 0.84),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = GOLD,
			}),
		})
	end
	return { stat = stat, store = openStore("AllTime_" .. stat), rows = rows, status = status }
end

-- Writes a player's scores (only the ones that changed since the last write, and only above zero).
function GlobalBoards.record(player: Player)
	if not Data.isLoaded(player) then
		return
	end
	for _, board in boards do
		local store = board.store
		local value = valueOf(player, board.stat)
		local key = `{board.stat}:{player.UserId}`
		if store and value > 0 and written[key] ~= value then
			local ok = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				written[key] = value
			end
		end
	end
end

local function refresh(board: Board)
	local store = board.store
	if not store then
		board.status.Text = "Publish the game to see all-time stats!"
		for _, row in board.rows do
			row.name.Text, row.value.Text = "", ""
		end
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, ROWS):GetCurrentPage()
	end)
	if not ok or typeof(page) ~= "table" then
		board.status.Text = "All-time stats show up once the game is published."
		return
	end
	board.status.Text = "Across every server · updates every 2 minutes"
	for i, row in board.rows do
		local entry = page[i]
		if entry then
			row.name.Text = nameOf(tonumber(entry.key) or 0)
			row.value.Text = (if board.stat == "Trophies" then "🏆 " else "⭐ ") .. Format.cash(entry.value):sub(2)
		else
			row.name.Text, row.value.Text = "", ""
		end
	end
end

-- An in-memory OrderedDataStore stand-in for Studio tests.
local function fakeStore(sample: { [string]: number }): Store
	local values: { [string]: number } = table.clone(sample)
	local fake = {}
	function fake.SetAsync(_self: any, key: string, value: number)
		values[key] = value
	end
	function fake.GetSortedAsync(_self: any, ascending: boolean, pageSize: number)
		local list = {}
		for key, value in values do
			table.insert(list, { key = key, value = value })
		end
		table.sort(list, function(a, b)
			return if ascending then a.value < b.value else a.value > b.value
		end)
		local page = {}
		for i = 1, math.min(pageSize, #list) do
			page[i] = list[i]
		end
		return {
			GetCurrentPage = function()
				return page
			end,
		}
	end
	return fake :: any
end

function GlobalBoards.init(parent: Instance)
	table.insert(
		boards,
		buildBoard(parent, Vector3.new(-40, 24, -96), Vector3.zAxis, "🏆 ALL-TIME TROPHIES", "Trophies")
	)
	table.insert(
		boards,
		buildBoard(parent, Vector3.new(40, 24, 96), -Vector3.zAxis, "⭐ ALL-TIME REBIRTHS", "Rebirths")
	)

	Players.PlayerRemoving:Connect(GlobalBoards.record)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				GlobalBoards.record(player)
			end
			for _, board in boards do
				refresh(board)
			end
			task.wait(REFRESH_SECONDS)
		end
	end)

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("TestGlobalBoards"):Connect(function()
			if workspace:GetAttribute("TestGlobalBoards") ~= true then
				return
			end
			names[1] = "SampleSally"
			names[2] = "SampleSam"
			names[3] = "SampleZoe"
			for _, board in boards do
				board.store = fakeStore({ ["1"] = 42, ["2"] = 17, ["3"] = 5 })
			end
			table.clear(written)
			for _, player in Players:GetPlayers() do
				GlobalBoards.record(player)
			end
			for _, board in boards do
				refresh(board)
			end
		end)
	end
end

return GlobalBoards
