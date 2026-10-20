--!strict
-- Server -> client messages. Clients never send anything; every action goes through ProximityPrompts or
-- touch pads, which the server validates itself.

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

folder.Parent = ReplicatedStorage

local Remotes = {}

function Remotes.notify(player: Player, text: string, kind: NoticeKind?)
	notifyEvent:FireClient(player, text, kind or "info")
end

function Remotes.notifyAll(text: string, kind: NoticeKind?)
	notifyEvent:FireAllClients(text, kind or "info")
end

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
