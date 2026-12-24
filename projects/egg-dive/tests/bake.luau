-- 마을 맵을 미리 만들어 assets/Map.rbxm 으로 저장합니다. 스튜디오에서 열자마자 맵이 보이게 하기 위해서입니다.
local E = require("./engine")
local fs = require("@lune/fs")
local rbx = require("@lune/roblox")
E.addFolder("src/shared", E.service("ReplicatedStorage"), "Shared")
local server = E.addFolder("src/server", E.service("ServerScriptService"), "Server")
local holder = E.new("Folder")
local map = E.requireAs("server", server.World).build(holder)
local count = 0
local made = {}
local function convert(o)
	local st = E.state[o]
	local r = rbx.Instance.new(st.class)
	made[o] = r
	count += 1
	for k, v in st.props do
		if k ~= "PrimaryPart" and k ~= "WorldPivot" and typeof(v) ~= "table" then
			local ok, err = pcall(function() r[k] = v end)
			if not ok then error(`{st.class}.{k}: {err}`) end
		end
	end
	for k, v in st.attrs do r:SetAttribute(k, v) end
	for _, c in st.children do convert(c).Parent = r end
	return r
end
local real = convert(map)
for o, r in made do local pp = E.state[o].props.PrimaryPart if pp then r.PrimaryPart = made[pp] end end
fs.writeFile("assets/Map.rbxm", rbx.serializeModel({ real }))
print(`맵 저장: 인스턴스 {count}개`)
