--!nonstrict
--[[
	Icon.luau — векторные иконки без внешних картинок.

	Иконки рисуются примитивами (кружки, полоски, квадраты) в боксе 24x24,
	поэтому не зависят от rbxassetid и выглядят одинаково на любом устройстве.
	Если нужна картинка — передайте Icon = "rbxassetid://123" в параметрах
	компонента, и он создаст ImageLabel вместо векторной иконки.

	Доступные имена:
	  search, close, chevron, expand, grid, gear, bell, user, shield,
	  zap, check, plus, minus, eye, lock, folder, message, star, home,
	  layers, cpu, palette, key, download, trash, info, warning, x,
	  arrowRight, dot, spinner, clock, music, image, video, link, menu
]]

local Theme = require(script.Parent.Theme)
local Util = require(script.Parent.Util)

local Icon = {}

-- Примитивы описываются в нормализованных координатах 0..1 (бокс 24x24).
-- bar:  { t="bar", x, y, w, h, rot }   — полоска
-- dot:  { t="dot", cx, cy, d, ring }   — круг (ring=true -> кольцо)
-- sq:   { t="sq", x, y, s }            — квадрат

local ICONS: { [string]: { any } } = {
	search = {
		{ t = "dot", cx = 0.42, cy = 0.42, d = 0.52, ring = true },
		{ t = "bar", x = 0.62, y = 0.62, w = 0.30, h = 0.09, rot = 45 },
	},
	close = {
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = -45 },
	},
	x = {
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = -45 },
	},
	chevron = {
		{ t = "bar", x = 0.22, y = 0.38, w = 0.34, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.44, y = 0.38, w = 0.34, h = 0.09, rot = -45 },
	},
	expand = {
		-- четыре уголка (иконка из четырёх стрелок в углу окна)
		{ t = "bar", x = 0.14, y = 0.16, w = 0.30, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.14, y = 0.16, w = 0.09, h = 0.30, rot = 0 },
		{ t = "bar", x = 0.56, y = 0.16, w = 0.30, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.77, y = 0.16, w = 0.09, h = 0.30, rot = 0 },
		{ t = "bar", x = 0.14, y = 0.75, w = 0.30, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.14, y = 0.54, w = 0.09, h = 0.30, rot = 0 },
		{ t = "bar", x = 0.56, y = 0.75, w = 0.30, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.77, y = 0.54, w = 0.09, h = 0.30, rot = 0 },
	},
	grid = {
		{ t = "sq", x = 0.16, y = 0.16, s = 0.28 },
		{ t = "sq", x = 0.56, y = 0.16, s = 0.28 },
		{ t = "sq", x = 0.16, y = 0.56, s = 0.28 },
		{ t = "sq", x = 0.56, y = 0.56, s = 0.28 },
	},
	gear = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.42, ring = true },
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.16 },
		{ t = "bar", x = 0.46, y = 0.08, w = 0.09, h = 0.22, rot = 0 },
		{ t = "bar", x = 0.46, y = 0.70, w = 0.09, h = 0.22, rot = 0 },
		{ t = "bar", x = 0.08, y = 0.46, w = 0.22, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.70, y = 0.46, w = 0.22, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.46, y = 0.08, w = 0.09, h = 0.22, rot = 45 },
		{ t = "bar", x = 0.46, y = 0.70, w = 0.09, h = 0.22, rot = 45 },
		{ t = "bar", x = 0.46, y = 0.08, w = 0.09, h = 0.22, rot = -45 },
		{ t = "bar", x = 0.46, y = 0.70, w = 0.09, h = 0.22, rot = -45 },
	},
	bell = {
		{ t = "dot", cx = 0.50, cy = 0.42, d = 0.48, ring = true },
		{ t = "bar", x = 0.30, y = 0.78, w = 0.40, h = 0.09, rot = 0 },
		{ t = "dot", cx = 0.50, cy = 0.84, d = 0.14 },
	},
	user = {
		{ t = "dot", cx = 0.50, cy = 0.36, d = 0.34 },
		{ t = "dot", cx = 0.50, cy = 0.82, d = 0.56, ring = true },
	},
	shield = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "bar", x = 0.34, y = 0.48, w = 0.20, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.46, y = 0.56, w = 0.26, h = 0.09, rot = -45 },
	},
	zap = {
		{ t = "bar", x = 0.44, y = 0.10, w = 0.22, h = 0.42, rot = -18 },
		{ t = "bar", x = 0.34, y = 0.44, w = 0.22, h = 0.46, rot = -18 },
	},
	check = {
		{ t = "bar", x = 0.18, y = 0.50, w = 0.30, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.38, y = 0.58, w = 0.48, h = 0.09, rot = -45 },
	},
	plus = {
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.46, y = 0.20, w = 0.09, h = 0.60, rot = 0 },
	},
	minus = {
		{ t = "bar", x = 0.20, y = 0.46, w = 0.60, h = 0.09, rot = 0 },
	},
	eye = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.58, ring = true },
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.20 },
	},
	lock = {
		{ t = "sq", x = 0.24, y = 0.44, s = 0.52 },
		{ t = "dot", cx = 0.50, cy = 0.30, d = 0.36, ring = true },
		{ t = "dot", cx = 0.50, cy = 0.68, d = 0.12 },
	},
	folder = {
		{ t = "sq", x = 0.14, y = 0.30, s = 0.72 },
		{ t = "bar", x = 0.14, y = 0.30, w = 0.30, h = 0.09, rot = 0 },
	},
	message = {
		{ t = "sq", x = 0.16, y = 0.20, s = 0.68 },
		{ t = "bar", x = 0.28, y = 0.86, w = 0.09, h = 0.14, rot = 0 },
	},
	star = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.55, ring = true },
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.18 },
	},
	home = {
		{ t = "bar", x = 0.20, y = 0.42, w = 0.60, h = 0.09, rot = -45 },
		{ t = "bar", x = 0.20, y = 0.42, w = 0.60, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.30, y = 0.50, w = 0.09, h = 0.36, rot = 0 },
		{ t = "bar", x = 0.61, y = 0.50, w = 0.09, h = 0.36, rot = 0 },
	},
	layers = {
		{ t = "sq", x = 0.20, y = 0.16, s = 0.60 },
		{ t = "sq", x = 0.28, y = 0.24, s = 0.60 },
	},
	cpu = {
		{ t = "sq", x = 0.28, y = 0.28, s = 0.44 },
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.16 },
		{ t = "bar", x = 0.46, y = 0.08, w = 0.09, h = 0.20, rot = 0 },
		{ t = "bar", x = 0.46, y = 0.72, w = 0.09, h = 0.20, rot = 0 },
		{ t = "bar", x = 0.08, y = 0.46, w = 0.20, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.72, y = 0.46, w = 0.20, h = 0.09, rot = 0 },
	},
	palette = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "dot", cx = 0.36, cy = 0.38, d = 0.12 },
		{ t = "dot", cx = 0.62, cy = 0.36, d = 0.12 },
		{ t = "dot", cx = 0.50, cy = 0.62, d = 0.12 },
	},
	key = {
		{ t = "dot", cx = 0.34, cy = 0.34, d = 0.36, ring = true },
		{ t = "bar", x = 0.48, y = 0.48, w = 0.40, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.72, y = 0.66, w = 0.09, h = 0.18, rot = 0 },
	},
	download = {
		{ t = "bar", x = 0.46, y = 0.14, w = 0.09, h = 0.50, rot = 0 },
		{ t = "bar", x = 0.32, y = 0.52, w = 0.30, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.38, y = 0.52, w = 0.30, h = 0.09, rot = -45 },
		{ t = "bar", x = 0.20, y = 0.82, w = 0.60, h = 0.09, rot = 0 },
	},
	trash = {
		{ t = "sq", x = 0.24, y = 0.32, s = 0.52 },
		{ t = "bar", x = 0.20, y = 0.20, w = 0.60, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.46, y = 0.10, w = 0.09, h = 0.12, rot = 0 },
	},
	info = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "bar", x = 0.46, y = 0.42, w = 0.09, h = 0.32, rot = 0 },
		{ t = "dot", cx = 0.50, cy = 0.28, d = 0.12 },
	},
	warning = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "bar", x = 0.46, y = 0.30, w = 0.09, h = 0.30, rot = 0 },
		{ t = "dot", cx = 0.50, cy = 0.70, d = 0.12 },
	},
	arrowRight = {
		{ t = "bar", x = 0.16, y = 0.46, w = 0.60, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.58, y = 0.32, w = 0.30, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.58, y = 0.60, w = 0.30, h = 0.09, rot = -45 },
	},
	dot = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.30 },
	},
	clock = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "bar", x = 0.46, y = 0.30, w = 0.09, h = 0.24, rot = 0 },
		{ t = "bar", x = 0.50, y = 0.50, w = 0.24, h = 0.09, rot = 0 },
	},
	music = {
		{ t = "dot", cx = 0.32, cy = 0.74, d = 0.24 },
		{ t = "dot", cx = 0.68, cy = 0.74, d = 0.24 },
		{ t = "bar", x = 0.42, y = 0.20, w = 0.09, h = 0.54, rot = 0 },
		{ t = "bar", x = 0.78, y = 0.20, w = 0.09, h = 0.54, rot = 0 },
		{ t = "bar", x = 0.42, y = 0.20, w = 0.45, h = 0.09, rot = 0 },
	},
	image = {
		{ t = "sq", x = 0.16, y = 0.16, s = 0.68 },
		{ t = "dot", cx = 0.34, cy = 0.34, d = 0.14 },
		{ t = "bar", x = 0.24, y = 0.62, w = 0.40, h = 0.09, rot = -30 },
	},
	video = {
		{ t = "sq", x = 0.14, y = 0.28, s = 0.56 },
		{ t = "bar", x = 0.60, y = 0.34, w = 0.30, h = 0.09, rot = 45 },
		{ t = "bar", x = 0.60, y = 0.58, w = 0.30, h = 0.09, rot = -45 },
	},
	link = {
		{ t = "dot", cx = 0.36, cy = 0.50, d = 0.36, ring = true },
		{ t = "dot", cx = 0.64, cy = 0.50, d = 0.36, ring = true },
	},
	menu = {
		{ t = "bar", x = 0.18, y = 0.28, w = 0.64, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.18, y = 0.46, w = 0.64, h = 0.09, rot = 0 },
		{ t = "bar", x = 0.18, y = 0.64, w = 0.64, h = 0.09, rot = 0 },
	},
	spinner = {
		{ t = "dot", cx = 0.50, cy = 0.50, d = 0.62, ring = true },
		{ t = "bar", x = 0.46, y = 0.10, w = 0.09, h = 0.24, rot = 0 },
	},
}

--- Создать иконку. Если name начинается с "rbxassetid://", создаётся ImageLabel.
--- @param name string имя иконки или asset id
--- @param size number размер в пикселях (квадрат)
--- @param color Color3 цвет примитивов
--- @param parent Instance?
function Icon.Create(name: string?, size: number?, color: Color3?, parent: Instance?): Frame
	size = size or 18
	color = color or Theme.Colors.TextDim

	local root = Util.Create("Frame", {
		Name = "Icon",
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Parent = parent,
	}, nil)

	if name and string.sub(name, 1, 13) == "rbxassetid://" then
		local image = Util.Create("ImageLabel", {
			Name = "IconImage",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = name,
			ImageColor3 = color,
			ScaleType = Enum.ScaleType.Fit,
			Parent = root,
		}, nil)
		return root
	end

	local primitives = ICONS[name or "dot"] or ICONS.dot
	for _, prim in primitives do
		if prim.t == "bar" then
			local bar = Util.Create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(prim.x, prim.y),
				Size = UDim2.fromScale(prim.w, prim.h),
				Rotation = prim.rot or 0,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Parent = root,
			}, nil)
			Util.Corner(bar, 999)
		elseif prim.t == "dot" then
			local dot = Util.Create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(prim.cx, prim.cy),
				Size = UDim2.fromScale(prim.d, prim.d),
				BackgroundColor3 = color,
				BackgroundTransparency = prim.ring and 1 or 0,
				BorderSizePixel = 0,
				Parent = root,
			}, nil)
			Util.Corner(dot, 999)
			if prim.ring then
				local stroke = Util.Stroke(dot, color, math.max(1, size * 0.09))
				stroke.Transparency = 0
			end
		elseif prim.t == "sq" then
			local sq = Util.Create("Frame", {
				Position = UDim2.fromScale(prim.x, prim.y),
				Size = UDim2.fromScale(prim.s, prim.s),
				BackgroundColor3 = color,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Parent = root,
			}, nil)
			Util.Corner(sq, math.max(2, size * 0.12))
			Util.Stroke(sq, color, 1)
		end
	end
	return root
end

--- Перекрасить все примитивы иконки.
function Icon.SetColor(iconRoot: Frame, color: Color3)
	for _, descendant in iconRoot:GetDescendants() do
		if descendant:IsA("Frame") then
			-- кольца имеют BackgroundTransparency=1, их красит UIStroke
			if descendant.BackgroundTransparency < 1 then
				descendant.BackgroundColor3 = color
			end
		elseif descendant:IsA("UIStroke") then
			descendant.Color = color
		elseif descendant:IsA("ImageLabel") then
			descendant.ImageColor3 = color
		end
	end
end

--- Вращение (для спиннера / шеврона).
function Icon.SetRotation(iconRoot: Frame, degrees: number)
	iconRoot.Rotation = degrees
end

Icon.Names = {}
for name, _ in ICONS do
	table.insert(Icon.Names, name)
end
table.sort(Icon.Names)

return Icon
