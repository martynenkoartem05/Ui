--!nonstrict
--[[
	Util.luau — фабрика элементов и мелкие помощники.

	Util.Create("Frame", { Size = ..., ThemeRole = "CardBg" }, parent)
	поддерживает шорткаты:
	  Corner = 12          -> UICorner
	  Stroke = true        -> UIStroke (цвет из ThemeRoleStroke или Border)
	  StrokeColor / StrokeTransparency / StrokeThickness
	  Padding = 14         -> UIPadding со всех сторон (или таблица)
	  Gradient = {...}     -> UIGradient
	  Layout = {...}       -> UIListLayout
	  ThemeRole = "CardBg" -> регистрация в Theme для живой перекраски
	  ThemeRoleStroke = "Border"
	  ThemeRoleText = "TextDim"  (для TextLabel/TextButton/TextBox)
	  ClipsDescendants, AutoLocalize и т.д. — обычные свойства Instance.
]]

local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Util = {}

--// Создание -----------------------------------------------------------------

function Util.Create(className: string, props: { [string]: any }?, parent: Instance?): Instance
	local instance = Instance.new(className)
	props = props or {}

	local themeRole = props.ThemeRole
	local themeRoleStroke = props.ThemeRoleStroke
	local themeRoleText = props.ThemeRoleText

	for key, value in props do
		if key == "Corner" then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, value)
			corner.Parent = instance
		elseif key == "Stroke" then
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = props.StrokeThickness or Theme.Sizes.Stroke
			stroke.Transparency = props.StrokeTransparency or 0
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			if props.StrokeColor then
				stroke.Color = props.StrokeColor
			elseif themeRoleStroke then
				-- цвет выставит Theme.Register ниже
			else
				stroke.Color = Theme.Colors.Border
			end
			stroke.Parent = instance
		elseif key == "Padding" then
			local pad = Instance.new("UIPadding")
			if type(value) == "number" then
				pad.PaddingTop = UDim.new(0, value)
				pad.PaddingBottom = UDim.new(0, value)
				pad.PaddingLeft = UDim.new(0, value)
				pad.PaddingRight = UDim.new(0, value)
			elseif type(value) == "table" then
				pad.PaddingTop = value.Top or UDim.new(0, 0)
				pad.PaddingBottom = value.Bottom or UDim.new(0, 0)
				pad.PaddingLeft = value.Left or UDim.new(0, 0)
				pad.PaddingRight = value.Right or UDim.new(0, 0)
			end
			pad.Parent = instance
		elseif key == "Gradient" then
			local gradient = Instance.new("UIGradient")
			if value.Color then
				gradient.Color = value.Color
			end
			if value.Rotation then
				gradient.Rotation = value.Rotation
			end
			if value.Transparency then
				gradient.Transparency = value.Transparency
			end
			gradient.Parent = instance
		elseif key == "Layout" then
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = value.FillDirection or Enum.FillDirection.Vertical
			layout.HorizontalAlignment = value.HorizontalAlignment or Enum.HorizontalAlignment.Left
			layout.VerticalAlignment = value.VerticalAlignment or Enum.VerticalAlignment.Top
			layout.SortOrder = value.SortOrder or Enum.SortOrder.LayoutOrder
			layout.Padding = value.Padding or UDim.new(0, 8)
			if value.Wraps then
				layout.Wraps = true
			end
			layout.Parent = instance
		elseif key == "ThemeRole" or key == "ThemeRoleStroke" or key == "ThemeRoleText" then
			-- обрабатывается после цикла
		elseif key == "Parent" then
			-- родитель выставляется последним
		else
			(instance :: any)[key] = value
		end
	end

	-- Живая перекраска
	if themeRole then
		Theme.Register(instance, themeRole, "bg")
	end
	if themeRoleText then
		Theme.Register(instance, themeRoleText, "text")
	end
	if themeRoleStroke then
		local stroke = instance:FindFirstChildOfClass("UIStroke")
		if stroke then
			Theme.Register(stroke, themeRoleStroke, "stroke")
		end
	end

	instance.Parent = parent or props.Parent
	return instance
end

-- Отдельные помощники (удобно, когда Create уже вызван)
function Util.Corner(parent: Instance, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function Util.Stroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.Colors.Border
	stroke.Thickness = thickness or Theme.Sizes.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function Util.Pad(parent: Instance, top: number, bottom: number, left: number, right: number): UIPadding
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, top)
	pad.PaddingBottom = UDim.new(0, bottom)
	pad.PaddingLeft = UDim.new(0, left)
	pad.PaddingRight = UDim.new(0, right)
	pad.Parent = parent
	return pad
end

--// Сигналы ------------------------------------------------------------------

--- Подключить обработчик и вернуть функцию отключения.
function Util.Connect(signal: RBXScriptSignal, callback: (...any) -> ()): () -> ()
	local connection = signal:Connect(callback)
	return function()
		connection:Disconnect()
	end
end

--- Подключить одноразовый обработчик.
function Util.Once(signal: RBXScriptSignal, callback: (...any) -> ()): () -> ()
	local connection: RBXScriptConnection
	connection = signal:Connect(function(...)
		connection:Disconnect()
		callback(...)
	end)
	return function()
		connection:Disconnect()
	end
end

--- Debounce: вернуть обёртку, которая игнорирует вызовы, пока не пройдёт delay.
function Util.Debounce(delay: number, callback: (...any) -> ()): (...any) -> ()
	local busy = false
	return function(...)
		if busy then
			return
		end
		busy = true
		local args = table.pack(...)
		task.delay(delay, function()
			busy = false
		end)
		callback(table.unpack(args, 1, args.n))
	end
end

--- Throttle: не чаще, чем раз в interval секунд.
function Util.Throttle(interval: number, callback: (...any) -> ()): (...any) -> ()
	local last = 0
	return function(...)
		local now = os.clock()
		if now - last < interval then
			return
		end
		last = now
		callback(...)
	end
end

--// Математика / строки -------------------------------------------------------

function Util.Clamp(value: number, min: number, max: number): number
	if value < min then
		return min
	elseif value > max then
		return max
	end
	return value
end

function Util.Lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Util.Round(value: number, decimals: number?): number
	local mult = 10 ^ (decimals or 0)
	return math.floor(value * mult + 0.5) / mult
end

function Util.FormatNumber(value: number): string
	if value >= 1000000 then
		return string.format("%.1fM", value / 1000000)
	elseif value >= 1000 then
		return string.format("%.1fK", value / 1000)
	end
	return tostring(math.floor(value))
end

--- Приведение к нижнему регистру с поддержкой кириллицы
--- (string.lower в Luau работает только с ASCII).
local CYRILLIC_UPPER = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local CYRILLIC_LOWER = "абвгдеёжзийклмнопрстуфхцчшщъыьэюя"

function Util.Lower(text: string): string
	-- Только ASCII: безопасно для байтовой строки
	text = string.gsub(text, "%u", function(char)
		return string.lower(char)
	end)
	if not string.find(text, "[\128-\255]") then
		return text
	end
	-- Кириллица: заменяем посимвольно, не трогая остальные байты
	return string.gsub(text, "[\194-\223][\128-\191]", function(char)
		local index = string.find(CYRILLIC_UPPER, char, 1, true)
		if index then
			-- Кириллица в UTF-8 — 2 байта на символ
			local charIndex = (index - 1) / 2 + 1
			local from = (charIndex - 1) * 2 + 1
			return string.sub(CYRILLIC_LOWER, from, from + 1)
		end
		return char
	end)
end

--- Нечёткий поиск: подстрока или все буквы по порядку.
function Util.FuzzyMatch(query: string, target: string): boolean
	query = Util.Lower(query)
	target = Util.Lower(target)
	if query == "" then
		return true
	end
	if string.find(target, query, 1, true) then
		return true
	end
	local qi = 1
	for i = 1, #target do
		if string.sub(target, i, i) == string.sub(query, qi, qi) then
			qi += 1
			if qi > #query then
				return true
			end
		end
	end
	return false
end

function Util.DeepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for k, v in value do
		copy[Util.DeepCopy(k)] = Util.DeepCopy(v)
	end
	return copy
end

function Util.Merge(base: { [string]: any }, override: { [string]: any }?): { [string]: any }
	local result = Util.DeepCopy(base)
	if override then
		for k, v in override do
			result[k] = v
		end
	end
	return result
end

--// Твины --------------------------------------------------------------------

local EASING: { [string]: Enum.EasingStyle } = {
	Quad = Enum.EasingStyle.Quad,
	Cubic = Enum.EasingStyle.Cubic,
	Quart = Enum.EasingStyle.Quart,
	Sine = Enum.EasingStyle.Sine,
	Back = Enum.EasingStyle.Back,
	Bounce = Enum.EasingStyle.Bounce,
	Elastic = Enum.EasingStyle.Elastic,
	Linear = Enum.EasingStyle.Linear,
}

--- Короткий твин свойства. Возвращает Tween (можно Cancel()).
function Util.Tween(instance: Instance, time: number, props: { [string]: any }, easing: string?, direction: Enum.EasingDirection?): Tween
	local style = EASING[easing or "Quad"] or Enum.EasingStyle.Quad
	local info = TweenInfo.new(time, style, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(instance, info, props)
	tween:Play()
	return tween
end

--- Твин с колбэком по завершении.
function Util.TweenDone(instance: Instance, time: number, props: { [string]: any }, callback: (() -> ())?, easing: string?): Tween
	local tween = Util.Tween(instance, time, props, easing)
	if callback then
		Util.Once(tween.Completed, function()
			callback()
		end)
	end
	return tween
end

--- Плавное появление/исчезновение группы (GroupTransparency у CanvasGroup
--- или BackgroundTransparency + TextTransparency по отдельности).
function Util.FadeIn(instance: GuiObject, time: number?)
	time = time or 0.2
	if instance:IsA("CanvasGroup") then
		Util.Tween(instance, time, { GroupTransparency = 0 })
		return
	end
	Util.Tween(instance, time, {
		BackgroundTransparency = 0,
	})
	for _, descendant in instance:GetDescendants() do
		if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
			Util.Tween(descendant, time, { TextTransparency = 0 })
		elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
			Util.Tween(descendant, time, { ImageTransparency = 0 })
		elseif descendant:IsA("UIStroke") then
			Util.Tween(descendant, time, { Transparency = 0 })
		end
	end
end

function Util.FadeOut(instance: GuiObject, time: number?)
	time = time or 0.2
	if instance:IsA("CanvasGroup") then
		Util.Tween(instance, time, { GroupTransparency = 1 })
		return
	end
	Util.Tween(instance, time, {
		BackgroundTransparency = 1,
	})
	for _, descendant in instance:GetDescendants() do
		if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
			Util.Tween(descendant, time, { TextTransparency = 1 })
		elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
			Util.Tween(descendant, time, { ImageTransparency = 1 })
		elseif descendant:IsA("UIStroke") then
			Util.Tween(descendant, time, { Transparency = 1 })
		end
	end
end

--- Эффект ряби (ripple) при нажатии: круг из центра кнопки.
function Util.Ripple(button: GuiObject, position: Vector2?)
	local ripple = Instance.new("Frame")
	ripple.AnchorPoint = Vector2.new(0.5, 0.5)
	ripple.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	ripple.BackgroundTransparency = 0.75
	ripple.BorderSizePixel = 0
	ripple.ZIndex = button.ZIndex + 5
	ripple.Parent = button
	Util.Corner(ripple, 999)
	local size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2
	local center = position or Vector2.new(button.AbsoluteSize.X / 2, button.AbsoluteSize.Y / 2)
	ripple.Position = UDim2.fromOffset(center.X, center.Y)
	ripple.Size = UDim2.fromOffset(0, 0)
	Util.Tween(ripple, 0.45, {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	}, "Quad")
	task.delay(0.5, function()
		ripple:Destroy()
	end)
end

--- Подсветка при наведении (hover) для GuiObject с фоном.
function Util.Hover(instance: GuiObject, normal: Color3, hover: Color3, time: number?)
	time = time or 0.15
	instance.MouseEnter:Connect(function()
		Util.Tween(instance, time, { BackgroundColor3 = hover })
	end)
	instance.MouseLeave:Connect(function()
		Util.Tween(instance, time, { BackgroundColor3 = normal })
	end)
end

--- Тултип: при наведении показывает маленькую подпись над элементом.
--- Возвращает функцию уничтожения.
function Util.Tooltip(instance: GuiObject, text: string): () -> ()
	local holder: Frame? = nil
	local disconnects: { () -> () } = {}
	local function show()
		if holder then
			return
		end
		local gui = instance:FindFirstAncestorOfClass("ScreenGui")
		if not gui then
			return
		end
		holder = Util.Create("TextLabel", {
			Text = text,
			Font = Theme.Fonts.Small,
			TextSize = 12,
			TextColor3 = Theme.Colors.Text,
			BackgroundColor3 = Theme.Colors.CardHover,
			BorderSizePixel = 0,
			Corner = 6,
			Stroke = true,
			StrokeColor = Theme.Colors.Border,
			AutomaticSize = Enum.AutomaticSize.XY,
			ZIndex = 500,
			Parent = gui,
		}, nil)
		Util.Pad(holder, 6, 6, 10, 10)
		local pos = instance.AbsolutePosition + Vector2.new(instance.AbsoluteSize.X / 2, -8)
		holder.AnchorPoint = Vector2.new(0.5, 1)
		holder.Position = UDim2.fromOffset(pos.X, pos.Y)
		holder.BackgroundTransparency = 1
		holder.TextTransparency = 1
		Util.Tween(holder, 0.15, { BackgroundTransparency = 0, TextTransparency = 0 })
	end
	local function hide()
		if holder then
			local h = holder
			holder = nil
			Util.Tween(h, 0.12, { BackgroundTransparency = 1, TextTransparency = 1 })
			task.delay(0.15, function()
				h:Destroy()
			end)
		end
	end
	table.insert(disconnects, Util.Connect(instance.MouseEnter, show))
	table.insert(disconnects, Util.Connect(instance.MouseLeave, hide))
	return function()
		for _, fn in disconnects do
			fn()
		end
		hide()
	end
end

return Util
