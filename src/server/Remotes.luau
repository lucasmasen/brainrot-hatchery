--!strict
-- Server -> client messages, plus the client -> server inputs (settings, the phone gadget button, daily claim, merge, codes, base themes).
-- Everything else goes through ProximityPrompts or touch pads, which the server validates itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type NoticeKind = "info" | "good" | "bad" | "rare"

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = folder

local feedEvent = Instance.new("RemoteEvent")
feedEvent.Name = "Feed"
feedEvent.Parent = folder

local fxEvent = Instance.new("RemoteEvent")
fxEvent.Name = "Fx"
fxEvent.Parent = folder

-- The one client -> server remote: player settings. Settings.luau validates everything that arrives.
local setSettingEvent = Instance.new("RemoteEvent")
setSettingEvent.Name = "SetSetting"
setSettingEvent.Parent = folder

-- Phones: the big USE button asks to use the equipped gadget (a GUI tap can't activate a Tool on the server).
-- Gadgets.luau checks the gadget is really equipped and runs the same cooldown and range checks as a swing.
local useGadgetEvent = Instance.new("RemoteEvent")
useGadgetEvent.Name = "UseGadget"
useGadgetEvent.Parent = folder

-- Daily rewards: the CLAIM button. Daily.luau checks it hasn't been claimed today.
local claimDailyEvent = Instance.new("RemoteEvent")
claimDailyEvent.Name = "ClaimDaily"
claimDailyEvent.Parent = folder

-- Merge Machine: which brainrot to merge. Merge.luau checks reach, copies and rate.
local mergeEvent = Instance.new("RemoteEvent")
mergeEvent.Name = "Merge"
mergeEvent.Parent = folder

-- Codes: the code a player typed. Codes.luau checks it (length, known, not expired, not used, rate-limited).
local redeemCodeEvent = Instance.new("RemoteEvent")
redeemCodeEvent.Name = "RedeemCode"
redeemCodeEvent.Parent = folder

-- Base themes: ("buy" | "use", themeId). Themes.luau checks the theme exists, the price, and ownership.
local themeEvent = Instance.new("RemoteEvent")
themeEvent.Name = "Theme"
themeEvent.Parent = folder

folder.Parent = ReplicatedStorage

local Remotes = {}

function Remotes.notify(player: Player, text: string, kind: NoticeKind?)
	notifyEvent:FireClient(player, text, kind or "info")
end

function Remotes.notifyAll(text: string, kind: NoticeKind?)
	notifyEvent:FireAllClients(text, kind or "info")
end

-- A visual effect for one player (client Fx.luau draws it). Kinds:
--   punch {strength}, burst {position, color, size?}, coins {position, amount}, banner {text, color},
--   hatchStart {model}, hatchPop {model, color, size, big}, knockback {velocity}, text {position, text, color},
--   sound {text = sound name, size = pitch?}
export type FxPayload = {
	kind: string,
	model: Model?,
	big: boolean?,
	velocity: Vector3?,
	position: Vector3?,
	color: Color3?,
	size: number?,
	amount: number?,
	strength: number?,
	text: string?,
}

function Remotes.fx(player: Player, payload: FxPayload)
	fxEvent:FireClient(player, payload)
end

-- An effect everyone nearby should see (clients skip it if it's far from their camera).
function Remotes.fxAll(payload: FxPayload)
	fxEvent:FireAllClients(payload)
end

Remotes.setSetting = setSettingEvent
Remotes.useGadget = useGadgetEvent
Remotes.claimDaily = claimDailyEvent
Remotes.merge = mergeEvent
Remotes.redeemCode = redeemCodeEvent
Remotes.theme = themeEvent

-- Escapes text for a RichText label.
function Remotes.escape(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Wraps text in a RichText color tag (the text is escaped).
function Remotes.colored(text: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{Remotes.escape(text)}</font>`
end

-- Adds a line to everyone's top-right feed (Fortnite-style). `richText` must already be escaped.
function Remotes.feed(richText: string)
	feedEvent:FireAllClients(richText)
end

return Remotes
