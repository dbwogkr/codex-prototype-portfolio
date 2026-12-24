--!strict
-- 부품으로 모형을 만드는 도구. 모든 펫·알·맵·연출 소품이 이 함수들로 만들어집니다.
local Kit = {}
Kit.__index = Kit

export type Opts = {
	rot: Vector3?,
	mat: Enum.Material?,
	trans: number?,
	keep: boolean?, -- 변형(황금 등) 색을 입히지 않음
	tag: string?, -- 움직임용 이름 (wingL, wingR, tail ...)
	refl: number?,
	collide: boolean?,
	shadow: boolean?,
	query: boolean?,
}

-- scale: 크기 배율. 엔진의 Model:ScaleTo 대신 만들 때부터 곱해서, 타원체가 이중으로 커지는 일을 막습니다.
function Kit.new(name: string, parent: Instance?, origin: CFrame?, scale: number?)
	local model = Instance.new("Model")
	model.Name = name
	local self = setmetatable({ model = model, origin = origin or CFrame.identity, scale = scale or 1, parts = {} :: { BasePart } }, Kit)
	if parent then
		model.Parent = parent
	end
	return self
end

function Kit:place(part: BasePart, size: Vector3, pos: Vector3, color: Color3, o: Opts?)
	local opts: Opts = o or {}
	part.Anchored = true
	part.CanCollide = opts.collide == true
	part.CanTouch = false
	part.CanQuery = opts.query == true
	part.CastShadow = opts.shadow ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size * self.scale
	part.Color = color
	part.Material = opts.mat or Enum.Material.SmoothPlastic
	part.Transparency = opts.trans or 0
	if opts.refl then
		part.Reflectance = opts.refl
	end
	local cf = CFrame.new(pos * self.scale)
	if opts.rot then
		cf *= CFrame.Angles(math.rad(opts.rot.X), math.rad(opts.rot.Y), math.rad(opts.rot.Z))
	end
	part.CFrame = self.origin * cf
	part.Name = opts.tag or "Part"
	if opts.keep then
		part:SetAttribute("Keep", true)
	end
	part.Parent = self.model
	table.insert(self.parts, part)
	return part
end

function Kit:block(size: Vector3, pos: Vector3, color: Color3, o: Opts?): Part
	return self:place(Instance.new("Part"), size, pos, color, o)
end

-- 타원체
function Kit:ball(size: Vector3, pos: Vector3, color: Color3, o: Opts?): Part
	local part = Instance.new("Part")
	if size.X == size.Y and size.Y == size.Z then
		part.Shape = Enum.PartType.Ball
	else
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	return self:place(part, size, pos, color, o)
end

-- 세로 원기둥 (size = 지름, 높이, 지름)
function Kit:cyl(size: Vector3, pos: Vector3, color: Color3, o: Opts?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	self:place(part, Vector3.new(size.Y, size.X, size.Z), pos, color, o)
	part.CFrame *= CFrame.Angles(0, 0, math.rad(90))
	return part
end

function Kit:wedge(size: Vector3, pos: Vector3, color: Color3, o: Opts?): Part
	return self:place(Instance.new("WedgePart") :: any, size, pos, color, o)
end

-- 뾰족한 결정: 네모 기둥 위에 지붕처럼 쐐기 두 개를 맞댑니다.
function Kit:crystal(height: number, width: number, pos: Vector3, color: Color3, o: Opts?)
	local opts: Opts = table.clone(o or {} :: any)
	local rot = opts.rot or Vector3.zero
	local saved = self.origin
	self.origin = saved * CFrame.new(pos * self.scale) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
	opts.rot = nil
	self:block(Vector3.new(width, height * 0.66, width), Vector3.new(0, height * 0.33, 0), color, opts)
	local tip = Vector3.new(width, height * 0.34, width / 2)
	self:wedge(tip, Vector3.new(0, height * 0.83, -width / 4), color, opts)
	opts.rot = Vector3.new(0, 180, 0)
	self:wedge(tip, Vector3.new(0, height * 0.83, width / 4), color, opts)
	self.origin = saved
end

function Kit:pair(fn: (side: number) -> ())
	fn(1)
	fn(-1)
end

-- 큰 눈 한 쌍 + 볼터치. face 는 얼굴 표면의 중심
function Kit:eyes(face: Vector3, gap: number, size: number, o: { color: Color3?, blush: Color3?, angry: boolean?, sleepy: boolean? }?)
	local opt = o or {}
	self:pair(function(s)
		local p = face + Vector3.new(s * gap, 0, 0)
		self:ball(Vector3.new(size * 0.82, size, size * 0.4), p, opt.color or Color3.fromRGB(26, 22, 34), { keep = true })
		self:ball(Vector3.new(size * 0.32, size * 0.36, size * 0.2), p + Vector3.new(size * 0.14, size * 0.2, -size * 0.17), Color3.new(1, 1, 1), { keep = true, shadow = false })
		if opt.blush then
			self:ball(Vector3.new(size * 0.8, size * 0.42, size * 0.25), p + Vector3.new(s * size * 0.55, -size * 0.72, size * 0.1), opt.blush, { shadow = false })
		end
		if opt.angry then
			self:block(Vector3.new(size * 0.9, size * 0.2, size * 0.25), p + Vector3.new(0, size * 0.62, -size * 0.05), Color3.fromRGB(40, 30, 40), { rot = Vector3.new(0, 0, s * 18), keep = true })
		end
	end)
end

-- 바닥 중심을 기준점으로 삼아 모형을 마무리합니다.
function Kit:finish(): Model
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.CFrame = self.origin
	root.Parent = self.model
	self.model.PrimaryPart = root
	return self.model
end

return Kit
