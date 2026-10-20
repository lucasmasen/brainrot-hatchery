--!strict
-- Turns big numbers into short kid-readable money text: 1500 -> "$1.5K".

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.cash(amount: number): string
	local value = math.floor(amount)
	if value < 1000 then
		return "$" .. tostring(value)
	end

	local index = 1
	local scaled = value
	while scaled >= 1000 and index < #SUFFIXES do
		scaled /= 1000
		index += 1
	end

	local text = (string.gsub(string.format("%.1f", scaled), "%.0$", ""))
	return "$" .. text .. SUFFIXES[index]
end

return Format
