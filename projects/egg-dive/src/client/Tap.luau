-- 화면을 누르거나 E·스페이스·게임패드 A 를 누르는 순간을 기다립니다.
local UserInputService = game:GetService("UserInputService")
local UI = require(script.Parent:WaitForChild("UI"))

local Tap = {}
local screen = UI.screen("Tap", 49)
local KEYS = { [Enum.KeyCode.E] = true, [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true }

-- stop() 이 true 를 돌려주거나 timeout 초가 지나면 nil, 누르면 누른 시각(os.clock)을 돌려줍니다.
function Tap.wait(timeout, stop)
	local at = nil
	local cover = UI.make("TextButton", { Name = "Cover", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = screen })
	local a = cover.MouseButton1Down:Connect(function()
		at = at or os.clock()
	end)
	local b = UserInputService.InputBegan:Connect(function(input)
		if KEYS[input.KeyCode] then
			at = at or os.clock()
		end
	end)
	local limit = os.clock() + (timeout or 1e9)
	while not at and os.clock() < limit and not (stop and stop()) do
		task.wait()
	end
	a:Disconnect()
	b:Disconnect()
	cover:Destroy()
	return at
end

return Tap
