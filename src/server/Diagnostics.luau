--!strict
-- Server performance log. Every few seconds it records the server's frame time (Heartbeat) and how long the
-- once-a-second base update took, in the workspace attribute "ServerPerf". In live games it only warns in
-- the output when the server is actually slow. In Studio it also counts parts, lights and particles.
-- Studio-only test hook: set the workspace attribute "StressFill" = true to fill every free pad on every base
-- with glowing Epic+ brainrots (the worst case for parts and lights).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Plots = require(script.Parent.Plots)

local REPORT_SECONDS = 5
local SLOW_FRAME_MS = 40 -- average server frame time that counts as slow (60 fps is 16.7 ms)
local WARN_COOLDOWN = 60

local Diagnostics = {}

local function counts(): string
	local parts, lights, emitters, billboards = 0, 0, 0, 0
	for _, item in workspace:GetDescendants() do
		if item:IsA("BasePart") then
			parts += 1
		elseif item:IsA("Light") then
			lights += 1
		elseif item:IsA("ParticleEmitter") or item:IsA("Sparkles") or item:IsA("Trail") then
			emitters += 1
		elseif item:IsA("BillboardGui") then
			billboards += 1
		end
	end
	return `parts {parts} · lights {lights} · emitters {emitters} · billboards {billboards}`
end

local function stressFill()
	local rng = Random.new()
	local rarities = { "Epic", "Legendary", "Mythic", "Exotic" }
	local placed = 0
	for _, plot in Plots.all() do
		while Plots.freePad(plot) do
			local def = Catalog.randomOfRarity(rarities[rng:NextInteger(1, #rarities)] :: Catalog.RarityName, rng)
			if not def or not Plots.place(plot, def, nil, false, if rng:NextNumber() < 0.2 then "rainbow" else nil) then
				break
			end
			placed += 1
		end
	end
	print(`[Diagnostics] StressFill placed {placed} brainrots`)
end

function Diagnostics.init()
	local studio = RunService:IsStudio()
	local frames, total, worst = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		frames += 1
		total += dt
		worst = math.max(worst, dt)
	end)

	if studio then
		workspace:GetAttributeChangedSignal("StressFill"):Connect(function()
			if workspace:GetAttribute("StressFill") == true then
				stressFill()
			end
		end)
	end

	task.spawn(function()
		local lastWarn = -math.huge
		while true do
			task.wait(REPORT_SECONDS)
			local average = if frames > 0 then total / frames * 1000 else 0
			local report = string.format(
				"server frame %.1f ms avg / %.0f ms worst · base tick %.2f ms · %d players",
				average,
				worst * 1000,
				Plots.tickMs(),
				#Players:GetPlayers()
			)
			if studio then
				report ..= " · " .. counts()
			end
			workspace:SetAttribute("ServerPerf", report)
			if average > SLOW_FRAME_MS and os.clock() - lastWarn > WARN_COOLDOWN then
				lastWarn = os.clock()
				warn("[Diagnostics] Server is running slow: " .. report)
			end
			frames, total, worst = 0, 0, 0
		end
	end)
end

return Diagnostics
