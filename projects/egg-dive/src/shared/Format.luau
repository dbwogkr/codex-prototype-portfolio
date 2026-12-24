--!strict
local Format = {}
local UNITS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Format.short(n: number): string
	if n < 1000 then
		return if n < 10 and n % 1 >= 0.05 then string.format("%.1f", n) else tostring(math.floor(n + 0.0001))
	end
	local i = 1
	while n >= 1000 and i < #UNITS do
		n /= 1000
		i += 1
	end
	local text = if n >= 100 then string.format("%d", math.floor(n)) elseif n >= 10 then string.format("%.1f", math.floor(n * 10) / 10) else string.format("%.2f", math.floor(n * 100) / 100)
	if string.find(text, "%.") then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text .. UNITS[i]
end

function Format.comma(n: number): string
	local s = tostring(math.floor(n))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

-- 받침이 있으면 with, 없으면 without 을 붙입니다. 예: 피아노를 / 볼링공을
function Format.josa(word: string, with: string, without: string): string
	local last = utf8.codepoint(word, utf8.offset(word, -1) :: number)
	local closed = last >= 0xAC00 and last <= 0xD7A3 and (last - 0xAC00) % 28 ~= 0
	return word .. (if closed then with else without)
end

function Format.clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Format
