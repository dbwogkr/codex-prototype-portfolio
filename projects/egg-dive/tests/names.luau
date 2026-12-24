-- 게임 설정의 이름들을 그림 글자로 굽기 위해 JSON 으로 내보냅니다.
local fs, luau, serde, process, rbx = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local C = luau.load(fs.readFile("src/shared/Config.luau"), { environment = { Color3 = rbx.Color3 } })()
local o = {}
for l, row in C.Pets do for r, n in row do o[`n_p{l}_{r}`] = n end end
for k, list in { layer = C.Layers, tool = C.Hammers, trail = C.Trails, treasure = C.Treasures, anvil = C.Anvils } do for i, x in list do o[`n_{k}{i}`] = x.name end end
fs.writeFile(process.args[1], serde.encode("json", o))
