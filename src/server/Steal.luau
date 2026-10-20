--!strict
-- Stealing: hold E on someone else's brainrot to pick it up and carry it over your head (you walk slower).
-- Get it inside your own base and it's yours. It goes back home if the owner touches you, you die,
-- you leave, or you run out of time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Speed = require(script.Parent.Speed)
local Streaks = require(script.Parent.Streaks)
local Signals = require(script.Parent.Signals)

type Carry = {
	placed: Plots.Placed,
	weld: WeldConstraint,
	humanoid: Humanoid,
	startedAt: number,
}

local Steal = {}

local carrying: { [Player]: Carry } = {}

local function finish(thief: Player, carry: Carry)
	carrying[thief] = nil
	carry.weld:Destroy()
	if carry.humanoid.Parent then
		carry.humanoid.WalkSpeed = Speed.walkSpeed(thief)
	end
	thief:SetAttribute("Carrying", nil)
end

local function sendBack(thief: Player, carry: Carry, reason: string)
	local placed = carry.placed
	finish(thief, carry)
	if placed.built.model.Parent then
		Plots.returnToPad(placed)
	end
	if thief.Parent then
		Remotes.notify(thief, reason, "bad")
	end
end

local function watchCarry(thief: Player, carry: Carry)
	local placed = carry.placed
	local victim = placed.plot.owner
	local victimBot = placed.plot.bot

	while carrying[thief] == carry do
		task.wait(0.1)

		if placed.built.model.Parent == nil or placed.plot.owner ~= victim or placed.plot.bot ~= victimBot then
			-- The owner left (or a player took over the bot's base) and it was cleared; the steal is off.
			finish(thief, carry)
			return
		end
		if thief.Parent == nil or carry.humanoid.Health <= 0 or carry.humanoid.Parent == nil then
			sendBack(thief, carry, "You dropped it!")
			return
		end
		if os.clock() - carry.startedAt > Config.CARRY_TIMEOUT then
			sendBack(thief, carry, "Too slow! It ran back home.")
			return
		end

		local thiefRoot = Plots.rootPart(thief)
		if thiefRoot == nil then
			sendBack(thief, carry, "You dropped it!")
			return
		end

		local victimRoot = if victim then Plots.rootPart(victim) else nil
		if victim and victimRoot and (victimRoot.Position - thiefRoot.Position).Magnitude <= Config.CATCH_DISTANCE then
			sendBack(thief, carry, `{victim.DisplayName} caught you!`)
			Remotes.feed(
				`{Remotes.colored(victim.DisplayName, Color3.fromRGB(75, 227, 107))} caught {Remotes.escape(
					thief.DisplayName
				)}!`
			)
			Remotes.notify(victim, `You got your {placed.name} back!`, "good")
			return
		end

		local home = Plots.get(thief)
		if home and Plots.isInside(home, thiefRoot.Position) then
			finish(thief, carry)
			if Plots.transfer(placed, home) then
				Remotes.notify(thief, `You stole {placed.name}!`, "good")
				local victimName = if victim then victim.DisplayName else victimBot or "a bot"
				Remotes.feed(
					`{Remotes.escape(thief.DisplayName)} stole {Remotes.colored(
						Plots.labelOf(placed),
						Plots.colorOf(placed)
					)} from {Remotes.escape(victimName)}`
				)
				Signals.stole:Fire(thief, placed.name, if victim then victim.DisplayName else victimBot or "a bot")
				Remotes.fx(thief, { kind = "punch", strength = 6 })
				Remotes.fx(thief, { kind = "banner", text = "YOINK! 🏃", color = Plots.colorOf(placed) })
				if victim then
					Remotes.notify(victim, `{thief.DisplayName} stole your {placed.name}!`, "bad")
				end
				Streaks.onSteal(thief, victim, placed.plot, placed.name, placed.sellValue)
			else
				Plots.returnToPad(placed)
				Remotes.notify(thief, "Your base is full! It ran back home.", "bad")
			end
			return
		end
	end
end

local function onStealRequested(thief: Player, placed: Plots.Placed)
	local victim = placed.plot.owner
	if (victim == nil and placed.plot.bot == nil) or placed.carrier ~= nil then
		return
	end
	if placed.protected then
		Remotes.notify(thief, "🛡️ That one's protected. It can't be stolen!", "bad")
		return
	end
	if carrying[thief] then
		Remotes.notify(thief, "You can only carry one at a time!", "bad")
		return
	end
	if Plots.isLocked(placed.plot) then
		Remotes.notify(thief, "That base is locked!", "bad")
		return
	end
	local home = Plots.get(thief)
	if home == nil or Plots.freePad(home) == nil then
		Remotes.notify(thief, "Your base is full! Sell a brainrot first.", "bad")
		return
	end

	local character = thief.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local thiefRoot = Plots.rootPart(thief)
	if humanoid == nil or humanoid.Health <= 0 or thiefRoot == nil then
		return
	end

	-- Lift it over the thief's head and weld it on.
	Plots.setCarrier(placed, thief)
	local root = placed.built.root
	placed.built.model:PivotTo(thiefRoot.CFrame * CFrame.new(0, 4, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = thiefRoot
	weld.Part1 = root
	weld.Parent = root
	root.Anchored = false

	humanoid.WalkSpeed = Speed.carrySpeed(thief)
	thief:SetAttribute("Carrying", placed.name)

	local carry: Carry = { placed = placed, weld = weld, humanoid = humanoid, startedAt = os.clock() }
	carrying[thief] = carry

	Remotes.notify(thief, "Run back to your base!", "info")
	Remotes.fx(thief, { kind = "sound", text = "grab" })
	if victim then
		Remotes.notify(victim, `{thief.DisplayName} is stealing your {placed.name}! Touch them to get it back!`, "bad")
	end

	task.spawn(watchCarry, thief, carry)
end

-- A thief got bonked: they drop what they're carrying and it flies back home.
-- Returns the dropped item's name, or nil if they weren't carrying anything.
function Steal.drop(thief: Player, byName: string): string?
	local carry = carrying[thief]
	if not carry then
		return nil
	end
	local name = carry.placed.name
	sendBack(thief, carry, `{byName} bonked you! You dropped it!`)
	return name
end

function Steal.init()
	Plots.setStealHandler(onStealRequested)
end

return Steal
