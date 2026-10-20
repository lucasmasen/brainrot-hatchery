--!strict
-- Which mini-event is running right now. The server's Events module writes these workspace attributes;
-- anything (server or client) can read them without requiring Events:
--   EventId ("lucky" | "drop" | "double" | "frenzy"), EventName, EventEndsAt (server time),
--   NextEventName, NextEventAt (server time, for the countdown).

local EventState = {}

function EventState.active(): string?
	local id = workspace:GetAttribute("EventId")
	local endsAt = workspace:GetAttribute("EventEndsAt")
	if typeof(id) == "string" and typeof(endsAt) == "number" and workspace:GetServerTimeNow() < endsAt then
		return id
	end
	return nil
end

function EventState.is(id: string): boolean
	return EventState.active() == id
end

return EventState
