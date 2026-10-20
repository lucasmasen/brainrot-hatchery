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

-- An income multiplier: 1.5 -> "×1.5", 2.25 -> "×2.3", 3 -> "×3".
function Format.multiplier(value: number): string
	return "×" .. (string.gsub(string.format("%.1f", value), "%.0$", ""))
end

-- Seconds as a clock: 5 -> "0:05", 150 -> "2:30".
function Format.duration(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

return Format
