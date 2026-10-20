--!strict
-- Server-side events that features can listen to without requiring each other (tutorial, quests, streaks…).
-- Fire with :Fire(...), listen with .Event:Connect(...).

local function event(name: string): BindableEvent
	local bindable = Instance.new("BindableEvent")
	bindable.Name = name
	return bindable
end

return {
	bought = event("Bought"), -- (player: Player, eggId: string)
	collected = event("Collected"), -- (player: Player, amount: number)
	stole = event("Stole"), -- (thief: Player, itemName: string, victimName: string)
	hatched = event("Hatched"), -- (owner: Player?, brainrotId: string, eggId: string)
	bonked = event("Bonked"), -- (swinger: Player)
	brawled = event("Brawled"), -- (player: Player, won: boolean)
}
