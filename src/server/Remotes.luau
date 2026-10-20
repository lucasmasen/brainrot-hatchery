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

folder.Parent = ReplicatedStorage

local Remotes = {}

function Remotes.notify(player: Player, text: string, kind: NoticeKind?)
	notifyEvent:FireClient(player, text, kind or "info")
end

function Remotes.notifyAll(text: string, kind: NoticeKind?)
	notifyEvent:FireAllClients(text, kind or "info")
end

return Remotes
