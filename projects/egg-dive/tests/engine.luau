-- 로블록스 스튜디오 없이 게임을 돌려 보기 위한 모의 엔진.
-- 공식 API 목록(API-Dump.json)과 대조하여 없는 속성·메서드·잘못된 값 형식을 오류로 처리합니다.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local rbx = require("@lune/roblox")

local E = { errors = {}, warnings = {}, now = 0, threads = {}, context = "server", tweens = {} }

---------------------------------------------------------------- API 목록
local dump = serde.decode("json", fs.readFile(process.env.API_DUMP or "API-Dump.json"))
local classes = {}
for _, c in dump.Classes do
	local entry = { name = c.Name, super = c.Superclass, members = {}, tags = {} }
	for _, t in c.Tags or {} do if type(t) == "string" then entry.tags[t] = true end end
	for _, m in c.Members do
		local tags = {}
		for _, t in m.Tags or {} do if type(t) == "string" then tags[t] = true end end
		entry.members[m.Name] = { kind = m.MemberType, value = m.ValueType, tags = tags, security = m.Security }
	end
	classes[c.Name] = entry
end
local memberCache = {}
local function member(class, name)
	local key = class .. "." .. name
	local hit = memberCache[key]
	if hit ~= nil then return hit or nil end
	local c = classes[class]
	while c do
		if c.members[name] then memberCache[key] = c.members[name]; return c.members[name] end
		c = classes[c.super]
	end
	memberCache[key] = false
	return nil
end
local isaCache = {}
local function isA(class, target)
	local key = class .. ">" .. target
	if isaCache[key] == nil then
		assert(classes[target], `IsA: 없는 클래스 {target}`)
		local c, found = classes[class], false
		while c do if c.name == target then found = true break end c = classes[c.super] end
		isaCache[key] = found
	end
	return isaCache[key]
end
E.isA = isA

---------------------------------------------------------------- 스케줄러 (가상 시간)
local function report(co, err)
	table.insert(E.errors, tostring(err) .. "\n" .. debug.traceback(co))
end
local function resume(co, ...)
	if coroutine.status(co) ~= "suspended" then return end
	local before = E.context
	E.context = E.threadContext[co] or before
	local ok, err = coroutine.resume(co, ...)
	E.context = before
	if not ok then report(co, err) end
end
E.threadContext = setmetatable({}, { __mode = "k" })
local seq = 0
local function schedule(co, at, ...)
	seq += 1
	table.insert(E.threads, { co = co, at = at, start = E.now, seq = seq, args = table.pack(...) })
end
local task_ = {}
local function toThread(f)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	if not E.threadContext[co] then E.threadContext[co] = E.context end
	return co
end
function task_.spawn(f, ...) local co = toThread(f) resume(co, ...) return co end
function task_.defer(f, ...) local co = toThread(f) schedule(co, E.now, ...) return co end
function task_.delay(t, f, ...) local co = toThread(f) schedule(co, E.now + (t or 0), ...) return co end
function task_.wait(t)
	assert(t == nil or type(t) == "number", "task.wait 인수는 숫자여야 합니다")
	local start = E.now
	schedule(coroutine.running(), E.now + math.max(t or 0, 1 / 1000))
	coroutine.yield()
	return E.now - start
end
function task_.cancel(co)
	for i = #E.threads, 1, -1 do if E.threads[i].co == co then table.remove(E.threads, i) end end
	if coroutine.status(co) == "suspended" then pcall(coroutine.close, co) end
end
E.task = task_

---------------------------------------------------------------- 신호
local Signal = {}
Signal.__index = Signal
local function newSignal(name) return setmetatable({ name = name, conns = {}, waiting = {} }, Signal) end
function Signal:Connect(fn)
	assert(type(fn) == "function", `{self.name}:Connect 에 함수가 아닌 값`)
	local conn = { Connected = true, fn = fn, ctx = E.context }
	function conn.Disconnect(c) c.Connected = false local i = table.find(self.conns, c) if i then table.remove(self.conns, i) end end
	table.insert(self.conns, conn)
	return conn
end
function Signal:Once(fn) local c c = self:Connect(function(...) c:Disconnect() fn(...) end) return c end
function Signal:Wait() table.insert(self.waiting, coroutine.running()) return coroutine.yield() end
function Signal:Fire(...)
	if E.deferred and not self.now then
		local args = table.pack(...)
		local list, w = table.clone(self.conns), self.waiting
		self.waiting = {}
		for _, c in list do
			local co = coroutine.create(function() if c.Connected then c.fn(table.unpack(args, 1, args.n)) end end)
			E.threadContext[co] = c.ctx
			schedule(co, E.now, nil)
		end
		for _, co in w do schedule(co, E.now, table.unpack(args, 1, args.n)) end
		return
	end
	for _, c in table.clone(self.conns) do
		if c.Connected then
			local co = coroutine.create(c.fn)
			E.threadContext[co] = c.ctx
			resume(co, ...)
		end
	end
	local w = self.waiting
	self.waiting = {}
	for _, co in w do resume(co, ...) end
end
E.newSignal = newSignal

---------------------------------------------------------------- 인스턴스
local meta, state = {}, setmetatable({}, { __mode = "k" })
local methods, overrides = {}, {}
E.state = state
local defaultCache, realCache = {}, {}
local function typeName(v)
	local t = typeof(v)
	if t == "table" and state[v] then return "Instance" end
	return t
end
E.typeof = typeName
local ZERO = { int = 0, int64 = 0, float = 0, double = 0, string = "", bool = false, Content = "", ContentId = "" }
local FORCE = {
	Sound = { Playing = false, TimeLength = 60, IsPlaying = false, IsLoaded = true, TimePosition = 0, PlaybackLoudness = 0 },
	Camera = { ViewportSize = rbx.Vector2.new(1280, 720), FieldOfView = 70, CFrame = rbx.CFrame.new(0, 10, 20) },
	Humanoid = { Health = 100, WalkSpeed = 16 },
	GuiObject = { AbsoluteSize = rbx.Vector2.new(100, 50), AbsolutePosition = rbx.Vector2.new(0, 0) },
	ScreenGui = { AbsoluteSize = rbx.Vector2.new(1280, 720) },
	ScrollingFrame = { AbsoluteCanvasSize = rbx.Vector2.new(100, 100) },
	UIListLayout = { AbsoluteContentSize = rbx.Vector2.new(100, 100) },
	UIGridLayout = { AbsoluteContentSize = rbx.Vector2.new(100, 100) },
	UserInputService = { TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, GamepadEnabled = false },
	BasePart = { CFrame = rbx.CFrame.new(), Position = rbx.Vector3.zero },
}
local function default(class, name, info)
	local key = class .. "." .. name
	if defaultCache[key] ~= nil then return defaultCache[key].v end
	local v
	local c = classes[class]
	while c do if FORCE[c.name] and FORCE[c.name][name] ~= nil then v = FORCE[c.name][name] break end c = classes[c.super] end
	if v == nil then
		if realCache[class] == nil then
			local ok, inst = pcall(rbx.Instance.new, class)
			realCache[class] = if ok then inst else false
		end
		if realCache[class] then
			local ok, got = pcall(function() return realCache[class][name] end)
			if ok and typeof(got) ~= "Instance" then v = got end
		end
		if v == nil then v = ZERO[info.value.Name] end
	end
	defaultCache[key] = { v = v }
	return v
end

local SIMPLE = { string = "string", bool = "boolean", int = "number", int64 = "number", float = "number", double = "number",
	ContentId = "string", Content = "string" }
local function checkType(class, name, info, value)
	local vt = info.value
	if vt.Category == "Class" then
		if value ~= nil and not (state[value] and isA(state[value].class, vt.Name)) then error(`{class}.{name} 에는 {vt.Name} 이(가) 필요합니다 (받은 값: {typeName(value)})`, 4) end
	elseif vt.Category == "Enum" then
		if typeName(value) == "EnumItem" then
			if tostring(value.EnumType) ~= vt.Name and tostring(value.EnumType) ~= "Enum." .. vt.Name then error(`{class}.{name} 에 잘못된 Enum {tostring(value)} (필요: {vt.Name})`, 4) end
		else error(`{class}.{name} 에는 Enum.{vt.Name} 이 필요합니다 (받은 값: {typeName(value)})`, 4) end
	else
		local want = SIMPLE[vt.Name] or string.gsub(vt.Name, "^Optional", "")
		if want == "CoordinateFrame" then want = "CFrame" end
		if typeName(value) ~= want and not (want == "string" and type(value) == "number") then
			error(`{class}.{name} 에는 {want} 이(가) 필요합니다 (받은 값: {typeName(value)} {tostring(value)})`, 4)
		end
		if type(value) == "number" and value ~= value then error(`{class}.{name} 에 NaN`, 4) end
	end
end

local function new(class)
	local obj = setmetatable({}, meta)
	state[obj] = { class = class, props = { Name = class }, children = {}, signals = {}, attrs = {}, custom = {} }
	return obj
end
E.new = new
local function signalOf(st, name)
	if not st.signals[name] then st.signals[name] = newSignal(name) end
	return st.signals[name]
end
E.fire = function(obj, name, ...) signalOf(state[obj], name):Fire(...) end
local function changed(obj, name)
	local s = state[obj].signals["Changed:" .. name]
	if s then s:Fire() end
end
E.rawset = function(obj, name, value) state[obj].props[name] = value changed(obj, name) end

function meta.__index(obj, name)
	local st = state[obj]
	if st.custom[name] ~= nil then return st.custom[name] end
	local info = member(st.class, name)
	if info then
		if info.kind == "Property" then
			local read = if type(info.security) == "table" then info.security.Read else info.security
			if read and read ~= "None" then error(`{st.class}.{name} 은 읽을 권한이 없습니다 ({read})`, 2) end
			if name == "Parent" then return st.parent end
			if name == "ClassName" then return st.class end
			if name == "Position" and isA(st.class, "BasePart") then return obj.CFrame.Position end
			if name == "AbsolutePosition" or name == "AbsoluteSize" then return st.props[name] or default(st.class, name, info) end
			local v = st.props[name]
			if v ~= nil then return v end
			return default(st.class, name, info)
		elseif info.kind == "Function" then
			local c = classes[st.class]
			while c do
				if methods[c.name] and methods[c.name][name] then return methods[c.name][name] end
				c = classes[c.super]
			end
			error(`모의 엔진에 {st.class}:{name}() 이 구현되지 않았습니다`, 2)
		elseif info.kind == "Event" then
			return signalOf(st, name)
		elseif info.kind == "Callback" then
			error(`{st.class}.{name} 콜백은 읽을 수 없습니다`, 2)
		end
	end
	for _, ch in st.children do if state[ch].props.Name == name then return ch end end
	error(`{name} is not a valid member of {st.class} "{E.path(obj)}"`, 2)
end

function E.path(obj)
	local names = {}
	while obj do table.insert(names, 1, state[obj].props.Name) obj = state[obj].parent end
	return table.concat(names, ".")
end

local function setParent(obj, parent)
	local st = state[obj]
	if st.destroyed and parent then error(`파괴된 {st.class} 의 Parent 를 바꿀 수 없습니다`, 3) end
	if st.parent == parent then return end
	local p = parent
	while p do if p == obj then error("순환 Parent", 3) end p = state[p].parent end
	if st.parent then
		local list = state[st.parent].children
		local old = st.parent
		table.remove(list, table.find(list, obj))
		st.parent = nil
		signalOf(state[old], "ChildRemoved"):Fire(obj)
	end
	if parent then
		if st.class == "UIScale" then for _, c in state[parent].children do if state[c].class == "UIScale" then error(`UIScale 이 두 개입니다: {E.path(parent)}`, 3) end end end
		st.parent = parent
		table.insert(state[parent].children, obj)
		signalOf(state[parent], "ChildAdded"):Fire(obj)
		local a = parent
		while a do
			if state[a].signals.DescendantAdded then state[a].signals.DescendantAdded:Fire(obj) end
			a = state[a].parent
		end
	end
	changed(obj, "Parent")
end

function meta.__newindex(obj, name, value)
	local st = state[obj]
	local info = member(st.class, name)
	if not info then error(`{name} is not a valid member of {st.class} "{E.path(obj)}"`, 2) end
	if info.kind == "Callback" then st.custom["_cb_" .. name] = { fn = value, ctx = E.context } return end
	if info.kind ~= "Property" then error(`{st.class}.{name} 에는 값을 넣을 수 없습니다`, 2) end
	if info.tags.ReadOnly or info.tags.NotScriptable then error(`{st.class}.{name} 은 읽기 전용입니다`, 2) end
	local write = if type(info.security) == "table" then info.security.Write else info.security
	if write and write ~= "None" then error(`{st.class}.{name} 은 쓸 권한이 없습니다 ({write})`, 2) end
	if info.tags.Deprecated then E.warnings[`더 이상 권장되지 않는 속성: {st.class}.{name}`] = true end
	if name == "TextSize" and value > 100 then error("TextSize 는 100 이하여야 합니다", 2) end
	if name == "Parent" then
		if value ~= nil and not state[value] then error("Parent 에 인스턴스가 아닌 값", 2) end
		return setParent(obj, value)
	end
	checkType(st.class, name, info, value)
	if name == "Position" and isA(st.class, "BasePart") then
		st.props.CFrame = obj.CFrame.Rotation + value
		return
	end
	if name == "WorldPivot" then st.props.WorldPivot = value return end
	if type(value) == "number" and (info.value.Name == "int" or info.value.Name == "int64") then value = math.floor(value) end
	if st.props[name] == value then return end
	st.props[name] = value
	changed(obj, name)
end
meta.__tostring = function(obj) return state[obj].props.Name end

---------------------------------------------------------------- 공통 메서드
local I = {}
methods.Instance = I
function I.GetChildren(o) return table.clone(state[o].children) end
function I.GetDescendants(o)
	local out = {}
	local function walk(x) for _, c in state[x].children do table.insert(out, c) walk(c) end end
	walk(o)
	return out
end
function I.IsA(o, c) return isA(state[o].class, c) end
function I.FindFirstChild(o, name, recursive)
	assert(type(name) == "string", "FindFirstChild 인수는 문자열이어야 합니다")
	for _, c in state[o].children do if state[c].props.Name == name then return c end end
	if recursive then for _, c in state[o].children do local r = I.FindFirstChild(c, name, true) if r then return r end end end
	return nil
end
function I.FindFirstChildOfClass(o, class) assert(classes[class]) for _, c in state[o].children do if state[c].class == class then return c end end return nil end
function I.FindFirstChildWhichIsA(o, class, rec)
	for _, c in state[o].children do if isA(state[c].class, class) then return c end end
	if rec then for _, c in state[o].children do local r = I.FindFirstChildWhichIsA(c, class, true) if r then return r end end end
	return nil
end
function I.FindFirstAncestorOfClass(o, class) local p = state[o].parent while p do if state[p].class == class then return p end p = state[p].parent end return nil end
function I.WaitForChild(o, name, timeout)
	local start = E.now
	while true do
		local c = I.FindFirstChild(o, name)
		if c then return c end
		if timeout and E.now - start > timeout then return nil end
		if not timeout and E.now - start > 20 then error(`WaitForChild 무한 대기: {E.path(o)}.{name}`, 2) end
		task_.wait(0.05)
	end
end
function I.IsDescendantOf(o, a) local p = state[o].parent while p do if p == a then return true end p = state[p].parent end return false end
function I.IsAncestorOf(o, d) return I.IsDescendantOf(d, o) end
function I.GetFullName(o) return E.path(o) end
function I.ClearAllChildren(o) for _, c in table.clone(state[o].children) do I.Destroy(c) end end
function I.Destroy(o)
	local st = state[o]
	if st.destroyed then return end
	signalOf(st, "Destroying"):Fire()
	for _, c in table.clone(st.children) do I.Destroy(c) end
	setParent(o, nil)
	st.destroyed = true
	for _, s in st.signals do s.conns = {} end
end
function I.Clone(o)
	if o.Archivable == false then return nil end
	local map = {}
	local function copy(x)
		local st = state[x]
		local n = new(st.class)
		local ns = state[n]
		map[x] = n
		ns.props = table.clone(st.props)
		ns.attrs = table.clone(st.attrs)
		for _, c in st.children do local cc = copy(c) state[cc].parent = n table.insert(ns.children, cc) end
		return n
	end
	local root = copy(o)
	for _, n in map do for k, v in state[n].props do if type(v) == "table" and map[v] then state[n].props[k] = map[v] end end end
	return root
end
local ATTR = { string = true, boolean = true, number = true, Vector3 = true, Vector2 = true, Color3 = true, CFrame = true, UDim = true, UDim2 = true, NumberRange = true, BrickColor = true, EnumItem = true, ["nil"] = true }
function I.SetAttribute(o, k, v)
	assert(ATTR[typeName(v)], `속성(Attribute)에 넣을 수 없는 형식: {typeName(v)}`)
	assert(string.match(k, "^[%w_]+$"), "잘못된 Attribute 이름")
	if state[o].attrs[k] == v then return end
	state[o].attrs[k] = v
	local s = state[o].signals["Attr:" .. k]
	if s then s:Fire() end
end
function I.GetAttribute(o, k) return state[o].attrs[k] end
function I.GetAttributes(o) return table.clone(state[o].attrs) end
function I.GetAttributeChangedSignal(o, k) return signalOf(state[o], "Attr:" .. k) end
function I.GetPropertyChangedSignal(o, k)
	assert(member(state[o].class, k), `{state[o].class}.{k} 속성이 없습니다`)
	return signalOf(state[o], "Changed:" .. k)
end

---------------------------------------------------------------- 모형과 부품
local function partsOf(o) local out = {} for _, d in I.GetDescendants(o) do if isA(state[d].class, "BasePart") then table.insert(out, d) end end return out end
local function bounds(o)
	local lo, hi = rbx.Vector3.new(math.huge, math.huge, math.huge), rbx.Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in partsOf(o) do
		local cf, s = p.CFrame, p.Size / 2
		local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
		local e = rbx.Vector3.new(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(b.X) * s.Z, math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(b.Y) * s.Z, math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(b.Z) * s.Z)
		lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
	end
	return lo, hi
end
methods.PVInstance = {
	GetPivot = function(o)
		if isA(state[o].class, "BasePart") then return o.CFrame end
		local pp = state[o].props.PrimaryPart
		if pp then return pp.CFrame end
		if state[o].props.WorldPivot then return state[o].props.WorldPivot end
		local lo, hi = bounds(o)
		return rbx.CFrame.new((lo + hi) / 2)
	end,
	PivotTo = function(o, cf)
		assert(typeName(cf) == "CFrame", "PivotTo 에는 CFrame 이 필요합니다")
		if isA(state[o].class, "BasePart") then o.CFrame = cf return end
		local pivot = o:GetPivot()
		for _, p in partsOf(o) do state[p].props.CFrame = cf * pivot:ToObjectSpace(p.CFrame) end
		state[o].props.WorldPivot = cf
	end,
}
methods.Model = {
	GetExtentsSize = function(o) local lo, hi = bounds(o) return hi - lo end,
	GetBoundingBox = function(o) local lo, hi = bounds(o) return rbx.CFrame.new((lo + hi) / 2), hi - lo end,
	GetScale = function(o) return state[o].scale or 1 end,
	ScaleTo = function(o, s)
		assert(s > 0, "ScaleTo 는 0보다 커야 합니다")
		local k = s / (state[o].scale or 1)
		local pivot = o:GetPivot()
		for _, p in partsOf(o) do
			local rel = pivot:ToObjectSpace(p.CFrame)
			state[p].props.Size = p.Size * k
			state[p].props.CFrame = pivot * (rel.Rotation + rel.Position * k)
		end
		state[o].scale = s
	end,
}
methods.BasePart = { GetMass = function(p) return p.Size.X * p.Size.Y * p.Size.Z end, ApplyImpulse = function() end }

---------------------------------------------------------------- 서비스
local game_ = new("DataModel")
state[game_].props.Name = "Game"
E.game = game_
local services = {}
local function service(name)
	if services[name] then return services[name] end
	assert(classes[name] and (classes[name].tags.Service or name == "Workspace"), `없는 서비스: {name}`)
	local s = new(name)
	services[name] = s
	state[s].parent = game_
	table.insert(state[game_].children, s)
	return s
end
E.service = service
methods.ServiceProvider = { GetService = function(_, n) return service(n) end }
methods.DataModel = { BindToClose = function(_, f) E.onClose = E.onClose or {} table.insert(E.onClose, f) end, IsLoaded = function() return true end }
state[game_].custom.JobId = "test-job"
local ws = service("Workspace")
state[game_].custom.Workspace = ws
local cam = new("Camera")
if process.env.VIEW then local w, h = string.match(process.env.VIEW, "(%d+)x(%d+)") state[cam].props.ViewportSize = rbx.Vector2.new(tonumber(w), tonumber(h)) end
E.deferred = process.env.DEFERRED == "1"
state[cam].props.Name = "Camera"
cam.Parent = ws
state[ws].props.CurrentCamera = cam
methods.Workspace = { GetServerTimeNow = function() return 1_700_000_000 + E.now end }
methods.WorldRoot = { Raycast = function() return nil end }
methods.Camera = {
	WorldToViewportPoint = function(c, p)
		local rel = c.CFrame:PointToObjectSpace(p)
		local vs = c.ViewportSize
		local f = vs.Y / 2 / math.tan(math.rad(c.FieldOfView) / 2)
		local z = -rel.Z
		return rbx.Vector3.new(vs.X / 2 + rel.X / z * f, vs.Y / 2 - rel.Y / z * f, z), z > 0
	end,
}
methods.RunService = {
	IsStudio = function() return true end, IsServer = function() return E.context == "server" end, IsClient = function() return E.context == "client" end, IsRunning = function() return true end,
	BindToRenderStep = function(_, name, pri, fn) assert(type(pri) == "number") E.bound = E.bound or {} E.bound[name] = { pri = pri, fn = fn } end,
	UnbindFromRenderStep = function(_, name) assert(E.bound and E.bound[name], `묶이지 않은 RenderStep: {name}`) E.bound[name] = nil end,
}
methods.HttpService = {
	JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, v) return serde.decode("json", v) end,
	GenerateGUID = function() seq += 1 return string.format("guid-%d-%d", seq, math.random(1, 1e9)) end,
}
local function numericInfo(v) local t = typeName(v) return t end
local function lerp(a, b, t)
	local ty = typeName(a)
	if ty == "number" then return a + (b - a) * t end
	if ty == "boolean" or ty == "EnumItem" then return if t >= 1 then b else a end
	if ty == "UDim2" then return rbx.UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * t, a.X.Offset + (b.X.Offset - a.X.Offset) * t, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t) end
	return a:Lerp(b, t)
end
methods.TweenService = {
	Create = function(_, inst, info, goals)
		assert(state[inst], "Tween 대상이 인스턴스가 아닙니다")
		assert(type(info) == "table" and info.isTweenInfo, "TweenInfo 가 필요합니다")
		for k, v in goals do
			local m = member(state[inst].class, k)
			assert(m and m.kind == "Property", `Tween: {state[inst].class}.{k} 속성이 없습니다`)
			checkType(state[inst].class, k, m, v)
		end
		local t = new("Tween")
		state[t].tween = { inst = inst, info = info, goals = goals }
		return t
	end,
	GetValue = function(_, a, style, dir)
		assert(typeName(style) == "EnumItem" and typeName(dir) == "EnumItem")
		return E.ease(a, style.Name, dir.Name)
	end,
}
function E.ease(a, style, dir)
	a = math.clamp(a, 0, 1)
	local function inn(x)
		if style == "Linear" then return x elseif style == "Quad" then return x ^ 2 elseif style == "Cubic" then return x ^ 3 elseif style == "Quart" then return x ^ 4 elseif style == "Quint" then return x ^ 5
		elseif style == "Sine" then return 1 - math.cos(x * math.pi / 2) elseif style == "Exponential" then return if x == 0 then 0 else 2 ^ (10 * x - 10)
		elseif style == "Back" then return 2.70158 * x ^ 3 - 1.70158 * x ^ 2
		elseif style == "Elastic" then return if x == 0 or x == 1 then x else -(2 ^ (10 * x - 10)) * math.sin((x * 10 - 10.75) * (2 * math.pi) / 3)
		elseif style == "Bounce" then local y = 1 - x local n, d = 7.5625, 2.75 local r if y < 1 / d then r = n * y * y elseif y < 2 / d then y -= 1.5 / d r = n * y * y + .75 elseif y < 2.5 / d then y -= 2.25 / d r = n * y * y + .9375 else y -= 2.625 / d r = n * y * y + .984375 end return 1 - r end
		return x
	end
	if dir == "In" then return inn(a) elseif dir == "Out" then return 1 - inn(1 - a) end
	return if a < 0.5 then inn(a * 2) / 2 else 1 - inn((1 - a) * 2) / 2
end
methods.TweenBase = {
	Play = function(t)
		local tw = state[t].tween
		tw.from = {}
		for k in tw.goals do
			tw.from[k] = tw.inst[k]
			assert(tw.from[k] ~= nil, `Tween 시작값 없음: {k}`)
			for other in E.tweens do if other ~= t and state[other].tween.inst == tw.inst and state[other].tween.goals[k] ~= nil then state[other].tween.goals = table.clone(state[other].tween.goals) state[other].tween.goals[k] = nil end end
		end
		tw.t0 = E.now + tw.info.DelayTime
		E.tweens[t] = true
	end,
	Cancel = function(t) E.tweens[t] = nil end, Pause = function(t) E.tweens[t] = nil end,
}
local function stepTweens()
	for t in table.clone(E.tweens) do
		local tw = state[t].tween
		if E.tweens[t] and E.now >= tw.t0 then
			local d = math.max(tw.info.Time, 1e-6)
			local cycles = (E.now - tw.t0) / d
			local total = if tw.info.RepeatCount < 0 then math.huge else (tw.info.RepeatCount + 1) * (if tw.info.Reverses then 2 else 1)
			local done = cycles >= total
			local a
			if done then a = if tw.info.Reverses then 0 else 1 else
				local n = math.floor(cycles)
				a = cycles - n
				if tw.info.Reverses and n % 2 == 1 then a = 1 - a end
			end
			local e = if done then a else E.ease(a, tw.info.EasingStyle.Name, tw.info.EasingDirection.Name)
			if not state[tw.inst].destroyed then
				for k, goal in tw.goals do tw.inst[k] = if e == 1 then goal else lerp(tw.from[k], goal, e) end
			end
			if done then E.tweens[t] = nil signalOf(state[t], "Completed"):Fire(rbx.Enum.PlaybackState.Completed) end
		end
	end
end
E.sounds = {}
methods.Sound = {
	Play = function(s) assert(string.match(s.SoundId, "^rbxassetid://%d+$"), `잘못된 SoundId: {s.SoundId}`) E.rawset(s, "Playing", true) E.rawset(s, "IsPlaying", true) table.insert(E.sounds, { t = E.now, id = s.SoundId, name = s.Name }) end,
	Stop = function(s) E.rawset(s, "Playing", false) E.rawset(s, "IsPlaying", false) end, Pause = function(s) E.rawset(s, "Playing", false) end, Resume = function(s) E.rawset(s, "Playing", true) end,
}
methods.SoundService = { PlayLocalSound = function(_, s) s:Play() end }
methods.ParticleEmitter = { Emit = function(_, n) assert(type(n) == "number") end, Clear = function() end }
methods.Debris = { AddItem = function(_, i, t) task_.delay(t or 10, function() if not state[i].destroyed then I.Destroy(i) end end) end }
methods.ContentProvider = { PreloadAsync = function(_, list) assert(type(list) == "table") end }
methods.StarterGui = { SetCoreGuiEnabled = function(_, t, b) assert(typeName(t) == "EnumItem" and type(b) == "boolean") end, SetCore = function() end }
methods.UserInputService = { IsKeyDown = function() return false end, GetLastInputType = function() return rbx.Enum.UserInputType.Keyboard end }
methods.GuiService = { GetGuiInset = function() return rbx.Vector2.new(0, 58), rbx.Vector2.zero end }
methods.ContextActionService = { BindAction = function(_, n, f) assert(type(f) == "function") end, UnbindAction = function() end, BindActionAtPriority = function() end }
methods.HapticService = { SetMotor = function() end, IsVibrationSupported = function() return false end }
methods.CollectionService = {
	AddTag = function(_, o, t) state[o].tags = state[o].tags or {} state[o].tags[t] = true end, HasTag = function(_, o, t) return state[o].tags ~= nil and state[o].tags[t] == true end,
}
methods.Humanoid = { MoveTo = function() end, ApplyDescription = function() end }
methods.DataStoreOptions = { SetExperimentalFeatures = function() end }
methods.DataStoreSetOptions = { SetMetadata = function() end }
methods.MessagingService = { SubscribeAsync = function() return { Disconnect = function() end } end, PublishAsync = function() end }
methods.GuiObject = { TweenPosition = function() error("쓰지 않는 메서드") end }

---------------------------------------------------------------- 통신: 실제 전송처럼 값을 복사하고 보낼 수 없는 값은 걸러 냅니다.
local function transmit(v, depth)
	depth = depth or 0
	assert(depth < 20, "전송 표가 너무 깊습니다")
	if type(v) == "table" and not state[v] then
		local hasNum, hasStr, n = false, false, 0
		for k in v do if type(k) == "number" then hasNum = true n += 1 elseif type(k) == "string" then hasStr = true else error(`전송할 수 없는 키 {typeName(k)}`) end end
		assert(not (hasNum and hasStr), "숫자 키와 문자 키가 섞인 표는 전송되지 않습니다")
		assert(not hasNum or n == #v, "중간이 빈 배열은 전송되지 않습니다")
		local out = {}
		for k, x in v do out[k] = transmit(x, depth + 1) end
		return out
	end
	assert(type(v) ~= "function" and type(v) ~= "thread", "함수는 전송할 수 없습니다")
	return v
end
local function pack(...) local p = table.pack(...) for i = 1, p.n do p[i] = transmit(p[i]) end return p end
E.LATENCY = 0.06
methods.RemoteEvent = {
	FireServer = function(r, ...) assert(E.context == "client", "FireServer 는 클라이언트 전용") local p = pack(...) task_.delay(E.LATENCY, function() signalOf(state[r], "OnServerEvent"):Fire(services.Players.LocalPlayer, table.unpack(p, 1, p.n)) end) end,
	FireClient = function(r, plr, ...) assert(E.context == "server", "FireClient 는 서버 전용") assert(state[plr] and state[plr].class == "Player") local p = pack(...) if plr ~= state[service("Players")].props.LocalPlayer then return end task_.delay(E.LATENCY, function() signalOf(state[r], "OnClientEvent"):Fire(table.unpack(p, 1, p.n)) end) end,
	FireAllClients = function(r, ...) assert(E.context == "server") local p = pack(...) task_.delay(E.LATENCY, function() signalOf(state[r], "OnClientEvent"):Fire(table.unpack(p, 1, p.n)) end) end,
}
methods.RemoteFunction = {
	InvokeServer = function(r, ...)
		assert(E.context == "client", "InvokeServer 는 클라이언트 전용")
		local p = pack(...)
		task_.wait(E.LATENCY)
		local cb = state[r].custom._cb_OnServerInvoke
		assert(cb, "OnServerInvoke 가 없습니다")
		local me = coroutine.running()
		local result
		local co = coroutine.create(function() result = pack(cb.fn(state[service("Players")].props.LocalPlayer, table.unpack(p, 1, p.n))) end)
		E.threadContext[co] = "server"
		resume(co)
		while coroutine.status(co) ~= "dead" do task_.wait(0.01) end
		assert(result, "서버 처리 중 오류가 났습니다")
		task_.wait(E.LATENCY)
		return table.unpack(result, 1, result.n)
	end,
}

E.assets = {} -- 번호 → 모형 묶음 이름 (LoadAsset 흉내)
methods.InsertService = {
	LoadAsset = function(_, id)
		assert(E.context == "server", "LoadAsset 은 서버 전용")
		task_.wait(0.2)
		local pack = E.assets[id]
		if not pack then error("HTTP 403 (Asset is not trusted for this place)") end
		local holder, inner = new("Model"), new("Model")
		inner.Parent = holder
		for _, rec in E.artData[pack] do for _, p in rec do if type(p) == "table" then
			local m = new("MeshPart") state[m].props.Name = p[1] state[m].props.Size = rbx.Vector3.new(p[3], p[4], p[5]) state[m].props.MeshId = "mesh:" .. p[1] m.Parent = inner
		end end end
		return holder
	end,
}
---------------------------------------------------------------- 저장소
E.stores = {}
E.storeAccess = false -- false: 스튜디오에서 API 접근을 켜지 않은 상태
local function storeCall() if not E.storeAccess then error("403: Forbidden (Studio access to APIs is not enabled)") end end
local function keyInfo(md, ids) return { CreatedTime = 0, UpdatedTime = 0, Version = "1", GetMetadata = function() return md or {} end, GetUserIds = function() return ids or {} end } end
methods.DataStoreService = {
	GetDataStore = function(_, name) local s = new("DataStore") E.stores[name] = E.stores[name] or {} state[s].data = E.stores[name] return s end,
	GetRequestBudgetForRequestType = function() return 100 end,
	GetOrderedDataStore = function(_, name) local s = new("OrderedDataStore") E.stores[name] = E.stores[name] or {} state[s].data = E.stores[name] return s end,
}
methods.GlobalDataStore = {
	SetAsync = function(s, k, v) storeCall() state[s].data[k] = { v = serde.encode("json", v) } end,
	GetAsync = function(s, k) storeCall() local d = state[s].data[k] if d then return serde.decode("json", d.v), keyInfo(d.md, d.ids) end return nil end,
	RemoveAsync = function(s, k) storeCall() state[s].data[k] = nil end,
	UpdateAsync = function(s, k, f)
		storeCall()
		local d = state[s].data[k]
		local v, ids, md = f(if d then serde.decode("json", d.v) else nil, if d then keyInfo(d.md, d.ids) else nil)
		if v == nil then return nil end
		state[s].data[k] = { v = serde.encode("json", v), ids = ids, md = md }
		return serde.decode("json", state[s].data[k].v), keyInfo(md, ids)
	end,
}

methods.OrderedDataStore = {
	GetSortedAsync = function(s, ascending, size)
		storeCall() assert(type(ascending) == "boolean" and size >= 1 and size <= 100)
		local list = {}
		for k, d in state[s].data do local v = serde.decode("json", d.v) assert(type(v) == "number" and v % 1 == 0 and math.abs(v) < 2 ^ 63, "순위표에는 정수만 저장됩니다") table.insert(list, { key = k, value = v }) end
		table.sort(list, function(a, b) return if ascending then a.value < b.value else a.value > b.value end)
		while #list > size do table.remove(list) end
		return { GetCurrentPage = function() return list end, IsFinished = true }
	end,
}
---------------------------------------------------------------- 플레이어
local players = service("Players")
methods.Players = {
	GetPlayers = function() local out = {} for _, c in state[players].children do if state[c].class == "Player" then table.insert(out, c) end end return out end,
	GetPlayerByUserId = function(_, id) for _, p in players:GetPlayers() do if p.UserId == id then return p end end return nil end,
	GetPlayerFromCharacter = function(_, ch) for _, p in players:GetPlayers() do if p.Character == ch then return p end end return nil end,
	GetNameFromUserIdAsync = function(_, id) assert(type(id) == "number") return "User" .. id end,
	GetUserThumbnailAsync = function() return "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150", true end,
}
methods.Player = { Kick = function(p, m) state[p].kicked = m or "" E.leave(p) end, LoadCharacterAsync = function() end }
local function makeCharacter(name)
	local ch = new("Model") state[ch].props.Name = name
	local function part(n, size, pos, color)
		local p = new("MeshPart") state[p].props.Name = n state[p].props.Size = size state[p].props.CFrame = rbx.CFrame.new(pos) state[p].props.Color = color or rbx.Color3.fromRGB(150, 156, 172) p.Parent = ch return p
	end
	local v = rbx.Vector3.new
	local root = part("HumanoidRootPart", v(2, 2, 1), v(0, 3, 0)) state[root].props.Transparency = 1
	local skin = rbx.Color3.fromRGB(205, 210, 220) -- 실제 게임에서는 접속한 사람의 아바타가 나옵니다.
	part("Head", v(1.2, 1.2, 1.2), v(0, 4.6, 0), skin)
	local ut = part("UpperTorso", v(2, 1.6, 1), v(0, 3.2, 0), rbx.Color3.fromRGB(176, 182, 196)) part("LowerTorso", v(2, 0.4, 1), v(0, 2.2, 0))
	for _, s in { { "Right", 1 }, { "Left", -1 } } do
		local ua = part(s[1] .. "UpperArm", v(0.9, 1.2, 0.9), v(1.5 * s[2], 3.4, 0), skin) part(s[1] .. "LowerArm", v(0.9, 1, 0.9), v(1.5 * s[2], 2.5, 0), skin) part(s[1] .. "Hand", v(0.9, 0.3, 0.9), v(1.5 * s[2], 1.9, 0), skin)
		part(s[1] .. "UpperLeg", v(0.95, 1.2, 0.95), v(0.5 * s[2], 1.6, 0)) part(s[1] .. "LowerLeg", v(0.95, 1, 0.95), v(0.5 * s[2], 0.7, 0)) part(s[1] .. "Foot", v(0.95, 0.3, 0.95), v(0.5 * s[2], 0.15, 0))
		local m = new("Motor6D") state[m].props.Name = s[1] .. "Shoulder" state[m].props.Part0 = ut state[m].props.Part1 = ua state[m].props.C0 = rbx.CFrame.new(1 * s[2], 0.5, 0) m.Parent = ua
	end
	state[ch].props.PrimaryPart = root
	local h = new("Humanoid") state[h].props.HipHeight = 2 h.Parent = ch
	local an = new("Animator") an.Parent = h
	return ch
end
function E.join(name, id, isLocal)
	local p = new("Player")
	local st = state[p]
	st.props.Name, st.props.DisplayName, st.props.UserId = name, name, id
	local gui = new("PlayerGui") state[gui].props.Name = "PlayerGui" gui.Parent = p
	if isLocal then state[players].props.LocalPlayer = p end
	setParent(p, players)
	signalOf(state[players], "PlayerAdded"):Fire(p)
	local ch = makeCharacter(name)
	ch.Parent = ws
	st.props.Character = ch
	signalOf(st, "CharacterAdded"):Fire(ch)
	return p
end
function E.leave(p)
	if state[p].left then return end
	state[p].left = true
	signalOf(state[players], "PlayerRemoving"):Fire(p)
	if p.Character then I.Destroy(p.Character) end
	setParent(p, nil)
end

---------------------------------------------------------------- 전역 값
local RandomLib = {}
function RandomLib.new(seed)
	local r = { s = (seed or math.random(1, 2 ^ 30)) % 2147483647 + 1 }
	function r.NextNumber(self, a, b) self.s = (self.s * 48271) % 2147483647 local x = self.s / 2147483647 return if a then a + (b - a) * x else x end
	function r.NextInteger(self, a, b) return math.floor(self:NextNumber() * (b - a + 1)) + a end
	return r
end
local TweenInfoLib = { new = function(t, style, dir, rep, rev, delay)
	assert(t == nil or type(t) == "number") assert(style == nil or typeName(style) == "EnumItem") assert(dir == nil or typeName(dir) == "EnumItem")
	return { isTweenInfo = true, Time = t or 1, EasingStyle = style or rbx.Enum.EasingStyle.Quad, EasingDirection = dir or rbx.Enum.EasingDirection.Out, RepeatCount = rep or 0, Reverses = rev or false, DelayTime = delay or 0 }
end }
local moduleCache = {}
local sources = {}
E.sources = sources
local runModule
local function environment(scriptObj, ctx)
	local env = {
		game = game_, workspace = ws, script = scriptObj, task = task_, Enum = rbx.Enum, Random = RandomLib, TweenInfo = TweenInfoLib, typeof = typeName,
		RaycastParams = { new = function() return {} end },
		tick = function() return 1_700_000_000 + E.now end, time = function() return E.now end,
		os = { clock = function() return E.now end, time = function() return math.floor(1_700_000_000 + E.now) end, date = os.date },
		warn = function(...) local s = {} for _, v in { ... } do table.insert(s, tostring(v)) end E.warnings[table.concat(s, " ")] = true end,
		print = function(...) if E.verbose then print("[" .. ctx .. "]", ...) end end,
		require = function(m) assert(state[m] and state[m].class == "ModuleScript", "require 에는 ModuleScript 가 필요합니다") return runModule(m, ctx) end,
		Instance = { new = function(class, parent)
			local c = classes[class]
			if not c or c.tags.NotCreatable then error(`Instance.new: 만들 수 없는 클래스 {class}`, 2) end
			local o = new(class)
			if parent then o.Parent = parent end
			return o
		end },
	}
	for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "Rect", "Font", "BrickColor", "PhysicalProperties", "Ray" } do env[n] = rbx[n] end
	return env
end
function runModule(m, ctx)
	local key = ctx .. tostring(state[m])
	local hit = moduleCache[key]
	if hit then
		while hit.loading do task_.wait(0.01) end
		return hit.value
	end
	hit = { loading = true }
	moduleCache[key] = hit
	local fn = luau.load(sources[m], { debugName = state[m].props.Name, environment = environment(m, ctx) })
	hit.value = fn()
	assert(hit.value ~= nil, `모듈 {state[m].props.Name} 이 값을 돌려주지 않았습니다`)
	hit.loading = false
	return hit.value
end
function E.addFolder(path, parent, name)
	local folder = new("Folder") state[folder].props.Name = name folder.Parent = parent
	for _, f in fs.readDir(path) do
		local base, kind = string.match(f, "^(.-)%.(%a+)%.luau$")
		local class = if kind == "server" then "Script" elseif kind == "client" then "LocalScript" else "ModuleScript"
		base = base or string.match(f, "^(.-)%.luau$")
		if base then local s = new(class) state[s].props.Name = base sources[s] = fs.readFile(path .. "/" .. f) s.Parent = folder end
	end
	return folder
end
-- 완성된 게임 파일(.rbxl)을 그대로 불러옵니다.
function E.loadPlace(path)
	local place = rbx.deserializePlace(fs.readFile(path))
	local made, refs, readable = {}, {}, {}
	local function propsOf(class)
		if readable[class] then return readable[class] end
		local list, c = {}, classes[class]
		while c do
			for name, m in c.members do
				if m.kind == "Property" and not m.tags.ReadOnly and name ~= "Parent" and name ~= "Name" and name ~= "Source" then table.insert(list, name) end
			end
			c = classes[c.super]
		end
		readable[class] = list
		return list
	end
	local function convert(r, parent)
		local o = new(r.ClassName)
		local st = state[o]
		made[r] = o
		st.props.Name = r.Name
		for _, name in propsOf(r.ClassName) do
			local good, v = pcall(function() return r[name] end)
			if good and v ~= nil then if typeof(v) == "Instance" then table.insert(refs, { o, name, v }) else st.props[name] = v end end
		end
		for k, v in r:GetAttributes() do st.attrs[k] = v end
		if r:IsA("LuaSourceContainer") then sources[o] = r.Source end
		st.parent = parent
		table.insert(state[parent].children, o)
		for _, c in r:GetChildren() do convert(c, o) end
	end
	for _, svc in place:GetChildren() do
		local target = service(svc.ClassName)
		for _, name in propsOf(svc.ClassName) do
			local good, v = pcall(function() return svc[name] end)
			if good and v ~= nil and typeof(v) ~= "Instance" then state[target].props[name] = v end
		end
		for _, c in svc:GetChildren() do if c.ClassName == "StarterPlayerScripts" or c.ClassName == "StarterCharacterScripts" then for _, x in c:GetChildren() do convert(x, target) end else convert(c, target) end end
	end
	for _, r in refs do if made[r[3]] then state[r[1]].props[r[2]] = made[r[3]] end end
	return place
end
function E.luaTable(t)
	local out = {}
	for k, v in t do table.insert(out, (if type(k) == "number" then `[{k}]=` else `{k}=`) .. (if type(v) == "table" then E.luaTable(v) else tostring(v))) end
	return "{" .. table.concat(out, ",") .. "}"
end
function E.requireAs(ctx, m) return runModule(m, ctx) end
function E.run(scriptObj, ctx)
	local fn = luau.load(sources[scriptObj], { debugName = state[scriptObj].props.Name, environment = environment(scriptObj, ctx) })
	local co = coroutine.create(fn)
	E.threadContext[co] = ctx
	resume(co)
end
function E.spawnAs(ctx, fn, ...) local co = coroutine.create(fn) E.threadContext[co] = ctx resume(co, ...) return co end

---------------------------------------------------------------- 시간 진행
function E.step(dt)
	E.now += dt
	local due, keep = {}, {}
	for _, t in E.threads do table.insert(if t.at <= E.now then due else keep, t) end
	E.threads = keep
	table.sort(due, function(a, b) return if a.at == b.at then a.seq < b.seq else a.at < b.at end)
	for _, t in due do resume(t.co, table.unpack(t.args, 1, t.args.n)) end
	stepTweens()
	local rs = service("RunService")
	if E.bound then
		local list = {}
		for _, b in E.bound do table.insert(list, b) end
		table.sort(list, function(a, b) return a.pri < b.pri end)
		for _, b in list do local ok, err = pcall(b.fn, dt) if not ok then table.insert(E.errors, "RenderStep: " .. tostring(err)) end end
	end
	for _, n in { "PreRender", "RenderStepped", "Stepped", "PreSimulation", "Heartbeat", "PostSimulation" } do if state[rs].signals[n] then state[rs].signals[n]:Fire(if n == "Stepped" then E.now else dt, dt) end end
end
function E.advance(seconds, dt)
	dt = dt or 1 / 30
	local stop = E.now + seconds
	while E.now < stop - 1e-6 do E.step(dt) end
end

---------------------------------------------------------------- 화면 확인용 내보내기
local function rgb(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
function E.dumpParts(root)
	local out = {}
	for _, p in partsOf(root) do
		local st = state[p]
		local tr = math.max(p.Transparency, st.props.LocalTransparencyModifier or 0)
		local signs = E.signs(p)
		if tr < 0.98 or signs then
			local shape = "Block"
			if st.class == "WedgePart" then shape = "Wedge" elseif st.class == "CornerWedgePart" then shape = "Corner" elseif st.class == "Part" then shape = p.Shape.Name end
			local mesh = I.FindFirstChildOfClass(p, "SpecialMesh")
			if mesh and mesh.MeshType.Name == "Sphere" then shape = "Ball" end
			local cf = { p.CFrame:GetComponents() }
			table.insert(out, { x = if st.class == "MeshPart" and st.props.MeshId then st.props.MeshId else nil, tx = if st.class == "MeshPart" then st.props.TextureID else nil, tl = E.textures(p), sg = signs, s = shape, z = { p.Size.X, p.Size.Y, p.Size.Z }, c = cf, k = rgb(p.Color), t = tr, m = p.Material.Name, r = p.Reflectance })
		end
	end
	return out
end
function E.signs(p) -- 면에 붙은 화면(간판, 햇살 벽)
	local out = {}
	for _, g in state[p].children do if state[g].class == "SurfaceGui" and g.Enabled then
		local list = {}
		for _, c in state[g].children do local cl = state[c].class
			if cl == "Frame" or cl == "ImageLabel" or cl == "TextLabel" then
				local img = cl == "ImageLabel"
				table.insert(list, { z = c.ZIndex, bg = if c.BackgroundTransparency < 1 then rgb(c.BackgroundColor3) else nil, im = if img then c.Image else nil, ic = if img then rgb(c.ImageColor3) else nil, it = if img then c.ImageTransparency else nil, ro = if img then { c.ImageRectOffset.X, c.ImageRectOffset.Y, c.ImageRectSize.X, c.ImageRectSize.Y } else nil, st = if img then c.ScaleType.Name else nil, ts = if img then { c.TileSize.X.Scale, c.TileSize.X.Offset, c.TileSize.Y.Scale, c.TileSize.Y.Offset } else nil,
					sz = { c.Size.X.Scale, c.Size.Y.Scale }, r = c.Rotation, tx = if cl == "TextLabel" then c.Text else nil, tc = if cl == "TextLabel" then rgb(c.TextColor3) else nil, th = if cl == "TextLabel" then c.TextSize else nil, ps = { c.Position.X.Scale, c.Position.X.Offset, c.Position.Y.Scale, c.Position.Y.Offset, c.Size.X.Offset, c.Size.Y.Offset, c.AnchorPoint.X, c.AnchorPoint.Y }, ta = if cl == "TextLabel" then { c.TextXAlignment.Name, c.TextYAlignment.Name, c.LineHeight } else nil })
			end
		end
		table.insert(out, { f = g.Face.Name, px = if g.SizingMode.Name == "PixelsPerStud" then g.PixelsPerStud else 0, cs = { g.CanvasSize.X, g.CanvasSize.Y }, ch = list })
	end end
	return if #out > 0 then out else nil
end
function E.textures(p)
	local out = {}
	for _, c in state[p].children do if state[c].class == "Texture" then table.insert(out, { state[c].props.Texture or "", rgb(c.Color3), c.StudsPerTileU, c.Face.Name, c.Transparency }) end end
	return if #out > 0 then out else nil
end
local GUI_PROPS = { "Image", "ImageColor3", "ImageRectOffset", "ImageRectSize", "ScaleType", "SliceCenter", "SliceScale", "TileSize", "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "Visible", "ZIndex", "LayoutOrder", "Rotation", "ClipsDescendants", "Text", "TextColor3", "TextSize", "TextTransparency", "TextXAlignment", "TextYAlignment", "TextWrapped", "RichText", "TextScaled", "ImageTransparency", "AutomaticSize", "CanvasPosition", "GroupTransparency" }
function E.dumpGui(root)
	local function enc(v)
		local t = typeName(v)
		if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } elseif t == "UDim" then return { v.Scale, v.Offset } elseif t == "Vector2" then return { v.X, v.Y } elseif t == "Rect" then return { v.Min.X, v.Min.Y, v.Max.X, v.Max.Y } elseif t == "Color3" then return rgb(v) elseif t == "EnumItem" then return v.Name
		elseif t == "ColorSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, rgb(k.Value) }) end return o elseif t == "Font" then return tostring(v.Weight.Name) end
		return v
	end
	local function walk(o)
		local st = state[o]
		local n = { class = st.class, name = st.props.Name, p = {}, ch = {} }
		if isA(st.class, "GuiObject") then
			for _, k in GUI_PROPS do if member(st.class, k) then n.p[k] = enc(o[k]) end end
			if st.class == "ViewportFrame" then
				local c = o.CurrentCamera
				if c then n.view = { parts = E.dumpParts(o), cam = { c.CFrame:GetComponents() }, fov = c.FieldOfView } end
			end
		elseif isA(st.class, "UIBase") or st.class == "ScreenGui" or st.class == "BillboardGui" then
			for k, v in st.props do if k ~= "Name" and typeName(v) ~= "Instance" then n.p[k] = enc(v) end end
		end
		for _, c in st.children do if isA(state[c].class, "GuiObject") or isA(state[c].class, "UIBase") then table.insert(n.ch, walk(c)) end end
		return n
	end
	local out = {}
	for _, g in state[root].children do if state[g].class == "ScreenGui" and g.Enabled then local n = walk(g) n.order = g.DisplayOrder table.insert(out, n) end end
	return out
end
function E.snapshot(path, opts)
	opts = opts or {}
	local plr = state[players].props.LocalPlayer
	local c = state[ws].props.CurrentCamera
	local l = service("Lighting")
	fs.writeFile(path, serde.encode("json", {
		parts = E.dumpParts(opts.root or ws), cam = { c.CFrame:GetComponents() }, fov = c.FieldOfView, w = c.ViewportSize.X, h = c.ViewportSize.Y,
		gui = if plr and not opts.noGui then E.dumpGui(plr.PlayerGui) else {}, ambient = rgb(l.OutdoorAmbient), bright = l.Brightness, fog = rgb(l.FogColor),
	}))
end
return E
