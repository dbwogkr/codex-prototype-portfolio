-- 서버 요청 창구 + 화면이 함께 보는 현재 상태
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local net = ReplicatedStorage:WaitForChild("Net", 60)
local remoteCall = net:WaitForChild("Call")
local remotePush = net:WaitForChild("Push")

-- onSync: 구매·부화처럼 서버가 전체 상태를 새로 보냈을 때만 실행됩니다. (매초 오르는 돈은 제외)
local Net = { state = nil, listeners = {}, onSync = nil }

function Net.call(name, arg)
	local ok, success, payload, extra = pcall(remoteCall.InvokeServer, remoteCall, name, arg)
	if not ok then
		warn("서버 요청 실패", name, success)
		return false, "연결이 불안정해요. 다시 시도해 주세요"
	end
	return success, payload, extra
end

function Net.onChange(fn)
	table.insert(Net.listeners, fn)
	if Net.state then
		task.spawn(fn, Net.state)
	end
end

local function notify()
	for _, fn in Net.listeners do
		task.spawn(fn, Net.state)
	end
end

function Net.load()
	while true do
		local ok, state, extra = Net.call("load")
		if ok then
			Net.state = state
			notify()
			return state, extra
		end
		task.wait(0.4)
	end
end

remotePush.OnClientEvent:Connect(function(kind, a, b, c)
	if not Net.state then
		return
	end
	if kind == "cash" then
		Net.state.cash, Net.state.rate, Net.state.giftSeconds = a, b, c
	elseif kind == "state" then
		local pets = Net.state.pets
		Net.state = a
		Net.state.pets = a.pets or pets
	end
	notify()
	if kind == "state" and Net.onSync then
		Net.onSync()
	end
end)

return Net
